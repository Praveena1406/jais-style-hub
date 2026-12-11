// Placeholder used by controllers that are not built yet.
module.exports = (owner, what) => (req, res) =>
  res.status(501).json({ success: false, data: null, message: `Not implemented yet (${owner}): ${what}` });
