// Admin authentication. Initial credentials come from environment variables;
// password changes are persisted as a scrypt hash in PostgreSQL.
const router = require('express').Router();
const jwt = require('jsonwebtoken');
const crypto = require('crypto');
const { promisify } = require('util');
const nodemailer = require('nodemailer');
const db = require('../../config/db');
const auth = require('../../middleware/auth.middleware');
const scrypt = promisify(crypto.scrypt);

async function ensureAuthTables() {
  await db.query(`CREATE TABLE IF NOT EXISTS admin_auth (
    id INTEGER PRIMARY KEY DEFAULT 1 CHECK (id=1),
    password_hash TEXT NOT NULL,
    password_salt TEXT NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
  )`);
  await db.query('ALTER TABLE admin_auth ADD COLUMN IF NOT EXISTS password_salt TEXT');
  await db.query(`CREATE TABLE IF NOT EXISTS admin_password_resets (
    id INTEGER PRIMARY KEY DEFAULT 1 CHECK (id=1),
    email VARCHAR(254) NOT NULL,
    code_hash TEXT NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
  )`);
}
async function hashPassword(password, salt = crypto.randomBytes(16).toString('hex')) {
  const hash = await scrypt(password, salt, 64);
  return { salt, hash: hash.toString('hex') };
}
async function passwordMatches(password) {
  await ensureAuthTables();
  const { rows } = await db.query('SELECT password_hash AS hash,password_salt AS salt FROM admin_auth WHERE id=1');
  if (!rows[0]) return password === process.env.ADMIN_PASSWORD;
  if (!rows[0].salt) {
    if (password !== process.env.ADMIN_PASSWORD) return false;
    await savePassword(password);
    return true;
  }
  const candidate = await hashPassword(password, rows[0].salt);
  const storedHash = Buffer.from(rows[0].hash, 'hex');
  if (storedHash.length !== 64) return false;
  return crypto.timingSafeEqual(Buffer.from(candidate.hash, 'hex'), storedHash);
}
async function savePassword(password) {
  const { salt, hash } = await hashPassword(password);
  await db.query(`INSERT INTO admin_auth(id,password_hash,password_salt) VALUES(1,$1,$2)
    ON CONFLICT(id) DO UPDATE SET password_hash=EXCLUDED.password_hash,password_salt=EXCLUDED.password_salt,updated_at=NOW()`, [hash, salt]);
}

router.post('/login', async (req, res, next) => {
  try {
    const { username, password } = req.body || {};
    const validUser = username === process.env.ADMIN_USERNAME;
    const validPassword = typeof password === 'string' && await passwordMatches(password);
    if (!validUser || !validPassword) {
      return res.status(401).json({ success: false, data: null, message: 'Wrong username or password' });
    }
    const token = jwt.sign({ role: 'admin', username }, process.env.JWT_SECRET, { expiresIn: '30d' });
    res.json({ success: true, data: { token }, message: 'Logged in' });
  } catch (e) { next(e); }
});

router.post('/change-password', auth, async (req, res, next) => {
  try {
    const { currentPassword, newPassword } = req.body || {};
    if (typeof newPassword !== 'string' || newPassword.length < 8) {
      return res.status(400).json({ success: false, data: null, message: 'New password must contain at least 8 characters' });
    }
    if (!await passwordMatches(String(currentPassword || ''))) {
      return res.status(400).json({ success: false, data: null, message: 'Current password is incorrect' });
    }
    await savePassword(newPassword);
    res.json({ success: true, data: {}, message: 'Password changed successfully' });
  } catch (e) { next(e); }
});

router.post('/forgot-password', async (req, res, next) => {
  try {
    const email = String(req.body?.email || '').trim().toLowerCase();
    const adminEmail = String(process.env.ADMIN_EMAIL || '').trim().toLowerCase();
    if (!adminEmail || email !== adminEmail) {
      return res.status(200).json({ success: true, data: {}, message: 'If the registered email matches, a reset code will be sent.' });
    }
    if (!process.env.SMTP_USER || !process.env.SMTP_PASS) {
      return res.status(503).json({ success: false, data: null, message: 'Email delivery is not configured. Set SMTP_USER and SMTP_PASS in backend environment variables.' });
    }
    await ensureAuthTables();
    const code = String(crypto.randomInt(100000, 1000000));
    const codeHash = crypto.createHash('sha256').update(code).digest('hex');
    await db.query(`INSERT INTO admin_password_resets(id,email,code_hash,expires_at)
      VALUES(1,$1,$2,NOW()+INTERVAL '10 minutes')
      ON CONFLICT(id) DO UPDATE SET email=EXCLUDED.email,code_hash=EXCLUDED.code_hash,expires_at=EXCLUDED.expires_at,created_at=NOW()`,
      [adminEmail, codeHash]);
    const transporter = nodemailer.createTransport({
      service: 'gmail',
      auth: { user: process.env.SMTP_USER, pass: process.env.SMTP_PASS },
    });
    await transporter.sendMail({
      from: process.env.SMTP_USER,
      to: adminEmail,
      subject: 'Jai’s Style Hub password reset code',
      text: `Your password reset code is ${code}. It expires in 10 minutes. If you did not request this, ignore this email.`,
    });
    res.json({ success: true, data: {}, message: 'A reset code has been sent to your registered Gmail address.' });
  } catch (e) { next(e); }
});

router.post('/reset-password', async (req, res, next) => {
  try {
    const email = String(req.body?.email || '').trim().toLowerCase();
    const code = String(req.body?.code || '').trim();
    const password = String(req.body?.newPassword || '');
    if (password.length < 8) return res.status(400).json({ success: false, data: null, message: 'New password must contain at least 8 characters' });
    await ensureAuthTables();
    const { rows } = await db.query(`SELECT email,code_hash AS "codeHash" FROM admin_password_resets
      WHERE id=1 AND email=$1 AND expires_at>NOW()`, [email]);
    const supplied = crypto.createHash('sha256').update(code).digest('hex');
    if (!rows[0] || supplied !== rows[0].codeHash) {
      return res.status(400).json({ success: false, data: null, message: 'Invalid or expired reset code' });
    }
    await savePassword(password);
    await db.query('DELETE FROM admin_password_resets WHERE id=1');
    res.json({ success: true, data: {}, message: 'Password reset successfully. Please log in.' });
  } catch (e) { next(e); }
});

module.exports = router;
