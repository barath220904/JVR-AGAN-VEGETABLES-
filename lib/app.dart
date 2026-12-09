import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/data/dev_tools.dart';
import 'core/data/mock/mock_database.dart';
import 'core/data/mock/mock_repositories.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/finance/providers/finance_provider.dart';
import 'features/notifications/providers/notifications_provider.dart';
import 'features/orders/providers/orders_provider.dart';
import 'features/settings/providers/settings_provider.dart';
import 'features/workers/providers/workforce_provider.dart';
import 'package:go_router/go_router.dart';

/// Root widget. Providers are created here from the mock repositories; to use the
/// FastAPI backend, swap the `Mock*Repository` classes for API implementations.
class JvrMandiApp extends StatefulWidget {
  const JvrMandiApp({super.key, this.database, this.useGoogleFonts = true, this.initialLocation});

  /// Inject a zero-latency database in tests.
  final MockDatabase? database;
  final bool useGoogleFonts;
  final String? initialLocation;

  @override
  State<JvrMandiApp> createState() => _JvrMandiAppState();
}

class _JvrMandiAppState extends State<JvrMandiApp> {
  late final MockDatabase _db = widget.database ?? MockDatabase();
  late final AuthProvider _auth = AuthProvider(MockAuthRepository(_db));
  late final SettingsProvider _settings = SettingsProvider(MockSettingsRepository(_db))..load();
  late final OrdersProvider _orders = OrdersProvider(MockOrderRepository(_db))..load();
  late final FinanceProvider _finance = FinanceProvider(MockFinanceRepository(_db))..load();
  late final WorkforceProvider _workforce = WorkforceProvider(MockWorkforceRepository(_db))..load();
  late final NotificationsProvider _notifications = NotificationsProvider(MockNotificationRepository(_db))..load();
  late final DevTools _dev = DevTools(getOffline: () => _db.offline, setOffline: (v) => _db.offline = v);
  late final GoRouter _router = buildRouter(auth: _auth, settings: _settings, initialLocation: widget.initialLocation);

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<MockDatabase>.value(value: _db),
        ChangeNotifierProvider<DevTools>.value(value: _dev),
        ChangeNotifierProvider<AuthProvider>.value(value: _auth),
        ChangeNotifierProvider<SettingsProvider>.value(value: _settings),
        ChangeNotifierProvider<OrdersProvider>.value(value: _orders),
        ChangeNotifierProvider<FinanceProvider>.value(value: _finance),
        ChangeNotifierProvider<WorkforceProvider>.value(value: _workforce),
        ChangeNotifierProvider<NotificationsProvider>.value(value: _notifications),
      ],
      child: MaterialApp.router(
        title: 'JVR Agan Vegetables',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(useGoogleFonts: widget.useGoogleFonts),
        routerConfig: _router,
      ),
    );
  }
}
