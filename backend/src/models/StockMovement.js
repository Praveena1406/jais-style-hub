// SHARED CONTRACT. Logic owner: Member 1 (Member 2 triggers 'out' rows through productService.decreaseStock)
const mongoose = require('mongoose');

const stockMovementSchema = new mongoose.Schema(
  {
    product: { type: mongoose.Schema.Types.ObjectId, ref: 'Product', required: true },
    type: { type: String, enum: ['in', 'out'], required: true },
    reason: { type: String, enum: ['purchase', 'sale', 'manual', 'correction'], default: 'manual' },
    quantity: { type: Number, required: true, min: 1 },
    previousStock: Number,
    newStock: Number,
    invoice: { type: mongoose.Schema.Types.ObjectId, ref: 'Invoice' },
    note: String,
  },
  { timestamps: true }
);

module.exports = mongoose.model('StockMovement', stockMovementSchema);
