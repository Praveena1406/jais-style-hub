exports.notFound = (req, res) =>
  res.status(404).json({ success: false, data: null, message: 'Route not found' });

exports.errorHandler = (err, req, res, next) => { // eslint-disable-line no-unused-vars
  console.error(err);
  res.status(err.status || 500).json({ success: false, data: null, message: err.message || 'Server error' });
};
