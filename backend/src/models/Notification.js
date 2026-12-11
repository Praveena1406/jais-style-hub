// SHARED CONTRACT. Logic owner: Member 3
const mongoose = require('mongoose');

const notificationSchema = new mongoose.Schema(
  {
    type: { type: String, enum: ['low_stock', 'birthday', 'system'], required: true },
    title: { type: String, required: true },
    body: String,
    data: mongoose.Schema.Types.Mixed, // e.g. { productId } or { customerId }
    isRead: { type: Boolean, default: false },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Notification', notificationSchema);
