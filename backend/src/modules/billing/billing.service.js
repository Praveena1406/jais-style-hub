// Shared billing calculations. Prices are snapshotted when an invoice is created.
exports.calculateTotal = items =>
  Number(items.reduce((sum, item) => sum + Number(item.unitPrice) * Number(item.quantity), 0).toFixed(2));

exports.invoiceNumber = sequence =>
  `JSH-${String(sequence).padStart(6, '0')}`;
