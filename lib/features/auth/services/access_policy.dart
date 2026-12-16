import '../../../core/router/routes.dart';
import '../models/app_user.dart';

/// Decides which screens each role may open. Used by the router's redirect.
abstract final class AccessPolicy {
  /// True for the page itself or anything below it.
  static bool _under(String path, String base) => path == base || path.startsWith('$base/');

  static bool _workerOnly(String path) =>
      _under(path, Routes.myTasks) || path == Routes.workerNotifications || path == Routes.profile;

  /// Owner: everything except the worker screens. Manager: orders, reports and
  /// reminders, never money. Worker: own tasks only.
  static bool canOpen(UserRole role, String path) {
    if (path == Routes.home) return true;
    if (role == UserRole.worker) return _workerOnly(path);
    if (_workerOnly(path)) return false;
    if (role == UserRole.owner) return true;
    return _under(path, Routes.orders) || path == Routes.reports || path == Routes.reminders || path == Routes.more;
  }

  /// Only the owner may cancel an order.
  static bool canCancelOrders(UserRole role) => role == UserRole.owner;
}
