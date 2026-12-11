
CREATE TABLE IF NOT EXISTS products (
  id                   SERIAL PRIMARY KEY,
  name                 VARCHAR(200) NOT NULL,
  code                 VARCHAR(100),
  category             VARCHAR(100),
  size                 VARCHAR(50),
  color                VARCHAR(50),
  image_url            TEXT,
  stock_quantity       INTEGER       NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
  actual_price         NUMERIC(12,2) NOT NULL CHECK (actual_price >= 0),   -- bought price
  selling_price        NUMERIC(12,2) NOT NULL CHECK (selling_price >= 0),
  stock_limit          INTEGER       NOT NULL DEFAULT 5,                   -- alert when stock <= limit
  low_stock_alert_sent BOOLEAN       NOT NULL DEFAULT FALSE,
  is_active            BOOLEAN       NOT NULL DEFAULT TRUE,                -- soft delete
  created_at           TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
  updated_at           TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_products_name ON products (LOWER(name));
ALTER TABLE products ADD COLUMN IF NOT EXISTS image_url TEXT;

-- Barcode (also available as db/migrations/001_product_barcode.sql for existing databases).
-- Additive barcode migration. Existing SKU/code and all product data are preserved.
CREATE SEQUENCE IF NOT EXISTS product_barcode_seq AS BIGINT MAXVALUE 9999999999;
ALTER TABLE products ADD COLUMN IF NOT EXISTS barcode VARCHAR(48);
ALTER TABLE products ALTER COLUMN barcode SET DEFAULT
  ('JSH' || LPAD(nextval('product_barcode_seq')::text, 10, '0'));
UPDATE products SET barcode = DEFAULT WHERE barcode IS NULL;
ALTER TABLE products ALTER COLUMN barcode SET NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS products_barcode_unique ON products (barcode);


CREATE TABLE IF NOT EXISTS product_sizes (
  product_id           INTEGER NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  size                 VARCHAR(50) NOT NULL,
  stock_quantity       INTEGER NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
  low_stock_alert_sent BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY (product_id, size)
);

INSERT INTO product_sizes (product_id, size, stock_quantity)
SELECT id, size, stock_quantity FROM products
WHERE TRIM(size) IN ('XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL', '4XL')
ON CONFLICT (product_id, size) DO NOTHING;

-- ---------- MEMBER 2 ----------
CREATE TABLE IF NOT EXISTS customers (
  id               SERIAL PRIMARY KEY,
  name             VARCHAR(200) NOT NULL,
  phone            VARCHAR(20)  NOT NULL UNIQUE,
  dob              DATE,                         -- read by Member 3 (birthday page)
  email            VARCHAR(254),
  whatsapp_number  VARCHAR(20),
  last_purchase_at TIMESTAMPTZ,
  last_wish_year   INTEGER,                      -- Member 3: avoid sending the wish twice a year
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Additive migration for databases where the customers table already exists.
ALTER TABLE customers ADD COLUMN IF NOT EXISTS email VARCHAR(254);
ALTER TABLE customers ADD COLUMN IF NOT EXISTS whatsapp_number VARCHAR(20);

CREATE SEQUENCE IF NOT EXISTS invoice_number_seq START 1;   -- invoice no = 'JSH-' || zero padded nextval

CREATE TABLE IF NOT EXISTS invoices (
  id             SERIAL PRIMARY KEY,
  invoice_number VARCHAR(30) NOT NULL UNIQUE,    -- e.g. JSH-000001
  public_token   VARCHAR(64) NOT NULL UNIQUE,    -- used in the QR code url
  customer_id    INTEGER REFERENCES customers(id),
  customer_name  VARCHAR(200),                   -- snapshot, old bills never change
  customer_phone VARCHAR(20),
  customer_dob   DATE,
  subtotal_amount NUMERIC(12,2) NOT NULL DEFAULT 0,
  discount_percentage NUMERIC(5,2) NOT NULL DEFAULT 0,
  discount_amount NUMERIC(12,2) NOT NULL DEFAULT 0,
  total_amount   NUMERIC(12,2) NOT NULL DEFAULT 0,
  payment_method VARCHAR(10) NOT NULL DEFAULT 'cash' CHECK (payment_method IN ('cash','upi','card')),
  payment_status VARCHAR(10) NOT NULL DEFAULT 'paid' CHECK (payment_status IN ('paid')),
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
-- Additive migration for databases created before invoice discounts/subtotals.
ALTER TABLE invoices ADD COLUMN IF NOT EXISTS subtotal_amount NUMERIC(12,2) NOT NULL DEFAULT 0;
ALTER TABLE invoices ADD COLUMN IF NOT EXISTS discount_percentage NUMERIC(5,2) NOT NULL DEFAULT 0;
ALTER TABLE invoices ADD COLUMN IF NOT EXISTS discount_amount NUMERIC(12,2) NOT NULL DEFAULT 0;
CREATE INDEX IF NOT EXISTS idx_invoices_created ON invoices (created_at DESC);

CREATE TABLE IF NOT EXISTS invoice_items (
  id         SERIAL PRIMARY KEY,
  invoice_id INTEGER NOT NULL REFERENCES invoices(id) ON DELETE CASCADE,
  product_id INTEGER NOT NULL REFERENCES products(id),
  size       VARCHAR(50),
  name       VARCHAR(200) NOT NULL,              -- snapshot of product name
  quantity   INTEGER NOT NULL CHECK (quantity > 0),
  unit_price NUMERIC(12,2) NOT NULL,             -- selling price at billing time
  cost_price NUMERIC(12,2) NOT NULL,             -- actual price at billing time (for profit)
  line_total NUMERIC(12,2) NOT NULL
);
ALTER TABLE invoice_items ADD COLUMN IF NOT EXISTS size VARCHAR(50);

-- ---------- MEMBER 1 (stock history; Member 2's invoices create the 'out' rows) ----------
CREATE TABLE IF NOT EXISTS stock_movements (
  id             SERIAL PRIMARY KEY,
  product_id     INTEGER NOT NULL REFERENCES products(id),
  size           VARCHAR(50),
  type           VARCHAR(3)  NOT NULL CHECK (type IN ('in','out')),
  reason         VARCHAR(20) NOT NULL DEFAULT 'manual' CHECK (reason IN ('purchase','sale','manual','correction')),
  quantity       INTEGER NOT NULL CHECK (quantity > 0),
  previous_stock INTEGER,
  new_stock      INTEGER,
  invoice_id     INTEGER REFERENCES invoices(id),
  note           TEXT,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE stock_movements ADD COLUMN IF NOT EXISTS size VARCHAR(50);
CREATE INDEX IF NOT EXISTS idx_movements_product ON stock_movements (product_id, created_at DESC);

-- Remove invalid/composite product size rows created when a joined size summary
-- such as "S, M" was incorrectly treated as one size variant.
WITH removed_sizes AS (
  DELETE FROM product_sizes
  WHERE size NOT IN ('XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL', '4XL')
  RETURNING product_id, size, stock_quantity
), logged_corrections AS (
  INSERT INTO stock_movements (
    product_id, size, type, reason, quantity, previous_stock, new_stock, note
  )
  SELECT product_id, size, 'out', 'correction', stock_quantity, stock_quantity, 0,
         'Unsupported size variant removed during size cleanup'
  FROM removed_sizes
  WHERE stock_quantity > 0
  RETURNING id
)
UPDATE products p
SET stock_quantity = COALESCE((
      SELECT SUM(ps.stock_quantity)
      FROM product_sizes ps
      WHERE ps.product_id = p.id
      AND ps.size IN ('XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL', '4XL')
    ), p.stock_quantity),
    size = (
      SELECT string_agg(ps.size, ', ' ORDER BY
        CASE ps.size
          WHEN 'XS' THEN 1 WHEN 'S' THEN 2 WHEN 'M' THEN 3 WHEN 'L' THEN 4
          WHEN 'XL' THEN 5 WHEN 'XXL' THEN 6 WHEN 'XXXL' THEN 7 WHEN '4XL' THEN 8
          ELSE 9
        END)
      FROM product_sizes ps
      WHERE ps.product_id = p.id
      AND ps.size IN ('XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL', '4XL')
    ),
    updated_at = NOW()
WHERE p.id IN (SELECT DISTINCT product_id FROM removed_sizes);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'product_sizes_supported_size_check'
      AND conrelid = 'product_sizes'::regclass
  ) THEN
    ALTER TABLE product_sizes
      ADD CONSTRAINT product_sizes_supported_size_check
      CHECK (size IN ('XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL', '4XL'));
  END IF;
END $$;

-- ---------- MEMBER 3 ----------
CREATE TABLE IF NOT EXISTS notifications (
  id         SERIAL PRIMARY KEY,
  type       VARCHAR(20) NOT NULL CHECK (type IN ('low_stock','birthday','system')),
  title      VARCHAR(200) NOT NULL,
  body       TEXT,
  data       JSONB,                              -- e.g. {"productId": 5} or {"customerId": 9}
  is_read    BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_notifications_created ON notifications (created_at DESC);

CREATE TABLE IF NOT EXISTS device_tokens (
  id         SERIAL PRIMARY KEY,
  token      TEXT NOT NULL UNIQUE,
  platform   VARCHAR(20),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Only ever ONE row (id = 1)
CREATE TABLE IF NOT EXISTS settings (
  id                        INTEGER PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  default_stock_limit       INTEGER NOT NULL DEFAULT 5,
  dob_reminder_days_before  INTEGER NOT NULL DEFAULT 2,       -- notify admin N days before DOB
  auto_send_customer_wishes BOOLEAN NOT NULL DEFAULT FALSE,   -- only when the client agrees
  wish_message_template     TEXT NOT NULL DEFAULT 'Happy Birthday {name}! Wishing you a wonderful year ahead. - Jai''s Style Hub',
  updated_at                TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
INSERT INTO settings (id) VALUES (1) ON CONFLICT (id) DO NOTHING;
