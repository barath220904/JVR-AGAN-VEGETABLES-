import '../../../core/router/routes.dart';
import '../models/app_user.dart';
import '../models/role_permissions.dart';

/// Decides which screens each role may open. Used by the router's redirect and
/// by widgets that hide actions (e.g. the manager cannot record payments).
abstract final class AccessPolicy {
  static bool _under(String path, String base) => path == base || path.startsWith('$base/');

  /// Owner = everything. Worker = own tasks only. Manager = by permission.
  static bool canOpen(UserRole role, RolePermissions perms, String path) {
    if (path == Routes.home) return true;

    if (role == UserRole.worker) {
      return _under(path, Routes.myTasks) || path == Routes.workerNotifications || path == Routes.profile;
    }
    // Worker-only screens.
    if (_under(path, Routes.myTasks) || path == Routes.workerNotifications || path == Routes.profile) return false;
    if (role == UserRole.owner) return true;

    // Manager rules.
    bool has(Permission p) => perms.allows(UserRole.manager, p);
    if (path == Routes.more || path == Routes.notifications) return true;
    if (_under(path, Routes.orders)) return has(Permission.orders);
    if (path == Routes.assignTask || _under(path, Routes.workers)) return has(Permission.assign);
    if (_under(path, Routes.tasks)) return has(Permission.assign) || has(Permission.status);
    if (path == Routes.finance) return false;
    if (_under(path, Routes.receivables)) return has(Permission.receivables) && !path.endsWith('/pay');
    if (_under(path, Routes.payables)) return has(Permission.payables);
    if (_under(path, Routes.expenses)) return has(Permission.expenses);
    if (path == Routes.transactions) return has(Permission.transactions);
    if (_under(path, '/settings')) return has(Permission.settings);
    return false;
  }

  /// Only the owner records customer/supplier payments. Managers see balances (view only).
  static bool canRecordPayments(UserRole role) => role == UserRole.owner;

  /// Which "More" menu entries a role sees.
  static bool canSeeSettings(UserRole role, RolePermissions perms) =>
      role == UserRole.owner || perms.allows(role, Permission.settings);
}
