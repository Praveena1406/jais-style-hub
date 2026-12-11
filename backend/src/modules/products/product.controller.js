const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const db = require('../../config/db');
const settingsRepo = require('../../db/settingsRepo');
const productService = require('./product.service');
const { normalizeBarcode } = require('./barcode');
const { ok, fail } = require('../../utils/apiResponse');

const clean = v => String(v ?? '').trim();
const positiveInt = v => Number.isInteger(Number(v)) && Number(v) > 0;
const PRODUCT_SIZES = ['XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL', '4XL'];
const PRODUCT_SIZE_KEYS = new Set(PRODUCT_SIZES);
const PRODUCT_SIZE_SQL = PRODUCT_SIZES.map(size => `'${size}'`).join(', ');

const sizeStocks = value => {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return null;

  const entries = Object.entries(value).map(([size, quantity]) => [
    clean(size),
    Number(quantity)
  ]);

  if (entries.some(([size, quantity]) =>
    !PRODUCT_SIZE_KEYS.has(size) || !Number.isInteger(quantity) || quantity < 0
  )) return null;

  return Object.fromEntries(entries);
};

const sizePrices = value => {
  if (value == null) return {};
  if (typeof value !== 'object' || Array.isArray(value)) return null;

  const entries = Object.entries(value).map(([size, price]) => {
    const normalizedSize = clean(size);
    const normalizedPrice =
      price === '' || price == null ? null : Number(price);

    return [normalizedSize, normalizedPrice];
  });

  if (entries.some(([size, price]) =>
    !size || (price !== null && (!Number.isFinite(price) || price < 0))
  )) return null;

  return Object.fromEntries(entries);
};

const normalize = b => {
  const sizes = sizeStocks(b.sizeStocks);
  const prices = sizePrices(b.sizePrices);
  const legacyStock = Number(b.stockQuantity);
  const hasSizeStocks = b.sizeStocks !== undefined;
  const legacySize = clean(b.size);
  const invalidLegacySize = !hasSizeStocks &&
    legacySize !== '' && !PRODUCT_SIZE_KEYS.has(legacySize);

  const mappedSizes = hasSizeStocks
    ? (sizes || {})
    : (
      legacySize && PRODUCT_SIZE_KEYS.has(legacySize)
        ? { [legacySize]: legacyStock }
        : {}
  );

  const stockQuantity = Object.keys(mappedSizes).length
    ? Object.values(mappedSizes).reduce((sum, qty) => sum + qty, 0)
    : legacyStock;

  return {
    name: clean(b.name),
    code: clean(b.code) || null,
    category: clean(b.category) || null,
    size: Object.keys(mappedSizes).join(', ') || null,
    invalidSize: invalidLegacySize,
    color: clean(b.color) || null,
    sizeStocks: mappedSizes,
    sizePrices: prices || {},
    stockQuantity,
    actualPrice: Number(b.actualPrice),
    sellingPrice: Number(b.sellingPrice),
    stockLimit: b.stockLimit == null ? null : Number(b.stockLimit),
    imageUrl: b.imageUrl === undefined ? undefined : clean(b.imageUrl) || null,
    imageBase64: clean(b.imageBase64) || null,
  };
};

const valid = (p, requireCode = false) =>
  p.name &&
  !p.invalidSize &&
  (!requireCode || p.code) &&
  Number.isInteger(p.stockQuantity) &&
  p.stockQuantity >= 0 &&
  Number.isFinite(p.actualPrice) &&
  p.actualPrice >= 0 &&
  Number.isFinite(p.sellingPrice) &&
  p.sellingPrice >= 0 &&
  (
    p.stockLimit === null ||
    (Number.isInteger(p.stockLimit) && p.stockLimit >= 0)
  );

