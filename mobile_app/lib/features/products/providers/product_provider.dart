import 'package:flutter/foundation.dart';
import '../models/product.dart';import '../services/product_api.dart';
class ProductProvider extends ChangeNotifier {
 final _api=ProductApi();List<Product> products=[];bool loading=false;String? error;
 Future<void> load({String search=''}) async {loading=true;error=null;notifyListeners();try{products=await _api.fetchProducts(search:search);}catch(e){error=e.toString();}finally{loading=false;notifyListeners();}}
 Future<Product> save(Map<String,dynamic> data,{String? id}) async {final product=id==null?await _api.createProduct(data):await _api.updateProduct(id,data);await load();return product;}
 Future<void> delete(String id) async { await _api.deleteProduct(id); await load(); }
 Future<List<Product>> bulkCreate(List<Map<String,dynamic>> products) => _api.bulkCreate(products);
 Future<void> adjust(String id,int qty,{required bool stockIn,String note='',String? size}) async {await _api.adjustStock(id,qty,stockIn:stockIn,note:note,size:size);await load();}
}
