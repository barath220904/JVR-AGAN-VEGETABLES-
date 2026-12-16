import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/data/dev_tools.dart';
import 'core/l10n/language_provider.dart';
import 'core/data/api_client.dart';
import 'core/data/api_repositories.dart';
import 'core/data/mock/mock_database.dart';
import 'core/data/mock/mock_repositories.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_clock.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/finance/providers/finance_provider.dart';
import 'features/orders/providers/orders_provider.dart';
import 'features/reports/services/report_export.dart';
import 'features/settings/providers/settings_provider.dart';
import 'features/workers/providers/workforce_provider.dart';
import 'package:go_router/go_router.dart';

/// Root widget. Supplying [database] selects the in-memory repositories for tests;
/// normal app runs use the FastAPI repositories.
class JvrMandiApp extends StatefulWidget {
  const JvrMandiApp({super.key, this.database, this.useGoogleFonts = true, this.initialLocation, this.shareFile});

  /// Inject a zero-latency database in tests.
  final MockDatabase? database;
  final bool useGoogleFonts;
  final String? initialLocation;

  /// Replaces the system share sheet in tests.
  final ShareFile? shareFile;

  @override
  State<JvrMandiApp> createState() => _JvrMandiAppState();
}

/// Owns every long-lived object (API client, providers, router) for the life of the
/// app, hands them down with [MultiProvider], and keeps data fresh while the app is open.
class _JvrMandiAppState extends State<JvrMandiApp> with WidgetsBindingObserver {
  /// True when a sample database was supplied (demo builds and tests).
  late final bool _useMocks = widget.database != null;
  late final MockDatabase _db = widget.database ?? MockDatabase();
  late final ApiClient _api = ApiClient();
  late final AuthProvider _auth = AuthProvider(_useMocks ? MockAuthRepository(_db) : ApiAuthRepository(_api));
  late final SettingsProvider _settings = SettingsProvider(_useMocks ? MockSettingsRepository(_db) : ApiSettingsRepository(_api));
  late final OrdersProvider _orders = OrdersProvider(_useMocks ? MockOrderRepository(_db) : ApiOrderRepository(_api));
  late final FinanceProvider _finance = FinanceProvider(_useMocks ? MockFinanceRepository(_db) : ApiFinanceRepository(_api));
  late final WorkforceProvider _workforce = WorkforceProvider(_useMocks ? MockWorkforceRepository(_db) : ApiWorkforceRepository(_api));
  late final LanguageProvider _language = LanguageProvider();
  late final DevTools _dev = DevTools(
    getOffline: () => _useMocks ? _db.offline : _api.offline,
    setOffline: (v) => _useMocks ? _db.offline = v : _api.offline = v,
  );
  /// Built once; it re-checks its redirects whenever [_auth] changes.
  late final GoRouter _router = buildRouter(auth: _auth, initialLocation: widget.initialLocation);
  /// "phone:role" of the session whose data was loaded, so it is not loaded twice.
  String? _loadedSession;
  /// Repeating timer behind the background refresh.
  Timer? _poll;

  /// How often to pick up changes made on other phones (packing, new orders, role changes).
  static const _pollEvery = Duration(seconds: 20);

  @override
  /// Locks portrait mode and wires the listeners. With the real backend it starts
  /// polling; with sample data everything can be loaded straight away.
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    AppClock.useRealTime = !_useMocks;
    _auth.addListener(_onAuthChanged);
    unawaited(_language.load());
    _api.onSessionExpired = _auth.expireSession;
    if (!_useMocks) {
      WidgetsBinding.instance.addObserver(this);
      _startPolling();
    }
    if (_useMocks) {
      _settings.load();
      _orders.load();
      _finance.load();
      _workforce.load();
    }
  }

  /// (Re)starts the timer, cancelling any earlier one.
  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(_pollEvery, (_) => _syncNow());
  }

  /// One background refresh: the user first (a role may have changed or the login
  /// been turned off), then orders and workers.
  Future<void> _syncNow() async {
    if (!_auth.isLoggedIn) return;
    await _auth.syncUser();
    if (!_auth.isLoggedIn) return;
    await Future.wait([_orders.refresh(), _workforce.refresh()]);
  }

  @override
  /// Stops polling while the app is in the background to save battery and data,
  /// and refreshes immediately on return.
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startPolling();
      unawaited(_syncNow());
    } else {
      _poll?.cancel();
    }
  }

  /// Loads the data for a new session, or forgets the old one after logout.
  void _onAuthChanged() {
    final user = _auth.user;
    if (user == null) {
      _loadedSession = null;
      return;
    }
    final key = '${user.phone}:${user.role.name}';
    if (_loadedSession == key) return;
    _loadedSession = key;
    unawaited(_loadProviders());
  }

  /// Loads all features together.
  Future<void> _loadProviders() async {
    await Future.wait([
      _settings.load(),
      _orders.load(),
      _finance.load(),
      _workforce.load(),
    ]);
  }

  @override
  /// Releases the timer, listeners and everything created above.
  void dispose() {
    _poll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _auth.removeListener(_onAuthChanged);
    _router.dispose();
    _auth.dispose();
    _settings.dispose();
    _orders.dispose();
    _finance.dispose();
    _workforce.dispose();
    _language.dispose();
    _dev.dispose();
    _api.dispose();
    _db.dispose();
    super.dispose();
  }

  @override
  /// Makes the services and providers available to every screen.
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: _api),
        Provider<MockDatabase>.value(value: _db),
        Provider<ShareFile>.value(value: widget.shareFile ?? shareXlsx),
        ChangeNotifierProvider<DevTools>.value(value: _dev),
        ChangeNotifierProvider<LanguageProvider>.value(value: _language),
        ChangeNotifierProvider<AuthProvider>.value(value: _auth),
        ChangeNotifierProvider<SettingsProvider>.value(value: _settings),
        ChangeNotifierProvider<OrdersProvider>.value(value: _orders),
        ChangeNotifierProvider<FinanceProvider>.value(value: _finance),
        ChangeNotifierProvider<WorkforceProvider>.value(value: _workforce),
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
