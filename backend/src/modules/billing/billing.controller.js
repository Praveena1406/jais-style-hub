const crypto = require('crypto');
const PDFDocument = require('pdfkit');
const QRCode = require('qrcode');
const db = require('../../config/db');
const productService = require('../products/product.service');
const shop = require('../../config/shop');
const { ok, fail } = require('../../utils/apiResponse');
const whatsappService = require('./whatsapp.service');

const clean = v => String(v ?? '').trim();
const validPhone = v => /^[0-9+\-\s()]{7,20}$/.test(clean(v));
const money = n => Number(Number(n).toFixed(2));

const baseUrl = () =>
  (process.env.PUBLIC_BASE_URL || process.env.FRONTEND_URL || '')
    .replace(/\/+$/, '');

async function invoiceById(id, requestOrigin = '') {
  const { rows } = await db.query(
    `SELECT i.id, i.invoice_number AS "invoiceNumber",
            i.public_token AS "publicToken",
            i.customer_id AS "customerId",
            i.customer_name AS "customerName",
            i.customer_phone AS "customerPhone",
            i.customer_dob AS "customerDob",
            c.whatsapp AS "customerWhatsapp",
            i.subtotal_amount AS "subtotalAmount",
            i.discount_percentage AS "discountPercentage",
            i.discount_amount AS "discountAmount",
            i.total_amount AS "totalAmount",
            i.payment_method AS "paymentMethod",
            i.payment_status AS "paymentStatus",
            i.created_at AS "createdAt"
       FROM invoices i
       LEFT JOIN customers c ON c.id = i.customer_id
      WHERE i.id = $1`,
    [id]
  );

  if (!rows[0]) return null;

  const { rows: items } = await db.query(
    `SELECT id, product_id AS "productId", name, size, quantity,
            unit_price AS "unitPrice", cost_price AS "costPrice",
            line_total AS "lineTotal"
       FROM invoice_items
      WHERE invoice_id = $1
      ORDER BY id`,
    [id]
  );

  const origin = baseUrl() || requestOrigin;

  return {
    ...rows[0],
    items,
    qrUrl: `${origin}/public/invoice/${rows[0].publicToken}`,
  };
}