const select = `
  id,
  name,
  code,
  barcode,
  category,
  size,
  color,
  image_url AS "imageUrl",

  COALESCE(
    (
      SELECT json_agg(pi.image_url ORDER BY pi.display_order)
      FROM product_images pi
      WHERE pi.product_id = products.id
    ),
    CASE
      WHEN image_url IS NOT NULL THEN json_build_array(image_url)
      ELSE '[]'::json
    END
  ) AS images,

  CASE WHEN EXISTS (
    SELECT 1 FROM product_sizes ps
    WHERE ps.product_id = products.id
    AND ps.size IN (${PRODUCT_SIZE_SQL})
  ) THEN (
    SELECT COALESCE(SUM(ps.stock_quantity), 0)
    FROM product_sizes ps
    WHERE ps.product_id = products.id
    AND ps.size IN (${PRODUCT_SIZE_SQL})
  ) ELSE stock_quantity END AS "stockQuantity",
  actual_price AS "actualPrice",
  selling_price AS "sellingPrice",
  stock_limit AS "stockLimit",
  is_active AS "isActive",
  created_at AS "createdAt",
  updated_at AS "updatedAt",

  COALESCE(
    (
      SELECT json_object_agg(ps.size, ps.stock_quantity)
      FROM product_sizes ps
      WHERE ps.product_id = products.id
      AND ps.size IN (${PRODUCT_SIZE_SQL})
    ),
    '{}'::json
  ) AS "sizeStocks",

  COALESCE(
  (
    SELECT json_object_agg(ps.size, ps.selling_price)
    FROM product_sizes ps
    WHERE ps.product_id = products.id
    AND ps.size IN (${PRODUCT_SIZE_SQL})
    AND ps.selling_price IS NOT NULL
  ),
  '{}'::json
) AS "sizePrices",

  COALESCE(
    (
      SELECT json_object_agg(ps.size, ps.stock_quantity)
      FROM product_sizes ps
      WHERE ps.product_id = products.id
      AND ps.size IN (${PRODUCT_SIZE_SQL})
      AND ps.stock_quantity <= products.stock_limit
    ),
    '{}'::json
  ) AS "lowStockSizes"
`;


// Save one image to uploads folder
function saveImage(data) {
  const match = /^data:image\/(jpeg|png|webp);base64,([A-Za-z0-9+/=]+)$/.exec(data);

  if (!match) {
    throw Object.assign(
      new Error('Choose a JPG, PNG or WebP product image'),
      { status: 400 }
    );
  }

  const bytes = Buffer.from(match[2], 'base64');

  if (!bytes.length || bytes.length > 5 * 1024 * 1024) {
    throw Object.assign(
      new Error('Product image must be smaller than 5 MB'),
      { status: 400 }
    );
  }

  const directory = path.join(
    __dirname,
    '../../../uploads/product-images'
  );

  fs.mkdirSync(directory, { recursive: true });

  const filename =
    `${crypto.randomBytes(16).toString('hex')}.${match[1] === 'jpeg' ? 'jpg' : match[1]}`;

  fs.writeFileSync(path.join(directory, filename), bytes);

  return `/uploads/product-images/${filename}`;
}


// Save maximum 4 product images
function saveProductImages(images) {
  if (!Array.isArray(images) || images.length > 4) {
    throw Object.assign(
      new Error('A maximum of 4 product images is allowed'),
      { status: 400 }
    );
  }

  return images.map(image => {
    if (typeof image !== 'string' || !image.trim()) {
      throw Object.assign(
        new Error('Invalid product image'),
        { status: 400 }
      );
    }

    return image.startsWith('data:image/')
      ? saveImage(image)
      : image;
  });
}


// Insert or update product sizes

async function insertSizeStocks(
  client,
  productId,
  sizes,
  prices,
  stockLimit
) {
  const keys = Object.keys(sizes);

  await db.query(
    `DELETE FROM product_sizes
     WHERE product_id = $1
     AND NOT (size = ANY($2::text[]))`,
    [productId, keys],
    client
  );

  for (const [size, quantity] of Object.entries(sizes)) {
    await db.query(
      `INSERT INTO product_sizes (
        product_id,
        size,
        stock_quantity,
        selling_price
      )
      VALUES ($1, $2, $3, $4)
      ON CONFLICT (product_id, size)
      DO UPDATE SET
        stock_quantity = EXCLUDED.stock_quantity,
        selling_price = EXCLUDED.selling_price,
        low_stock_alert_sent = CASE
          WHEN EXCLUDED.stock_quantity > $5 THEN FALSE
          ELSE product_sizes.low_stock_alert_sent
        END`,
      [
        productId,
        size,
        quantity,
        Object.prototype.hasOwnProperty.call(prices, size)
          ? prices[size]
          : null,
        stockLimit
      ],
      client
    );
  }
}



