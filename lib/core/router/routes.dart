/// Route paths in one place. Screens navigate with these instead of string literals.
abstract final class Routes {
  static const login = '/login';
  static const home = '/home';

  // Orders
  static const orders = '/orders';
  static const upcoming = '/orders/upcoming';
  static const newOrder = '/orders/new';
  static String order(String id) => '/orders/$id';

  // Finance
  static const finance = '/finance';
  static const receivables = '/finance/receivables';
  static String customerLedger(String id) => '/finance/receivables/$id';
  static String recordPayment(String id) => '/finance/receivables/$id/pay';
  static const payables = '/finance/payables';
  static const paySupplierAny = '/finance/payables/pay';
  static String supplierLedger(String id) => '/finance/payables/$id';
  static String paySupplier(String id) => '/finance/payables/$id/pay';
  static const expenses = '/finance/expenses';
  static const addExpense = '/finance/expenses/add';
  static const transactions = '/finance/transactions';

  // More / people / settings
  static const more = '/more';
  static const workers = '/more/workers';
  static const newWorker = '/more/workers/new';
  static String worker(String id) => '/more/workers/$id';
  static const tasks = '/tasks';
  static const assignTask = '/tasks/assign';
  static String task(String id) => '/tasks/$id';
  static const notifications = '/notifications';
  static const business = '/settings/business';
  static const users = '/settings/users';
  static const newUser = '/settings/users/new';
  static String user(String id) => '/settings/users/$id';
  static const permissions = '/settings/permissions';
  static const notificationPrefs = '/settings/notification-preferences';
  static const backup = '/settings/backup';

  // Worker portal
  static const myTasks = '/my-tasks';
  static String myTask(String id) => '/my-tasks/$id';
  static const workerNotifications = '/worker-notifications';
  static const profile = '/profile';
}
