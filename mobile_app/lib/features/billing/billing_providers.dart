import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'providers/billing_provider.dart';

/// MEMBER 2 - register every provider of this feature here.
final List<SingleChildWidget> billingProviders = [
  ChangeNotifierProvider(create: (_) => BillingProvider()),
];