// Create product with multiple images
async function createProduct(client, body, defaultLimit) {
  const p = normalize(body);
  const barcode = normalizeBarcode(body.barcode);

  if (
  !valid(p) ||
  (!sizeStocks(body.sizeStocks) && body.sizeStocks !== undefined) ||
  sizePrices(body.sizePrices) === null
){
    throw Object.assign(
      new Error('Enter a product ID, product name and valid non-negative size stock'),
      { status: 400 }
    );
  }

  const stockLimit = p.stockLimit ?? defaultLimit;

  const imageInputs = Object.prototype.hasOwnProperty.call(body, 'images')
    ? body.images
    : (
        p.imageBase64
          ? [p.imageBase64]
          : (p.imageUrl ? [p.imageUrl] : [])
      );

  const productImages = saveProductImages(imageInputs);

  const imageUrl = productImages[0] || null;

  // Database unique index covers active and inactive products. Generated
  // values skip any previously registered external barcode with the same text.
  let rows = [];
  for (let attempt = 0; attempt < 100 && rows.length === 0; attempt++) {
    const result = await db.query(
    `INSERT INTO products(
      name,
      code,
      category,
      size,
      color,
      image_url,
      stock_quantity,
      actual_price,
      selling_price,
      stock_limit,
      barcode
    )
    VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,${barcode ? '$11' : 'DEFAULT'})
    ON CONFLICT (barcode) DO NOTHING
    RETURNING id`,
    [
      p.name,
      p.code,
      p.category,
      p.size,
      p.color,
      imageUrl,
      p.stockQuantity,
      p.actualPrice,
      p.sellingPrice,
      stockLimit,
      ...(barcode ? [barcode] : [])
    ],
    client
  );
    rows = result.rows;
    if (barcode && rows.length === 0) {
      throw Object.assign(new Error('Barcode is already registered to a product'), { status: 409 });
    }
  }
  if (!rows.length) {
    throw Object.assign(new Error('Could not allocate a barcode; try again'), { status: 503 });
  }

  // Generate product code
  if (!p.code) {
    await db.query(
      `UPDATE products
       SET code = $1
       WHERE id = $2`,
      [
        `JSH-${String(rows[0].id).padStart(6, '0')}`,
        rows[0].id
      ],
      client
    );
  }

  // Save all product images
  for (const [index, image] of productImages.entries()) {
    await db.query(
      `INSERT INTO product_images(
        product_id,
        image_url,
        display_order
      )
      VALUES($1,$2,$3)`,
      [
        rows[0].id,
        image,
        index + 1
      ],
      client
    );
  }

  await insertSizeStocks(
  client,
  rows[0].id,
  p.sizeStocks,
  p.sizePrices,
  stockLimit
);

  // Opening stock movements
  if (Object.keys(p.sizeStocks).length) {
    for (const [size, quantity] of Object.entries(p.sizeStocks)) {
      if (quantity === 0) continue;

      await db.query(
        `INSERT INTO stock_movements(
          product_id,
          size,
          type,
          reason,
          quantity,
          previous_stock,
          new_stock,
          note
        )
        VALUES($1,$2,'in','purchase',$3,0,$3,'Opening stock')`,
        [rows[0].id, size, quantity],
        client
      );
    }
  } else if (p.stockQuantity > 0) {
    await db.query(
      `INSERT INTO stock_movements(
        product_id,
        type,
        reason,
        quantity,
        previous_stock,
        new_stock,
        note
      )
      VALUES($1,'in','purchase',$2,0,$2,'Opening stock')`,
      [rows[0].id, p.stockQuantity],
      client
    );
  }

  return rows[0].id;
}


