enum AppLanguage {
  english('English'),
  tamil('தமிழ்'),
  hindi('हिन्दी');

  const AppLanguage(this.label);
  final String label;
}

class BusinessProfile {
  const BusinessProfile({
    required this.name,
    required this.ownerName,
    this.phone = '',
    this.address = '',
    this.gstin = '',
    this.language = AppLanguage.english,
  });

  final String name;
  final String ownerName;
  final String phone;
  final String address;
  final String gstin;
  final AppLanguage language;

  BusinessProfile copyWith({
    String? name,
    String? ownerName,
    String? phone,
    String? address,
    String? gstin,
    AppLanguage? language,
  }) =>
      BusinessProfile(
        name: name ?? this.name,
        ownerName: ownerName ?? this.ownerName,
        phone: phone ?? this.phone,
        address: address ?? this.address,
        gstin: gstin ?? this.gstin,
        language: language ?? this.language,
      );
}

/// What the user wants to be told about (first block of Notification preferences).
enum NotificationTopic {
  assignments('New order assignments', 'When workers get a task'),
  upcoming('Upcoming orders', 'Reminder the evening before'),
  status('Order status changes', 'Started, completed, cancelled'),
  payments('Payment reminders', 'Overdue customers and supplier dues'),
  business('Business updates', 'Backups and app news');

  const NotificationTopic(this.title, this.subtitle);
  final String title;
  final String subtitle;
}

class NotificationPrefs {
  const NotificationPrefs({
    required this.topics,
    this.phoneAlerts = true,
    this.smsUrgent = false,
    this.quietHours = true,
  });

  factory NotificationPrefs.defaults() => const NotificationPrefs(topics: {
        NotificationTopic.assignments,
        NotificationTopic.upcoming,
        NotificationTopic.status,
        NotificationTopic.payments,
      });

  final Set<NotificationTopic> topics;
  final bool phoneAlerts;
  final bool smsUrgent;
  final bool quietHours;

  NotificationPrefs copyWith({Set<NotificationTopic>? topics, bool? phoneAlerts, bool? smsUrgent, bool? quietHours}) =>
      NotificationPrefs(
        topics: topics ?? this.topics,
        phoneAlerts: phoneAlerts ?? this.phoneAlerts,
        smsUrgent: smsUrgent ?? this.smsUrgent,
        quietHours: quietHours ?? this.quietHours,
      );
}

enum BackupOutcome { success, retried, failed }

class BackupRecord {
  const BackupRecord({required this.at, required this.note, required this.outcome});
  final DateTime at;
  final String note;
  final BackupOutcome outcome;
}
