
const db = require('../../config/db');
const { ok } = require('../../utils/apiResponse');

exports.summary = async (req, res, next) => {
  try {
    const [totals, daily, recent] = await Promise.all([
      db.query(`
        SELECT
          (SELECT COUNT(*)::int FROM customers)
            AS "totalCustomers",

          (SELECT COUNT(*)::int FROM invoices)
            AS "totalInvoices",

          (SELECT COALESCE(SUM(total_amount),0)
             FROM invoices
             WHERE created_at >= date_trunc('month', NOW()))
            AS "monthSales",

          (SELECT COALESCE(SUM(total_amount),0)
             FROM invoices
             WHERE created_at >= date_trunc('day', NOW()))
            AS "todaySales",

          (SELECT COALESCE(
              SUM((ii.unit_price - ii.cost_price) * ii.quantity), 0
           )
           FROM invoice_items ii
           JOIN invoices i ON i.id = ii.invoice_id
           WHERE i.created_at >= date_trunc('day', NOW()))
            AS "todayProfit",

          (SELECT COALESCE(
              SUM((ii.unit_price - ii.cost_price) * ii.quantity), 0
           )
           FROM invoice_items ii
           JOIN invoices i ON i.id = ii.invoice_id
           WHERE i.created_at >= date_trunc('month', NOW()))
            AS "monthProfit",

          (SELECT COALESCE(
              SUM((ii.unit_price - ii.cost_price) * ii.quantity), 0
           )
           FROM invoice_items ii
           JOIN invoices i ON i.id = ii.invoice_id)
            AS "totalProfit",

          (SELECT COUNT(*)::int
             FROM products
             WHERE is_active = TRUE)
            AS "activeProducts"
      `),

      db.query(`
        SELECT TO_CHAR(days.day, 'Dy') AS label,
               COALESCE(SUM(i.total_amount),0) AS sales
        FROM generate_series(
          date_trunc('day', NOW()) - INTERVAL '6 days',
          date_trunc('day', NOW()), INTERVAL '1 day'
        ) AS days(day)
        LEFT JOIN invoices i
          ON date_trunc('day', i.created_at) = days.day
        GROUP BY days.day
        ORDER BY days.day
      `),

      db.query(`
        SELECT id,
               invoice_number AS "invoiceNumber",
               customer_name AS "customerName",
               total_amount AS "totalAmount",
               created_at AS "createdAt"
        FROM invoices
        ORDER BY created_at DESC
        LIMIT 5
      `)
    ]);

    return ok(res, {
      ...totals.rows[0],
      weeklySales: daily.rows,
      recentInvoices: recent.rows
    });

  } catch (e) {
    next(e);
  }
};
