const test = require('node:test');
const assert = require('node:assert/strict');
const { normalizeBarcode } = require('../src/modules/products/barcode');

// Controller tests use a small in-memory DB double: no live shop database is
// modified. PostgreSQL integration and device scanning must be verified separately.
const products = new Map();
let id = 0;
let sequence = 0;
const rows = value => ({ rows: value, rowCount: value.length });
const fakeDb = {
  async query(sql, params) {
    const q = sql.replace(/\s+/g, ' ').trim();
    if (q.startsWith('INSERT INTO products(')) {
      assert.match(q, /ON CONFLICT \(barcode\) DO NOTHING/);
      const barcode = params[10] ?? `JSH${String(++sequence).padStart(10, '0')}`;
      if ([...products.values()].some(p => p.barcode === barcode)) return rows([]);
      const p = { id: ++id, name: params[0], code: params[1], barcode,
        stockQuantity: params[6], isActive: true };
      products.set(p.id, p);
      return rows([{ id: p.id }]);
    }
    if (q.startsWith('UPDATE products SET code')) {
      products.get(params[1]).code = params[0];
      return rows([]);
    }
    if (q.startsWith('DELETE FROM product_sizes') || q.startsWith('INSERT INTO product_sizes') || q.startsWith('INSERT INTO stock_movements')) return rows([]);
    if (q.includes('FROM products WHERE barcode = $1')) {
      assert.match(q, /SELECT id, name, code, barcode,/);
      return rows([...products.values()].filter(p => p.barcode === params[0]));
    }
    if (q.includes('WHERE id = ANY($1::int[])')) return rows(params[0].map(i => products.get(i)));
    if (q.includes('FROM products WHERE id = $1') && q.includes('FOR UPDATE')) {
      return rows([products.get(Number(params[0]))].filter(Boolean));
    }
    if (q.includes('FROM products WHERE id = $1')) return rows([products.get(Number(params[0]))].filter(Boolean));
    throw Error(`Unexpected SQL in test: ${q}`);
  },
  async withTransaction(work) {
    const backup = structuredClone(products);
    try { return await work({}); }
    catch (error) {
      products.clear();
      for (const [key, product] of backup) products.set(key, product);
      throw error;
    }
  },
};
function stub(path, exports) {
  const filename = require.resolve(path);
  require.cache[filename] = { id: filename, filename, loaded: true, exports };
}
stub('../src/config/db', fakeDb);
stub('../src/db/settingsRepo', { getSettings: async () => ({ defaultStockLimit: 5 }) });
stub('../src/modules/products/product.service', { checkLowStock: async () => {} });
const controller = require('../src/modules/products/product.controller');
const valid = { name: 'Cotton shirt', stockQuantity: 10, actualPrice: 100, sellingPrice: 200 };
async function call(handler, req) {
  let result;
  const res = { status(status) { this.code = status; return this; }, json(body) { result = { status: this.code, ...body }; return result; } };
  await handler(req, res, error => { result = { status: error.status || 500, message: error.message }; });
  return result;
}

test('barcode validation preserves leading zeros and case', () => {
  assert.equal(normalizeBarcode(' 00123456789 '), '00123456789');
  assert.equal(normalizeBarcode('AbC-12'), 'AbC-12');
  assert.equal(normalizeBarcode(undefined), null);
  assert.throws(() => normalizeBarcode(1234), /must be text/);
  assert.throws(() => normalizeBarcode('x'.repeat(49)), /printable ASCII/);
  assert.throws(() => normalizeBarcode('a\nb'), /printable ASCII/);
});

test('single creation allocates barcode independently of existing SKU', async () => {
  const result = await call(controller.create, { body: { ...valid, code: 'EXISTING-SKU' } });
  assert.equal(result.status, 201);
  assert.equal(result.data.code, 'EXISTING-SKU');
  assert.match(result.data.barcode, /^JSH\d{10}$/);
});

test('bulk creation assigns distinct barcodes and returns products for printing', async () => {
  const result = await call(controller.bulkCreate, { body: { products: [valid, valid, valid] } });
  assert.equal(result.status, 201);
  assert.equal(result.data.saved, 3);
  assert.equal(new Set(result.data.items.map(p => p.barcode)).size, 3);
});

test('external scan registration retains barcode and prevents duplicates', async () => {
  const body = { ...valid, barcode: '001234567890' };
  const result = await call(controller.create, { body });
  assert.equal(result.status, 201);
  assert.equal(result.data.barcode, body.barcode);
  assert.equal((await call(controller.create, { body })).status, 409);
  const lookup = await call(controller.byBarcode, { query: { barcode: body.barcode } });
  assert.equal(lookup.status, 200);
  assert.equal(lookup.data.id, result.data.id);
});

test('lookup is exact; missing and inactive products are distinguished', async () => {
  assert.equal((await call(controller.byBarcode, { query: { barcode: '0012345' } })).status, 404);
  assert.equal((await call(controller.byBarcode, { query: {} })).status, 400);
  const p = [...products.values()].find(x => x.barcode === '001234567890');
  p.isActive = false;
  assert.equal((await call(controller.byBarcode, { query: { barcode: p.barcode } })).status, 409);
  assert.equal((await call(controller.create, { body: { ...valid, barcode: p.barcode } })).status, 409);
  p.isActive = true;
});

test('an existing printed barcode cannot be changed on edit', async () => {
  const p = [...products.values()][0];
  const result = await call(controller.update, { params: { id: p.id }, body: { ...valid, barcode: 'CHANGED' } });
  assert.equal(result.status, 400);
  assert.match(result.message, /cannot be changed/);
});

test('automatic generation skips a conflicting externally registered barcode', async () => {
  const upcoming = `JSH${String(sequence + 1).padStart(10, '0')}`;
  assert.equal((await call(controller.create, { body: { ...valid, barcode: upcoming } })).status, 201);
  const result = await call(controller.create, { body: valid });
  assert.equal(result.status, 201);
  assert.notEqual(result.data.barcode, upcoming);
});

test('duplicate in bulk request rolls back the whole import', async () => {
  const before = products.size;
  const body = { products: [{ ...valid, barcode: 'DUPLICATE' }, { ...valid, barcode: 'DUPLICATE' }] };
  assert.equal((await call(controller.bulkCreate, { body })).status, 409);
  assert.equal(products.size, before);
});