// CREATE INVOICE
exports.create = async (req, res, next) => {
  try {
    const customer = req.body?.customer || {};

    const name = clean(customer.name);
    const phone = clean(customer.phone) || null;
    const whatsapp = clean(customer.whatsapp) || null;
    const dob = clean(customer.dob) || null;
    const email = clean(customer.email) || null;

    const paymentMethod = clean(
      req.body?.paymentMethod || 'cash'
    ).toLowerCase();

    // DISCOUNT PERCENTAGE
    const discountPercentage = Number(
      req.body?.discountPercentage ?? 0
    );

    if (
      !Number.isFinite(discountPercentage) ||
      discountPercentage < 0 ||
      discountPercentage > 100
    ) {
      return fail(res, 'Discount must be between 0 and 100');
    }

    const rawItems = req.body?.items;

    if (!name) return fail(res, 'Customer name is required');

    if (phone && !validPhone(phone)) {
      return fail(res, 'Enter a valid customer phone number');
    }

    if (whatsapp && !validPhone(whatsapp)) {
      return fail(res, 'Enter a valid WhatsApp number');
    }

    if (
      email &&
      !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)
    ) {
      return fail(res, 'Enter a valid email address');
    }

    if (dob && !/^\d{4}-\d{2}-\d{2}$/.test(dob)) {
      return fail(res, 'DOB must use YYYY-MM-DD');
    }

    if (!Array.isArray(rawItems) || rawItems.length === 0) {
      return fail(res, 'Add at least one product');
    }

    if (!['cash', 'upi', 'card'].includes(paymentMethod)) {
      return fail(res, 'Invalid payment method');
    }

    const normalizedItems = rawItems.map(x => ({
      productId: Number(x.productId),
      size: clean(x.size) || null,
      quantity: Number(x.quantity),
    }));

    if (
      normalizedItems.some(
        x =>
          !Number.isInteger(x.productId) ||
          x.productId <= 0 ||
          !Number.isInteger(x.quantity) ||
          x.quantity <= 0
      )
    ) {
      return fail(
        res,
        'Each product must have a valid ID and quantity'
      );
    }

    const items = [
      ...normalizedItems.reduce((map, item) => {
        const key = `${item.productId}:${item.size ?? ''}`;
        const existing = map.get(key);

        map.set(key, {
          productId: item.productId,
          size: item.size,
          quantity: (existing?.quantity || 0) + item.quantity,
        });

        return map;
      }, new Map()).values(),
    ];

    if (typeof productService.decreaseStock !== 'function') {
      return fail(
        res,
        'Product stock integration is not ready. Ask the Products module owner to implement decreaseStock.',
        503
      );
    }

    const result = await db.withTransaction(async client => {
      const { rows: customerRows } = await db.query(
        `INSERT INTO customers
          (name, phone, whatsapp, dob, email, last_purchase_at)
         VALUES ($1,$2,$3,$4,$5,NOW())
         ON CONFLICT (phone) DO UPDATE SET
           name=EXCLUDED.name,
           whatsapp=COALESCE(EXCLUDED.whatsapp, customers.whatsapp),
           dob=EXCLUDED.dob,
           email=COALESCE(EXCLUDED.email, customers.email),
           last_purchase_at=NOW(),
           updated_at=NOW()
         RETURNING id, name, phone, whatsapp, dob, email`,
        [name, phone, whatsapp, dob, email],
        client
      );

      const savedCustomer = customerRows[0];

      const invoiceNumber =
        `JSH-${String(
          (
            await db.query(
              "SELECT nextval('invoice_number_seq') AS n",
              [],
              client
            )
          ).rows[0].n
        ).padStart(6, '0')}`;

      const publicToken = crypto.randomBytes(24).toString('hex');

      // INSERT INVOICE WITH DISCOUNT DETAILS
      const { rows: headerRows } = await db.query(
        `INSERT INTO invoices
          (invoice_number, public_token, customer_id,
           customer_name, customer_phone, customer_dob,
           subtotal_amount, discount_percentage,
           discount_amount, total_amount, payment_method)
         VALUES ($1,$2,$3,$4,$5,$6,0,$7,0,0,$8)
         RETURNING id`,
        [
          invoiceNumber,
          publicToken,
          savedCustomer.id,
          name,
          phone,
          dob,
          discountPercentage,
          paymentMethod,
        ],
        client
      );

      const invoiceId = headerRows[0].id;

      const stockResult = await productService.decreaseStock(
        client,
        items,
        { invoiceId }
      );

      const productRows = stockResult?.products;

      if (
        !Array.isArray(productRows) ||
        productRows.length !== items.length
      ) {
        throw Object.assign(
          new Error('Products module returned an invalid stock result'),
          { status: 503 }
        );
      }

      let total = 0;

      // PRODUCT TOTAL CALCULATION
      for (const p of productRows) {
        const quantity = Number(p.quantity);
        const unitPrice = Number(p.sellingPrice);
        const costPrice = Number(p.actualPrice);

        if (
          !Number.isFinite(unitPrice) ||
          !Number.isFinite(costPrice) ||
          quantity < 1
        ) {
          throw Object.assign(
            new Error('Products module returned invalid product prices'),
            { status: 500 }
          );
        }

        const lineTotal = money(unitPrice * quantity);
        total = money(total + lineTotal);

        await db.query(
          `INSERT INTO invoice_items
            (invoice_id, product_id, name, size, quantity,
             unit_price, cost_price, line_total)
           VALUES ($1,$2,$3,$4,$5,$6,$7,$8)`,
          [
            invoiceId,
            p.productId,
            p.name,
            p.size,
            quantity,
            unitPrice,
            costPrice,
            lineTotal,
          ],
          client
        );
      }

      // SUBTOTAL
      const subtotalAmount = money(total);

      // DISCOUNT AMOUNT
      const discountAmount = money(
        subtotalAmount * discountPercentage / 100
      );

      // FINAL PAYABLE AMOUNT
      const totalAmount = money(
        subtotalAmount - discountAmount
      );

      // UPDATE INVOICE TOTALS
      await db.query(
        `UPDATE invoices
            SET subtotal_amount = $1,
                discount_percentage = $2,
                discount_amount = $3,
                total_amount = $4
          WHERE id = $5`,
        [
          subtotalAmount,
          discountPercentage,
          discountAmount,
          totalAmount,
          invoiceId,
        ],
        client
      );

      return {
        invoiceId,
        lowStock: stockResult.lowStock || [],
      };
    });

    if (
      result.lowStock.length &&
      typeof productService.sendLowStockAlerts === 'function'
    ) {
      productService
        .sendLowStockAlerts(result.lowStock)
        .catch(err =>
          console.error('Low-stock alert failed:', err.message)
        );
    }

    const invoice = await invoiceById(
      result.invoiceId,
      `${req.protocol}://${req.get('host')}`
    );

    return ok(res, invoice, 'Invoice created successfully', 201);
  } catch (e) {
    if (!e.status) e.status = 400;
    next(e);
  }
};

