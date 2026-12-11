// SHARED CONTRACT. Written by Member 2 (on invoice create), read by Member 3 (birthdays).
const mongoose = require('mongoose');

const customerSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    phone: { type: String, required: true, unique: true, trim: true },
    dob: { type: Date },
    // Filled automatically so birthday queries ignore the birth year
    dobMonth: { type: Number, min: 1, max: 12 },
    dobDay: { type: Number, min: 1, max: 31 },
    lastPurchaseAt: Date,
    lastWishSentYear: Number, // Member 3: avoid sending the wish twice in a year
  },
  { timestamps: true }
);

customerSchema.pre('save', function (next) {
  if (this.dob) {
    this.dobMonth = this.dob.getUTCMonth() + 1;
    this.dobDay = this.dob.getUTCDate();
  }
  next();
});

module.exports = mongoose.model('Customer', customerSchema);
