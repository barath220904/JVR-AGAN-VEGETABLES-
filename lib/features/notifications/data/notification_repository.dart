import '../../../core/data/change_source.dart';
import '../models/app_notification.dart';

abstract class NotificationRepository implements ChangeSource {
  Future<List<AppNotification>> fetchNotifications();
  Future<void> markAllRead(NotificationAudience audience, {String? workerId});
}