// LIST INVOICES
exports.list = async (req, res, next) => {
  try {
    const search = clean(req.query.search);

    const page = Math.max(
      1,
      parseInt(req.query.page || '1', 10) || 1
    );

    const limit = Math.min(
      100,
      Math.max(1, parseInt(req.query.limit || '20', 10) || 20)
    );

    const offset = (page - 1) * limit;

    const from = clean(req.query.from) || null;
    const to = clean(req.query.to) || null;

    const { rows } = await db.query(
      `SELECT id,
              invoice_number AS "invoiceNumber",
              customer_name AS "customerName",
              customer_phone AS "customerPhone",
              customer_dob AS "customerDob",
              subtotal_amount AS "subtotalAmount",
              discount_percentage AS "discountPercentage",
              discount_amount AS "discountAmount",
              total_amount AS "totalAmount",
              payment_method AS "paymentMethod",
              created_at AS "createdAt",
              COALESCE(
                (
                  SELECT json_agg(
                    json_build_object(
                      'productId', ii.product_id,
                      'name', ii.name,
                      'size', ii.size,
                      'category', p.category,
                      'quantity', ii.quantity,
                      'unitPrice', ii.unit_price,
                      'costPrice', ii.cost_price,
                      'lineTotal', ii.line_total
                    )
                    ORDER BY ii.id
                  )
                  FROM invoice_items ii
                  LEFT JOIN products p ON p.id = ii.product_id
                  WHERE ii.invoice_id = invoices.id
                ),
                '[]'::json
              ) AS items
         FROM invoices
        WHERE (
          $1='' OR
          invoice_number ILIKE '%'||$1||'%' OR
          customer_name ILIKE '%'||$1||'%' OR
          customer_phone ILIKE '%'||$1||'%'
        )
        AND ($2::date IS NULL OR created_at::date >= $2::date)
        AND ($3::date IS NULL OR created_at::date <= $3::date)
        ORDER BY created_at DESC
        LIMIT $4 OFFSET $5`,
      [search, from, to, limit, offset]
    );

    const count = await db.query(
      `SELECT COUNT(*) AS total
         FROM invoices
        WHERE (
          $1='' OR
          invoice_number ILIKE '%'||$1||'%' OR
          customer_name ILIKE '%'||$1||'%' OR
          customer_phone ILIKE '%'||$1||'%'
        )
        AND ($2::date IS NULL OR created_at::date >= $2::date)
        AND ($3::date IS NULL OR created_at::date <= $3::date)`,
      [search, from, to]
    );

    return ok(res, {
      items: rows,
      total: Number(count.rows[0].total),
      page,
      limit,
    });
  } catch (e) {
    next(e);
  }
};

// GET SINGLE INVOICE
exports.getOne = async (req, res, next) => {
  try {
    if (!/^\d+$/.test(req.params.id)) {
      return fail(res, 'Invalid invoice ID', 400);
    }

    const invoice = await invoiceById(
      Number(req.params.id),
      `${req.protocol}://${req.get('host')}`
    );

    if (!invoice) {
      return fail(res, 'Invoice not found', 404);
    }

    return ok(res, invoice);
  } catch (e) {
    next(e);
  }
};

