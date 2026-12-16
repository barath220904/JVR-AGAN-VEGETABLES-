import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/data/demo.dart';
import 'core/data/mock/mock_database.dart';

/// App entry point. A normal build talks to the backend; a demo build
/// (--dart-define=DEMO=true) runs entirely on the built-in sample data.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // A demo build uses the sample data instead of a server.
  runApp(JvrMandiApp(database: kDemo ? MockDatabase() : null));
}
