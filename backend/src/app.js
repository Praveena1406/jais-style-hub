// CORE - do not edit without telling the team.
const express = require('express');
const path = require('path');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');

const routes = require('./routes');
const publicInvoiceRoutes = require('./modules/billing/publicInvoice.routes');
const { errorHandler, notFound } = require('./middleware/error.middleware');

const app = express();
app.use(helmet());
app.use(cors());
app.use(express.json({ limit: '8mb' }));
app.use(morgan('dev'));

app.get('/health', (req, res) => res.json({ ok: true }));
app.use('/uploads', (req, res, next) => {
  res.setHeader('Cross-Origin-Resource-Policy', 'cross-origin');
  next();
}, express.static(path.join(__dirname, '../uploads')));

// Public page opened when a customer scans the invoice QR (no login). Owner: Member 2
app.use('/public/invoice', publicInvoiceRoutes);

// All admin APIs (login required except /api/auth/login)
app.use('/api', routes);

app.use(notFound);
app.use(errorHandler);
module.exports = app;
