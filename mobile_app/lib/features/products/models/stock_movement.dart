class StockMovement{
 final String id,productId,productName,type,reason,note;final String? size;final int quantity,previousStock,newStock;final DateTime createdAt;
 const StockMovement({required this.id,required this.productId,required this.productName,this.size,required this.type,required this.reason,required this.quantity,required this.previousStock,required this.newStock,required this.note,required this.createdAt});
 factory StockMovement.fromJson(Map<String,dynamic> j)=>StockMovement(id:'${j['id']}',productId:'${j['productId']}',productName:'${j['productName']??''}',size:j['size']?.toString(),type:'${j['type']}',reason:'${j['reason']??''}',quantity:(j['quantity'] as num? ?? 0).toInt(),previousStock:(j['previousStock'] as num? ?? 0).toInt(),newStock:(j['newStock'] as num? ?? 0).toInt(),note:'${j['note']??''}',createdAt:DateTime.tryParse('${j['createdAt']}')??DateTime.now());
}
