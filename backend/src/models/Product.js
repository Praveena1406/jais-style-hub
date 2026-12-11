// SHARED CONTRACT (schema frozen - change only after team agreement). Logic owner: Member 1
const mongoose = require('mongoose');

const productSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    code: { type: String, trim: true },            // optional SKU / barcode
    category: { type: String, trim: true },         // saree, kurti, top ...
    size: { type: String, trim: true },
    color: { type: String, trim: true },
    stockQuantity: { type: Number, required: true, min: 0, default: 0 },
    actualPrice: { type: Number, required: true, min: 0 },   // bought price
    sellingPrice: { type: Number, required: true, min: 0 },
    stockLimit: { type: Number, default: 5 },       // alert when stockQuantity <= stockLimit
    lowStockAlertSent: { type: Boolean, default: false },
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Product', productSchema);