// Get product list
exports.list = async (req, res, next) => {
  try {
    const search = clean(req.query.search);
    const page = Math.max(1, parseInt(req.query.page) || 1);
    const limit = Math.min(100, Math.max(1, parseInt(req.query.limit) || 50));
    const offset = (page - 1) * limit;

    const active =
      req.query.active === 'all'
        ? null
        : req.query.active === 'false'
          ? false
          : true;

    const { rows } = await db.query(
      `SELECT ${select}
       FROM products
       WHERE (
         $1 = ''
         OR name ILIKE '%' || $1 || '%'
         OR COALESCE(code,'') ILIKE '%' || $1 || '%'
         OR barcode ILIKE '%' || $1 || '%'
         OR COALESCE(category,'') ILIKE '%' || $1 || '%'
         OR id::text ILIKE '%' || $1 || '%'
       )
       AND ($2::boolean IS NULL OR is_active = $2)
       ORDER BY created_at DESC
       LIMIT $3 OFFSET $4`,
      [search, active, limit, offset]
    );

    const count = await db.query(
      `SELECT COUNT(*)::int AS total
       FROM products
       WHERE (
         $1 = ''
         OR name ILIKE '%' || $1 || '%'
         OR COALESCE(code,'') ILIKE '%' || $1 || '%'
         OR barcode ILIKE '%' || $1 || '%'
         OR COALESCE(category,'') ILIKE '%' || $1 || '%'
         OR id::text ILIKE '%' || $1 || '%'
       )
       AND ($2::boolean IS NULL OR is_active = $2)`,
      [search, active]
    );

    return ok(res, {
      items: rows,
      total: count.rows[0].total,
      page,
      limit
    });

  } catch (e) {
    next(e);
  }
};


// Create product API
exports.create = async (req, res, next) => {
  try {
    const settings = await settingsRepo.getSettings();

    const id = await db.withTransaction(client =>
      createProduct(client, req.body, settings.defaultStockLimit)
    );

    const { rows } = await db.query(
      `SELECT ${select} FROM products WHERE id = $1`,
      [id]
    );

    await productService.checkLowStock(id);

    return ok(res, rows[0], 'Product created', 201);

  } catch (e) {
    next(e);
  }
};


// Bulk create products
exports.bulkCreate = async (req, res, next) => {
  try {
    const items = req.body?.products;

    if (!Array.isArray(items) || items.length === 0 || items.length > 500) {
      return fail(res, 'Upload between 1 and 500 product rows');
    }

    const settings = await settingsRepo.getSettings();

    const ids = await db.withTransaction(async client => {
      const saved = [];

      for (const item of items) {
        saved.push(
          await createProduct(client, item, settings.defaultStockLimit)
        );
      }

      return saved;
    });

    const products = await db.query(
      `SELECT ${select}
       FROM products
       WHERE id = ANY($1::int[])
       ORDER BY id`,
      [ids]
    );

    for (const id of ids) {
      await productService.checkLowStock(id);
    }

    return ok(
      res,
      {
        saved: products.rows.length,
        items: products.rows
      },
      'Products imported',
      201
    );

  } catch (e) {
    next(e);
  }
};


// Exact barcode lookup (not limited to the first page of products).
exports.byBarcode = async (req, res, next) => {
  try {
    const barcode = normalizeBarcode(req.query.barcode);
    if (!barcode) return fail(res, 'Enter a barcode', 400);
    const { rows } = await db.query(
      `SELECT ${select} FROM products WHERE barcode = $1`, [barcode]
    );
    if (!rows[0]) return fail(res, 'Barcode not registered', 404);
    if (!rows[0].isActive) return fail(res, 'Barcode belongs to an inactive product', 409);
    return ok(res, rows[0]);
  } catch (e) {
    next(e);
  }
};

