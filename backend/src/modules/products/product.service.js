const db = require('../../config/db');
const { notifyAdmin } = require('../notifications/notification.service');
const PRODUCT_SIZES = ['XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL', '4XL'];

exports.decreaseStock = async (client, items, { invoiceId } = {}) => {
  const products = [], lowStock = [];
  for (const item of items) {
    if (item.size && !PRODUCT_SIZES.includes(item.size)) {
      throw Object.assign(new Error(`Size ${item.size} is unavailable`), { status: 400 });
    }
    const variants = await db.query(
  `SELECT
     size,
     stock_quantity AS "stockQuantity",
     selling_price AS "sellingPrice",
     low_stock_alert_sent AS "lowStockAlertSent"
   FROM product_sizes
   WHERE product_id=$1 AND size = ANY($2::text[])
   ORDER BY size`,
  [item.productId, PRODUCT_SIZES],
  client
);
    let p;
    if (variants.rows.length) {
      if (!item.size) throw Object.assign(new Error(`Select a size for ${item.name || 'this product'}`), { status: 400 });
      const { rows } = await db.query(
        `UPDATE product_sizes SET stock_quantity=stock_quantity-$1
         WHERE product_id=$2 AND size=$3 AND stock_quantity >= $1
         RETURNING size,stock_quantity AS "stockQuantity",low_stock_alert_sent AS "lowStockAlertSent"`,
        [item.quantity,item.productId,item.size],client);
      p=rows[0];
      if(!p){
        const selected=variants.rows.find(v=>v.size===item.size);
        if(!selected)throw Object.assign(new Error(`Size ${item.size} is unavailable`),{status:400});
        throw Object.assign(new Error(`Insufficient size ${item.size} stock. Available: ${selected.stockQuantity}`),{status:400});
      }
      await db.query(
        `UPDATE products SET stock_quantity=(SELECT COALESCE(SUM(stock_quantity),0) FROM product_sizes WHERE product_id=$1 AND size = ANY($2::text[])),updated_at=NOW()
         WHERE id=$1`,
        [item.productId, PRODUCT_SIZES],client);
    } else {
      if(item.size)throw Object.assign(new Error(`Size ${item.size} is unavailable`),{status:400});
      const { rows } = await db.query(
  `UPDATE product_sizes
   SET stock_quantity=stock_quantity-$1
   WHERE product_id=$2 AND size=$3 AND stock_quantity >= $1
   RETURNING
     size,
     stock_quantity AS "stockQuantity",
     selling_price AS "sellingPrice",
     low_stock_alert_sent AS "lowStockAlertSent"`,
  [item.quantity, item.productId, item.size],
  client
);
      p=rows[0];
      if(!p){
        const check=await db.query('SELECT name,stock_quantity AS "stockQuantity" FROM products WHERE id=$1 AND is_active=TRUE',[item.productId],client);
        if(!check.rows[0])throw Object.assign(new Error(`Product ${item.productId} is unavailable`),{status:400});
        throw Object.assign(new Error(`Insufficient stock for ${check.rows[0].name}. Available: ${check.rows[0].stockQuantity}`),{status:400});
      }
    }
    const current=await db.query(
      `SELECT id,name,stock_quantity AS "stockQuantity",stock_limit AS "stockLimit",
              actual_price AS "actualPrice",selling_price AS "sellingPrice"
       FROM products WHERE id=$1 AND is_active=TRUE`,
      [item.productId],client);
    if(!current.rows[0])throw Object.assign(new Error(`Product ${item.productId} is unavailable`),{status:400});
    const product=current.rows[0];
    const sellingPrice = item.size
  ? (p.sellingPrice ?? product.sellingPrice)
  : product.sellingPrice;
    const previous=p.stockQuantity+item.quantity;
    await db.query(
      `INSERT INTO stock_movements(product_id,size,type,reason,quantity,previous_stock,new_stock,invoice_id)
       VALUES($1,$2,'out','sale',$3,$4,$5,$6)`,
      [product.id,item.size||null,item.quantity,previous,p.stockQuantity,invoiceId],client);
    products.push({
  productId: product.id,
  name: product.name,
  size: item.size || null,
  quantity: item.quantity,
  sellingPrice,
  actualPrice: product.actualPrice
});
    if(item.size){
      if(p.stockQuantity<=product.stockLimit&&!p.lowStockAlertSent)lowStock.push({productId:product.id,name:product.name,size:item.size,stockQuantity:p.stockQuantity});
    }else if(p.stockQuantity<=product.stockLimit&&!p.lowStockAlertSent){
      lowStock.push({productId:product.id,name:product.name,stockQuantity:p.stockQuantity});
    }
  }
  return {products,lowStock};
};

exports.sendLowStockAlerts = async (items=[]) => {
  for (const p of items) {
    try {
      const detail=p.size?`size ${p.size} has only ${p.stockQuantity} item(s) remaining`:`has only ${p.stockQuantity} item(s) remaining`;
      await notifyAdmin({type:'low_stock',title:'Low stock alert',body:`${p.name} ${detail}.`,data:{productId:p.productId,...(p.size?{size:p.size}:{})}});
      if(p.size)await db.query('UPDATE product_sizes SET low_stock_alert_sent=TRUE WHERE product_id=$1 AND size=$2',[p.productId,p.size]);
      else await db.query('UPDATE products SET low_stock_alert_sent=TRUE WHERE id=$1',[p.productId]);
    } catch(e) { console.error('Low stock alert error:',e.message); }
  }
};

exports.checkLowStock = async (productId) => {
  const {rows}=await db.query(
    `SELECT id AS "productId",name,stock_quantity AS "stockQuantity",stock_limit AS "stockLimit",
            low_stock_alert_sent AS "lowStockAlertSent" FROM products WHERE id=$1 AND is_active=TRUE`,
    [productId]);
  const product=rows[0];
  if(!product)return;
  const variants=await db.query(
    `SELECT size,stock_quantity AS "stockQuantity",low_stock_alert_sent AS "lowStockAlertSent"
     FROM product_sizes WHERE product_id=$1 AND size = ANY($2::text[])`,
    [productId, PRODUCT_SIZES]);
  if(variants.rows.length){
    const low=variants.rows.filter(v=>v.stockQuantity<=product.stockLimit&&!v.lowStockAlertSent)
      .map(v=>({productId:product.productId,name:product.name,size:v.size,stockQuantity:v.stockQuantity}));
    const recovered=variants.rows.filter(v=>v.stockQuantity>product.stockLimit&&v.lowStockAlertSent);
    for(const v of recovered)await db.query('UPDATE product_sizes SET low_stock_alert_sent=FALSE WHERE product_id=$1 AND size=$2',[productId,v.size]);
    if(low.length)await exports.sendLowStockAlerts(low);
    return;
  }
  if(product.stockQuantity>product.stockLimit){
    if(product.lowStockAlertSent)await db.query('UPDATE products SET low_stock_alert_sent=FALSE WHERE id=$1',[productId]);
  }else if(!product.lowStockAlertSent){
    await exports.sendLowStockAlerts([product]);
  }
};