// GENERATE INVOICE PDF BUFFER
const generateInvoicePdf = (invoice, qr) => {
  return new Promise((resolve, reject) => {
    const doc = new PDFDocument({
      size: 'A4',
      margin: 0,
    });

    const chunks = [];

    doc.on('data', chunk => {
      chunks.push(chunk);
    });

    doc.on('end', () => {
      resolve(Buffer.concat(chunks));
    });

    doc.on('error', reject);

    const path = require('path');

    const templatePath = path.join(
      __dirname,
      '../../../assets/invoice-template.png'
    );

    const pageWidth = doc.page.width;
    const pageHeight = doc.page.height;

    const left = 54;
    const right = pageWidth - 54;

    const burgundy = '#7A2838';
    const charcoal = '#332927';
    const gold = '#C49A45';

    const firstPageStart = 142;
    const nextPageStart = 165;

    const footerHeight = 205;
    const footerBottom = 720;

    const productBottom = 720;

    const drawTemplate = () => {
      doc.image(templatePath, 0, 0, {
        width: pageWidth,
        height: pageHeight,
      });
    };

    let y = firstPageStart;

    drawTemplate();

    // PRODUCT TABLE HEADER
    const drawTableHeader = () => {
      doc.fillColor(burgundy)
        .font('Helvetica-Bold')
        .fontSize(9);

      doc.text('PRODUCT', left, y, {
        width: 260,
      });

      doc.text('QTY', 330, y, {
        width: 35,
        align: 'right',
      });

      doc.text('SELLING PRICE', 370, y, {
        width: 75,
        align: 'right',
      });

      doc.text('AMOUNT', 455, y, {
        width: 85,
        align: 'right',
      });

      y += 16;

      doc.strokeColor(gold)
        .moveTo(left, y)
        .lineTo(right, y)
        .stroke();

      y += 9;
    };

    // ADD NEW A4 PAGE
    const addPage = (showTableHeader = true) => {
      doc.addPage({
        size: 'A4',
        margin: 0,
      });

      drawTemplate();

      y = nextPageStart;

      if (showTableHeader) {
        drawTableHeader();
      }
    };

    // FIRST PAGE CUSTOMER DETAILS
    doc.fillColor(burgundy)
      .font('Helvetica-Bold')
      .fontSize(16)
      .text('INVOICE', left, y);

    y += 30;

    doc.fillColor(charcoal)
      .font('Helvetica')
      .fontSize(9);

    doc.text(
      `Invoice number: ${invoice.invoiceNumber}`,
      left,
      y
    );

    doc.text(
      `Date: ${new Date(invoice.createdAt).toLocaleString('en-IN')}`,
      left,
      y + 15
    );

    doc.text(
      `Customer: ${invoice.customerName}`,
      left,
      y + 30
    );

    let customerDetailsHeight = 72;

    if (invoice.customerPhone) {
      doc.text(
        `Phone: ${invoice.customerPhone}`,
        left,
        y + 45
      );

      customerDetailsHeight = 72;
    }

    if (invoice.customerDob) {
      const dobY = invoice.customerPhone
        ? y + 60
        : y + 45;

      doc.text(
        `Date of birth: ${invoice.customerDob}`,
        left,
        dobY
      );

      customerDetailsHeight = invoice.customerPhone
        ? 86
        : 72;
    }

    y += customerDetailsHeight;

    drawTableHeader();

    // PRODUCT ROWS WITH FOOTER-AWARE PAGINATION
    for (let i = 0; i < invoice.items.length; i++) {
      const item = invoice.items[i];
      const isLastItem = i === invoice.items.length - 1;

      const itemName = item.size
        ? `${item.name} (${item.size})`
        : item.name;

      doc.font('Helvetica')
        .fontSize(9);

      const nameHeight = doc.heightOfString(itemName, {
        width: 250,
        font: 'Helvetica',
        fontSize: 9,
      });

      const rowHeight = Math.max(18, nameHeight + 5);
      const rowSpace = rowHeight + 12;

      const requiredBottom = isLastItem
        ? footerBottom - footerHeight - 10
        : productBottom;

      if (y + rowSpace > requiredBottom) {
        addPage(true);
      }

      doc.fillColor(charcoal)
        .font('Helvetica')
        .fontSize(9);

      doc.text(itemName, left, y, {
        width: 250,
      });

      doc.text(
        String(item.quantity),
        330,
        y,
        {
          width: 35,
          align: 'right',
        }
      );

      doc.text(
        Number(item.unitPrice).toFixed(2),
        370,
        y,
        {
          width: 75,
          align: 'right',
        }
      );

      doc.text(
        Number(item.lineTotal).toFixed(2),
        455,
        y,
        {
          width: 85,
          align: 'right',
        }
      );

      y += rowHeight + 7;

      doc.strokeColor('#E6DCCB')
        .moveTo(left, y)
        .lineTo(right, y)
        .stroke();

      y += 5;
    }

    // FINAL PAGE FOOTER
    let footerTop = y + 10;

    if (footerTop + footerHeight > footerBottom) {
      addPage(false);
      footerTop = y;
    }

    y = footerTop;

    // PAYMENT
    doc.fillColor(charcoal)
      .font('Helvetica')
      .fontSize(10)
      .text(
        `Payment: ${invoice.paymentMethod.toUpperCase()}`,
        left,
        y
      );

    // SUBTOTAL
    doc.fillColor(charcoal)
      .font('Helvetica')
      .fontSize(10)
      .text('Subtotal', left, y + 20);

    doc.text(
      `Rs. ${Number(invoice.subtotalAmount ?? invoice.totalAmount).toFixed(2)}`,
      left,
      y + 20,
      {
        width: right - left,
        align: 'right',
      }
    );

    // DISCOUNT
    doc.fillColor(charcoal)
      .font('Helvetica')
      .fontSize(10)
      .text(
        `Discount (${Number(invoice.discountPercentage || 0).toFixed(2)}%)`,
        left,
        y + 37
      );

    doc.text(
      `- Rs. ${Number(invoice.discountAmount || 0).toFixed(2)}`,
      left,
      y + 37,
      {
        width: right - left,
        align: 'right',
      }
    );

    // GRAND TOTAL LABEL
    doc.fillColor(burgundy)
      .font('Helvetica-Bold')
      .fontSize(15)
      .text(
        'GRAND TOTAL',
        left,
        y + 55
      );

    // GRAND TOTAL AMOUNT
    doc.fillColor(burgundy)
      .font('Helvetica-Bold')
      .fontSize(15)
      .text(
        `Rs. ${Number(invoice.totalAmount).toFixed(2)}`,
        left,
        y + 55,
        {
          width: right - left,
          align: 'right',
        }
      );

    // QR CODE
    const qrSize = 90;

    const qrX = (pageWidth - qrSize) / 2;
    const qrY = y + 90;

    doc.image(qr, qrX, qrY, {
      width: qrSize,
      height: qrSize,
    });

    // QR CAPTION
    doc.fillColor(charcoal)
      .font('Helvetica')
      .fontSize(8)
      .text(
        'Scan to view invoice',
        0,
        qrY + qrSize + 5,
        {
          width: pageWidth,
          align: 'center',
        }
      );

    doc.end();
  });
};