// Get single product
exports.getOne = async (req, res, next) => {
  try {
    const { rows } = await db.query(
      `SELECT ${select}
       FROM products
       WHERE id = $1 AND is_active = TRUE`,
      [req.params.id]
    );

    return rows[0]
      ? ok(res, rows[0])
      : fail(res, 'Product not found', 404);

  } catch (e) {
    next(e);
  }
};


// Update product and its images
exports.update = async (req, res, next) => {
  try {
    const p = normalize(req.body);

    if (
  !valid(p) ||
  (!sizeStocks(req.body.sizeStocks) && req.body.sizeStocks !== undefined) ||
  sizePrices(req.body.sizePrices) === null
) {
      return fail(
        res,
        'Enter valid product details and non-negative size stock'
      );
    }

    const settings = await settingsRepo.getSettings();
    const limit = p.stockLimit ?? settings.defaultStockLimit;

    const hasImagesArray =
      Object.prototype.hasOwnProperty.call(req.body, 'images');

    const hasLegacyImage =
      p.imageBase64 !== null || p.imageUrl !== undefined;

    const updated = await db.withTransaction(async client => {
      const old = await db.query(
        `SELECT
          stock_quantity AS "stockQuantity",
          barcode,
          image_url AS "imageUrl"
         FROM products
         WHERE id = $1
         AND is_active = TRUE
         FOR UPDATE`,
        [req.params.id],
        client
      );

      if (!old.rows[0]) return null;
      if (req.body.barcode !== undefined && normalizeBarcode(req.body.barcode) !== old.rows[0].barcode) {
        throw Object.assign(new Error('A saved product barcode cannot be changed'), { status: 400 });
      }

      const before = old.rows[0].stockQuantity;

      const oldSizes = await db.query(
        `SELECT
          size,
          stock_quantity AS "stockQuantity"
         FROM product_sizes
         WHERE product_id = $1`,
        [req.params.id],
        client
      );

      let finalImage = old.rows[0].imageUrl;

      // Replace gallery only when images are supplied
      if (hasImagesArray || hasLegacyImage) {
        const imageInputs = hasImagesArray
          ? req.body.images
          : (
              p.imageBase64
                ? [p.imageBase64]
                : (p.imageUrl ? [p.imageUrl] : [])
            );

        const productImages = saveProductImages(imageInputs);

        finalImage = productImages[0] || null;

        await db.query(
          `DELETE FROM product_images
           WHERE product_id = $1`,
          [req.params.id],
          client
        );

        for (const [index, image] of productImages.entries()) {
          await db.query(
            `INSERT INTO product_images(
              product_id,
              image_url,
              display_order
            )
            VALUES($1,$2,$3)`,
            [req.params.id, image, index + 1],
            client
          );
        }
      }

      const { rows } = await db.query(
        `UPDATE products SET
          name = $1,
          code = $2,
          category = $3,
          size = $4,
          color = $5,
          image_url = $6,
          stock_quantity = $7::integer,
          actual_price = $8,
          selling_price = $9,
          stock_limit = $10::integer,
          low_stock_alert_sent = CASE
            WHEN $7::integer > $10::integer THEN FALSE
            ELSE low_stock_alert_sent
          END,
          updated_at = NOW()
        WHERE id = $11
        AND is_active = TRUE
        RETURNING id`,
        [
          p.name,
          p.code,
          p.category,
          p.size,
          p.color,
          finalImage,
          p.stockQuantity,
          p.actualPrice,
          p.sellingPrice,
          limit,
          req.params.id
        ],
        client
      );

      await insertSizeStocks(
  client,
  req.params.id,
  p.sizeStocks,
  p.sizePrices,
  limit
);

      // Record size stock changes
      const oldSizeMap = Object.fromEntries(
        oldSizes.rows.map(row => [row.size, row.stockQuantity])
      );

      const sizeKeys = new Set([
        ...Object.keys(oldSizeMap),
        ...Object.keys(p.sizeStocks)
      ]);

      for (const size of sizeKeys) {
        const previous = oldSizeMap[size] ?? 0;
        const next = p.sizeStocks[size] ?? 0;

        if (previous === next) continue;

        await db.query(
          `INSERT INTO stock_movements(
            product_id,
            size,
            type,
            reason,
            quantity,
            previous_stock,
            new_stock,
            note
          )
          VALUES(
            $1,$2,$3,'correction',$4,$5,$6,
            'Size stock corrected while editing product'
          )`,
          [
            req.params.id,
            size,
            next > previous ? 'in' : 'out',
            Math.abs(next - previous),
            previous,
            next
          ],
          client
        );
      }

      if (!sizeKeys.size && before !== p.stockQuantity) {
        await db.query(
          `INSERT INTO stock_movements(
            product_id,
            type,
            reason,
            quantity,
            previous_stock,
            new_stock,
            note
          )
          VALUES(
            $1,$2,'correction',$3,$4,$5,
            'Stock corrected while editing product'
          )`,
          [
            req.params.id,
            p.stockQuantity > before ? 'in' : 'out',
            Math.abs(p.stockQuantity - before),
            before,
            p.stockQuantity
          ],
          client
        );
      }

      return rows[0];
    });

    if (!updated) {
      return fail(res, 'Product not found', 404);
    }

    const { rows } = await db.query(
      `SELECT ${select}
       FROM products
       WHERE id = $1`,
      [req.params.id]
    );

    await productService.checkLowStock(Number(req.params.id));

    return ok(res, rows[0], 'Product updated');

  } catch (e) {
    next(e);
  }
};


