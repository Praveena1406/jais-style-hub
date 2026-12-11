// Every API answers in the same shape: { success, data, message }
exports.ok = (res, data = null, message = 'OK', status = 200) =>
  res.status(status).json({ success: true, data, message });

exports.fail = (res, message = 'Something went wrong', status = 400) =>
  res.status(status).json({ success: false, data: null, message });
