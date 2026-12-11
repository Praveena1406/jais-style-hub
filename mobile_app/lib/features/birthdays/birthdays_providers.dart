import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'providers/birthday_provider.dart';

/// MEMBER 3
final List<SingleChildWidget> birthdaysProviders = [
  ChangeNotifierProvider(create: (_) => BirthdayProvider()),
];