// Adjust stock
async function adjust(req, res, next, type) {
  try {
    const qty = Number(req.body.quantity);
    const size = clean(req.body.size) || null;

    if (!positiveInt(qty)) {
      return fail(res, 'Quantity must be a positive whole number');
    }
    if (size && !PRODUCT_SIZES.includes(size)) {
      return fail(res, 'Choose a supported product size');
    }

    const result = await db.withTransaction(async client => {
      const { rows } = await db.query(
        `SELECT
          id,
          stock_quantity AS "stockQuantity"
         FROM products
         WHERE id = $1
         AND is_active = TRUE
         FOR UPDATE`,
        [req.params.id],
        client
      );

      if (!rows[0]) {
        throw Object.assign(
          new Error('Product not found'),
          { status: 404 }
        );
      }

      const variants = await db.query(
        `SELECT stock_quantity AS "stockQuantity"
         FROM product_sizes
         WHERE product_id = $1
         AND size = $2
         FOR UPDATE`,
        [req.params.id, size],
        client
      );

      if (size && !variants.rows[0]) {
        throw Object.assign(
          new Error(`Size ${size} is not configured for this product`),
          { status: 400 }
        );
      }

      const old =
        variants.rows[0]?.stockQuantity ?? rows[0].stockQuantity;

      if (type === 'out' && old < qty) {
        throw Object.assign(
          new Error(
            `Only ${old} item(s) available${size ? ` in size ${size}` : ''}`
          ),
          { status: 400 }
        );
      }

      const next = old + (type === 'in' ? qty : -qty);

      if (size) {
        const stockLimitResult = await db.query(
          `SELECT stock_limit AS "stockLimit"
           FROM products
           WHERE id = $1`,
          [req.params.id],
          client
        );

        const stockLimit = Number(stockLimitResult.rows[0].stockLimit);

        if (!Number.isInteger(stockLimit)) {
          throw new Error('Invalid product stock limit');
        }

        await db.query(
          `UPDATE product_sizes
           SET stock_quantity = $1::integer,
               low_stock_alert_sent = CASE
                 WHEN $1::integer > $2::integer THEN FALSE
                 ELSE low_stock_alert_sent
               END
           WHERE product_id = $3
           AND size = $4`,
          [next, stockLimit, req.params.id, size],
          client
        );

        await db.query(
          `UPDATE products
           SET stock_quantity = (
             SELECT COALESCE(SUM(stock_quantity), 0)
             FROM product_sizes
           WHERE product_id = $1
           AND size IN (${PRODUCT_SIZE_SQL})
           ),
           updated_at = NOW()
           WHERE id = $1`,
          [req.params.id],
          client
        );

      } else {
        await db.query(
          `UPDATE products
           SET stock_quantity = $1,
               low_stock_alert_sent = CASE
                 WHEN $1 > stock_limit THEN FALSE
                 ELSE low_stock_alert_sent
               END,
               updated_at = NOW()
           WHERE id = $2`,
          [next, req.params.id],
          client
        );
      }

      await db.query(
        `INSERT INTO stock_movements(
          product_id,
          size,
          type,
          reason,
          quantity,
          previous_stock,
          new_stock,
          note
        )
        VALUES($1,$2,$3,'manual',$4,$5,$6,$7)`,
        [
          req.params.id,
          size,
          type,
          qty,
          old,
          next,
          clean(req.body.note) || null
        ],
        client
      );

      return {
        productId: Number(req.params.id),
        size,
        previousStock: old,
        newStock: next
      };
    });

    await productService.checkLowStock(Number(req.params.id));

    return ok(res, result, 'Stock adjusted');

  } catch (e) {
    next(e);
  }
}

