import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/data/demo.dart';
import 'core/data/mock/mock_database.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // A demo build uses the sample data instead of a server.
  runApp(JvrMandiApp(database: kDemo ? MockDatabase() : null));
}