// GENERATE INVOICE PDF
exports.pdf = async (req, res, next) => {
  try {
    const invoice = await invoiceById(
      Number(req.params.id),
      `${req.protocol}://${req.get('host')}`
    );

    if (!invoice) {
      return fail(res, 'Invoice not found', 404);
    }

    const qr = await QRCode.toBuffer(invoice.qrUrl, {
      margin: 1,
      width: 240,
    });

    const pdfBuffer = await generateInvoicePdf(invoice, qr);

    res.setHeader('Content-Type', 'application/pdf');

    res.setHeader(
      'Content-Disposition',
      `inline; filename="${invoice.invoiceNumber}.pdf"`
    );

    return res.send(pdfBuffer);
  } catch (e) {
    next(e);
  }
};

// SEND INVOICE PDF TO CUSTOMER WHATSAPP
exports.sendWhatsApp = async (req, res) => {
  try {
    const invoice = await invoiceById(
      req.params.id,
      `${req.protocol}://${req.get('host')}`
    );

    if (!invoice) {
      return res.status(404).json({
        success: false,
        message: 'Invoice not found',
      });
    }

    // Customer WhatsApp number
    const customerNumber =
      invoice.customerWhatsapp ||
      invoice.customerPhone ||
      invoice.phone;

    if (!customerNumber) {
      return res.status(400).json({
        success: false,
        message: 'Customer WhatsApp number not found',
      });
    }

    // Remove spaces, +, and other special characters
    let to = String(customerNumber).replace(/\D/g, '');

      if (to.length === 10) {
        to = '91' + to;
      }

    if (to.length < 10) {
      return res.status(400).json({
        success: false,
        message: 'Invalid WhatsApp number',
      });
    }

    // Generate QR code
    const qr = await QRCode.toBuffer(invoice.qrUrl);

    // Generate invoice PDF
    const pdfBuffer = await generateInvoicePdf(invoice, qr);

    // Send PDF through WhatsApp Cloud API
    const result = await whatsappService.sendWhatsAppDocument(
      to,
      pdfBuffer,
      `${invoice.invoiceNumber}.pdf`
    );

    return res.status(200).json({
      success: true,
      message: 'Invoice PDF sent to WhatsApp',
      data: result,
    });

  } catch (error) {
    console.error(
      'Send WhatsApp Invoice Error:',
      error.response?.data || error.message
    );

    return res.status(500).json({
      success: false,
      message: 'Failed to send invoice through WhatsApp',
      error: error.response?.data || error.message,
    });
  }
};