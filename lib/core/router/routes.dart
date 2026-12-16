/// Route paths in one place. Screens navigate with these instead of string literals.
abstract final class Routes {
  static const login = '/login';
  static const home = '/home';

  // Orders
  static const orders = '/orders';
  static const newOrder = '/orders/new';
  static String order(String id) => '/orders/$id';

  static const reports = '/reports';

  // Finance
  static const finance = '/finance';
  static String store(String id) => '/finance/stores/$id';
  static const addExpense = '/finance/expense';
  /// Money entry form, optionally with the store and direction already chosen.
  static String moneyEntry({String? storeId, bool? gave}) => Uri(
        path: '/finance/entry',
        queryParameters: {'store': ?storeId, if (gave != null) 'gave': '$gave'},
      ).toString();

  // More
  static const more = '/more';
  static const workers = '/more/workers';
  static const newWorker = '/more/workers/new';
  static String worker(String id) => '/more/workers/$id';
  static const reminders = '/reminders';
  static const business = '/settings/business';
  static const backup = '/settings/backup';

  // Worker portal
  static const myTasks = '/my-tasks';
  static String myTask(String itemId) => '/my-tasks/$itemId';
  static const workerNotifications = '/worker-notifications';
  static const profile = '/profile';
}
