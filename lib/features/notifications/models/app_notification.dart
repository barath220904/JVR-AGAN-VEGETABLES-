import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/cards.dart';

enum NotificationCategory {
  orders('Orders'),
  payments('Payments'),
  updates('Updates');

  const NotificationCategory(this.label);
  final String label;
}

/// Icon + tone presets so notification rows look like the design.
enum NotificationKind {
  upcoming(AppIcons.calendar, IconTone.blue),
  assignment(AppIcons.tasks, IconTone.green),
  paymentDue(AppIcons.cash, IconTone.amber),
  statusChange(AppIcons.activity, IconTone.blue),
  supplierDue(AppIcons.truck, IconTone.purple),
  backup(AppIcons.cloud, IconTone.grey),
  alert(AppIcons.alert, IconTone.amber),
  done(AppIcons.check, IconTone.green);

  const NotificationKind(this.icon, this.tone);
  final String icon;
  final IconTone tone;
}

/// Staff (owner/manager) and worker notifications are separate inboxes.
enum NotificationAudience { staff, worker }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.audience,
    required this.category,
    required this.kind,
    required this.title,
    required this.body,
    required this.at,
    this.read = false,
    this.route,
    this.workerId,
  });

  final String id;
  final NotificationAudience audience;
  final NotificationCategory category;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime at;
  final bool read;

  /// Optional deep link opened when the row is tapped.
  final String? route;

  /// For worker notifications: the worker this message is addressed to.
  final String? workerId;

  AppNotification copyWith({bool? read}) => AppNotification(
        id: id,
        audience: audience,
        category: category,
        kind: kind,
        title: title,
        body: body,
        at: at,
        read: read ?? this.read,
        route: route,
        workerId: workerId,
      );
}
