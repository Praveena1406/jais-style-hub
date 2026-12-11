// SHARED CONTRACT - single document. Logic owner: Member 3. Member 1 reads defaultStockLimit.
const mongoose = require('mongoose');

const settingsSchema = new mongoose.Schema(
  {
    key: { type: String, default: 'main', unique: true },
    defaultStockLimit: { type: Number, default: 5 },
    dobReminderDaysBefore: { type: Number, default: 2 },       // notify admin N days before DOB
    autoSendCustomerWishes: { type: Boolean, default: false }, // only when the client agrees
    wishMessageTemplate: {
      type: String,
      default: "Happy Birthday {name}! Wishing you a wonderful year ahead. - Jai's Style Hub",
    },
  },
  { timestamps: true }
);

settingsSchema.statics.getMain = async function () {
  return this.findOneAndUpdate({ key: 'main' }, { $setOnInsert: { key: 'main' } }, { new: true, upsert: true });
};

module.exports = mongoose.model('Settings', settingsSchema);
