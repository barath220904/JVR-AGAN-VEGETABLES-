/// Business-wide language setting saved with the profile.
/// The worker screens do not use it; see LanguageProvider.
enum AppLanguage {
  english('English'),
  tamil('தமிழ்');

  const AppLanguage(this.label);
  final String label;
}

/// Details of the business.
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
}

/// How a backup attempt ended.
enum BackupOutcome { success, retried, failed }

/// One row of the backup history.
class BackupRecord {
  const BackupRecord({required this.at, required this.note, required this.outcome});
  final DateTime at;
  final String note;
  final BackupOutcome outcome;
}
