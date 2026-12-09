import '../../../core/state/repo_notifier.dart';
import '../../auth/models/app_user.dart';
import '../../auth/models/role_permissions.dart';
import '../data/notification_repository.dart';
import '../models/app_notification.dart';

class NotificationsProvider extends RepoNotifier {
  NotificationsProvider(this._repo) : super(_repo.changes);
  final NotificationRepository _repo;

  List<AppNotification> _all = const [];

  @override
  Future<void> fetch() async {
    _all = [...await _repo.fetchNotifications()]..sort((a, b) => b.at.compareTo(a.at));
  }

  /// Owner and manager inbox. Managers only see payment alerts when they may view money screens.
  List<AppNotification> staffInbox(UserRole role, RolePermissions perms) {
    return _all.where((n) {
      if (n.audience != NotificationAudience.staff) return false;
      if (n.category == NotificationCategory.payments && role == UserRole.manager) {
        return perms.allows(role, Permission.receivables) || perms.allows(role, Permission.payables);
      }
      return true;
    }).toList();
  }

  List<AppNotification> workerInbox(String? workerId) =>
      _all.where((n) => n.audience == NotificationAudience.worker && n.workerId == workerId).toList();

  int unreadStaff(UserRole role, RolePermissions perms) => staffInbox(role, perms).where((n) => !n.read).length;
  int unreadWorker(String? workerId) => workerInbox(workerId).where((n) => !n.read).length;

  Future<void> markAllRead(NotificationAudience audience, {String? workerId}) async {
    await _repo.markAllRead(audience, workerId: workerId);
    await refresh();
  }
}
