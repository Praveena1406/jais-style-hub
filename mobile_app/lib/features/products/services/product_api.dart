import '../../../core/network/api_client.dart';
import '../models/product.dart';
class ProductApi {
 final _api=ApiClient.instance;
 Future<Product?> findByBarcode(String barcode) async {
  try {
   final data=await _api.get('/products/by-barcode',query:{'barcode':barcode});
   return Product.fromJson(Map<String,dynamic>.from(data as Map));
  } on ApiException catch(e) {
   if(e.statusCode==404 && e.message=='Barcode not registered') return null;
   rethrow;
  }
 }

 Future<List<Product>> fetchProducts({String search=''}) async {
  final d=await _api.get('/products',query:{if(search.trim().isNotEmpty)'search':search.trim(),'limit':100});
  final list=d is Map?(d['items'] as List? ?? []):d as List;
  return list.map((e)=>Product.fromJson(Map<String,dynamic>.from(e))).toList();
 }
 Future<Product> fetchProduct(String id) async => Product.fromJson(Map<String,dynamic>.from(await _api.get('/products/$id') as Map));
 Future<List<Map<String,dynamic>>> fetchMovements({String? productId,String? type}) async {final d=productId==null?await _api.get('/stock/movements',query:{if(type!=null)'type':type}):await _api.get('/products/$productId/movements');return (d as List).map((e)=>Map<String,dynamic>.from(e)).toList();}
 Future<Product> createProduct(Map<String,dynamic> body) async => Product.fromJson(Map<String,dynamic>.from(await _api.post('/products',body:body) as Map));
 Future<void> deleteProduct(String id) async { await _api.delete('/products/$id'); }
 Future<Product> updateProduct(String id,Map<String,dynamic> body) async => Product.fromJson(Map<String,dynamic>.from(await _api.put('/products/$id',body:body) as Map));
 Future<List<Product>> bulkCreate(List<Map<String,dynamic>> products) async {
  final data=Map<String,dynamic>.from(await _api.post('/products/bulk',body:{'products':products}) as Map);
  return (data['items'] as List).map((e)=>Product.fromJson(Map<String,dynamic>.from(e))).toList();
 }
 Future<void> adjustStock(String id,int quantity,{required bool stockIn,String note='',String? size}) async {await _api.post('/products/$id/${stockIn?'stock-in':'stock-out'}',body:{'quantity':quantity,'note':note,if(size!=null)'size':size});}
 Future<List<Product>> fetchLowStock() async {final d=await _api.get('/products/low-stock');return (d as List).map((e)=>Product.fromJson(Map<String,dynamic>.from(e))).toList();}
}
