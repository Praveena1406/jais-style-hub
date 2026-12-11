-- Remove joined/unsupported size labels and keep product stock totals in sync.
BEGIN;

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

COMMIT;
