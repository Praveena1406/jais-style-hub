const db = require('../../config/db');
const { ok, fail } = require('../../utils/apiResponse');

const clean = (v) => String(v ?? '').trim();
const validPhone = (v) => /^[0-9+\-\s()]{7,20}$/.test(clean(v));
const normalize = (row = {}) => ({
  name: clean(row.name),
  phone: clean(row.phone),
  dob: clean(row.dob) || null,
  email: clean(row.email) || null,
  whatsappNumber: clean(row.whatsappNumber ?? row.whatsapp_number ?? row.whatsapp) || null,
});

exports.list = async (req, res, next) => {
  try {
    const search = clean(req.query.search);
    const { rows } = await db.query(
      `SELECT id, name, phone, dob, email, whatsapp_number AS "whatsappNumber",
              created_at AS "createdAt"
       FROM customers
       WHERE ($1 = '' OR name ILIKE '%' || $1 || '%' OR phone ILIKE '%' || $1 || '%' OR COALESCE(email,'') ILIKE '%' || $1 || '%')
       ORDER BY created_at DESC LIMIT 500`,
      [search]
    );
    return ok(res, rows);
  } catch (e) { next(e); }
};

exports.create = async (req, res, next) => {
  try {
    const c = normalize(req.body);
    if (!c.name) return fail(res, 'Customer name is required');
    if (!validPhone(c.phone)) return fail(res, 'Enter a valid phone number');
    if (c.email && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(c.email)) return fail(res, 'Enter a valid Gmail/email address');
    if (c.dob && !/^\d{4}-\d{2}-\d{2}$/.test(c.dob)) return fail(res, 'Date of birth must be YYYY-MM-DD');
    const { rows } = await db.query(
      `INSERT INTO customers (name, phone, dob, email, whatsapp_number)
       VALUES ($1,$2,$3,$4,$5)
       ON CONFLICT (phone) DO UPDATE SET
         name=EXCLUDED.name, dob=COALESCE(EXCLUDED.dob, customers.dob),
         email=COALESCE(EXCLUDED.email, customers.email),
         whatsapp_number=COALESCE(EXCLUDED.whatsapp_number, customers.whatsapp_number),
         updated_at=NOW()
       RETURNING id, name, phone, dob, email, whatsapp_number AS "whatsappNumber"`,
      [c.name, c.phone, c.dob, c.email, c.whatsappNumber]
    );
    return ok(res, rows[0], 'Customer saved', 201);
  } catch (e) { next(e); }
};

exports.bulkCreate = async (req, res, next) => {
  try {
    const input = req.body?.customers;
    if (!Array.isArray(input) || input.length === 0) return fail(res, 'Upload a CSV containing customer rows');
    if (input.length > 2000) return fail(res, 'Maximum 2,000 customers per upload');
    const valid = [], errors = [];
    input.forEach((raw, i) => {
      const c = normalize(raw);
      if (!c.name || !validPhone(c.phone)) errors.push({ row: i + 2, reason: 'Name and valid phone number are required' });
      else valid.push({ ...c, row: i + 2 });
    });
    let saved = 0;
    await db.withTransaction(async (client) => {
      for (const c of valid) {
        await db.query(
          `INSERT INTO customers (name, phone, dob, email, whatsapp_number)
           VALUES ($1,$2,$3,$4,$5)
           ON CONFLICT (phone) DO UPDATE SET
             name=EXCLUDED.name, dob=COALESCE(EXCLUDED.dob, customers.dob),
             email=COALESCE(EXCLUDED.email, customers.email),
             whatsapp_number=COALESCE(EXCLUDED.whatsapp_number, customers.whatsapp_number),
             updated_at=NOW()`,
          [c.name, c.phone, c.dob, c.email, c.whatsappNumber], client
        );
        saved++;
      }
    });
    return ok(res, { saved, rejected: errors.length, errors }, `Imported ${saved} customer(s)`);
  } catch (e) { next(e); }
};

exports.searchByPhone = async (req, res, next) => {
  try {
    const phone = clean(req.query.phone);
    const { rows } = await db.query(
      `SELECT id, name, phone, dob, email, whatsapp_number AS "whatsappNumber"
       FROM customers WHERE phone = $1 LIMIT 1`, [phone]
    );
    return ok(res, rows[0] || null);
  } catch (e) { next(e); }
};
