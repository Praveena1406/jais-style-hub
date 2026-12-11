// SHARED CONTRACT. Logic owner: Member 2
const mongoose = require('mongoose');

const itemSchema = new mongoose.Schema(
  {
    product: { type: mongoose.Schema.Types.ObjectId, ref: 'Product', required: true },
    name: String,          // snapshot, so old invoices never change
    quantity: { type: Number, required: true, min: 1 },
    unitPrice: Number,     // selling price at the time of billing
    costPrice: Number,     // actual price at the time of billing (for profit)
    lineTotal: Number,
  },
  { _id: false }
);

const invoiceSchema = new mongoose.Schema(
  {
    invoiceNumber: { type: String, required: true, unique: true }, // e.g. JSH-000001
    publicToken: { type: String, required: true, unique: true },   // used in the QR url
    customer: { type: mongoose.Schema.Types.ObjectId, ref: 'Customer' },
    customerName: String,
    customerPhone: String,
    customerDob: Date,
    items: [itemSchema],
    totalAmount: { type: Number, required: true },
    paymentMethod: { type: String, enum: ['cash', 'upi', 'card'], default: 'cash' },
    paymentStatus: { type: String, enum: ['paid'], default: 'paid' },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Invoice', invoiceSchema);
