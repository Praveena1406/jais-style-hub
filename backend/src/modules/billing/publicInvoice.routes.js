const router = require('express').Router();
const db = require('../../config/db');
const shop = require('../../config/shop');

const esc = value => String(value ?? '').replace(/[&<>"']/g, c => ({
  '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;'
}[c]));

router.get('/:token', async (req, res, next) => {
  try {
    const { rows } = await db.query(
      `SELECT id, invoice_number AS "invoiceNumber", customer_name AS "customerName",
              total_amount AS "totalAmount", payment_method AS "paymentMethod", created_at AS "createdAt"
       FROM invoices WHERE public_token=$1`, [req.params.token]);
    if (!rows[0]) return res.status(404).send('<h2>Invoice not found</h2>');
    const invoice = rows[0];
    const { rows: items } = await db.query(
      `SELECT name, size, quantity, unit_price AS "unitPrice", line_total AS "lineTotal"
       FROM invoice_items WHERE invoice_id=$1 ORDER BY id`, [invoice.id]);
    const rowsHtml = items.map(i => `<tr><td>${esc(i.name)}${i.size ? ` (${esc(i.size)})` : ''}</td><td>${i.quantity}</td><td>₹${Number(i.unitPrice).toFixed(2)}</td><td>₹${Number(i.lineTotal).toFixed(2)}</td></tr>`).join('');
    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    res.send(`<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1"><title>${esc(invoice.invoiceNumber)}</title>
      <style>body{font:15px Arial;background:#f5efe6;color:#332927;margin:0;padding:20px}.card{max-width:700px;margin:auto;background:white;padding:24px;border-radius:14px;border-top:7px solid #7a2838}h1{color:#7a2838;text-align:center}small{display:block;text-align:center}table{width:100%;border-collapse:collapse;margin-top:24px}th,td{padding:12px 6px;border-bottom:1px solid #eee;text-align:left}th{color:#7a2838}.total{text-align:right;font-size:22px;font-weight:bold;color:#7a2838;margin-top:24px}</style></head>
      <body><main class="card"><h1>${esc(shop.name)}</h1><small>${esc(shop.tagline)} · ${esc(shop.phone)}</small><small>${esc(shop.address)}</small>
      <hr><h2>Invoice ${esc(invoice.invoiceNumber)}</h2><p>Customer: ${esc(invoice.customerName)}</p><p>Date: ${esc(new Date(invoice.createdAt).toLocaleString('en-IN'))}</p>
      <table><thead><tr><th>Product</th><th>Qty</th><th>Price</th><th>Total</th></tr></thead><tbody>${rowsHtml}</tbody></table>
      <p class="total">Grand Total: ₹${Number(invoice.totalAmount).toFixed(2)}</p><p>Payment: ${esc(invoice.paymentMethod.toUpperCase())}</p></main></body></html>`);
  } catch (e) { next(e); }
});
module.exports = router;