exports.stockIn = (req, res, next) =>
  adjust(req, res, next, 'in');

exports.stockOut = (req, res, next) =>
  adjust(req, res, next, 'out');


// Low stock products
exports.lowStock = async (req, res, next) => {
  try {
    const { rows } = await db.query(
      `SELECT ${select}
       FROM products
       WHERE is_active = TRUE
       AND (
         stock_quantity <= stock_limit
         OR EXISTS (
           SELECT 1
           FROM product_sizes ps
           WHERE ps.product_id = products.id
           AND ps.size IN (${PRODUCT_SIZE_SQL})
           AND ps.stock_quantity <= products.stock_limit
         )
       )
       ORDER BY stock_quantity ASC`
    );

    return ok(res, rows);

  } catch (e) {
    next(e);
  }
};


// Product stock movements
exports.productMovements = async (req, res, next) => {
  try {
    const { rows } = await db.query(
      `SELECT
        m.id,
        m.product_id AS "productId",
        p.name AS "productName",
        m.size,
        m.type,
        m.reason,
        m.quantity,
        m.previous_stock AS "previousStock",
        m.new_stock AS "newStock",
        m.invoice_id AS "invoiceId",
        m.note,
        m.created_at AS "createdAt"
       FROM stock_movements m
       JOIN products p ON p.id = m.product_id
       WHERE m.product_id = $1
       ORDER BY m.created_at DESC
       LIMIT 100`,
      [req.params.id]
    );

    return ok(res, rows);

  } catch (e) {
    next(e);
  }
};


// All stock movements
exports.allMovements = async (req, res, next) => {
  try {
    const type = ['in', 'out'].includes(req.query.type)
      ? req.query.type
      : null;

    const { rows } = await db.query(
      `SELECT
        m.id,
        m.product_id AS "productId",
        p.name AS "productName",
        m.size,
        m.type,
        m.reason,
        m.quantity,
        m.previous_stock AS "previousStock",
        m.new_stock AS "newStock",
        m.invoice_id AS "invoiceId",
        m.note,
        m.created_at AS "createdAt"
       FROM stock_movements m
       JOIN products p ON p.id = m.product_id
       WHERE ($1::text IS NULL OR m.type = $1)
       ORDER BY m.created_at DESC
       LIMIT 300`,
      [type]
    );

    return ok(res, rows);

  } catch (e) {
    next(e);
  }
};


// Soft delete product
exports.remove = async (req, res, next) => {
  try {
    const { rows } = await db.query(
      `UPDATE products
       SET is_active = FALSE,
           updated_at = NOW()
       WHERE id = $1
       AND is_active = TRUE
       RETURNING id`,
      [req.params.id]
    );

    return rows[0]
      ? ok(res, { id: rows[0].id }, 'Product deleted')
      : fail(res, 'Product not found', 404);

  } catch (e) {
    next(e);
  }
};
