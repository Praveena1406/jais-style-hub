import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'providers/product_provider.dart';

/// MEMBER 1 - register every provider of this feature here.
final List<SingleChildWidget> productsProviders = [
  ChangeNotifierProvider(create: (_) => ProductProvider()),
];
