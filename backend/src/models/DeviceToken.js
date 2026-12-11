// Owner: Member 3 (phone push-notification tokens)
const mongoose = require('mongoose');

const deviceTokenSchema = new mongoose.Schema(
  { token: { type: String, required: true, unique: true }, platform: String },
  { timestamps: true }
);

module.exports = mongoose.model('DeviceToken', deviceTokenSchema);
