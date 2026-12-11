-- Additive barcode migration. Existing SKU/code and all product data are preserved.
BEGIN;
CREATE SEQUENCE IF NOT EXISTS product_barcode_seq AS BIGINT MAXVALUE 9999999999;
ALTER TABLE products ADD COLUMN IF NOT EXISTS barcode VARCHAR(48);
ALTER TABLE products ALTER COLUMN barcode SET DEFAULT
  ('JSH' || LPAD(nextval('product_barcode_seq')::text, 10, '0'));
UPDATE products SET barcode = DEFAULT WHERE barcode IS NULL;
ALTER TABLE products ALTER COLUMN barcode SET NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS products_barcode_unique ON products (barcode);
COMMIT;
