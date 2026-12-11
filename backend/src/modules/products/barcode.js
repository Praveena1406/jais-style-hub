// Keep scanned text exact (including leading zeros and letter case).
function normalizeBarcode(value) {
  if (value == null || value === '') return null;
  if (typeof value !== 'string') {
    throw Object.assign(new Error('Barcode must be text'), { status: 400 });
  }
  const barcode = value.trim();
  if (!/^[ -~]{1,48}$/.test(barcode)) {
    throw Object.assign(new Error('Barcode must contain 1–48 printable ASCII characters'), { status: 400 });
  }
  return barcode;
}

module.exports = { normalizeBarcode };
