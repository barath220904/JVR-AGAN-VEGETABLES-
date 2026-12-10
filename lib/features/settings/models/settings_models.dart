enum AppLanguage {
  english('English'),
  tamil('தமிழ்');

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
}

enum BackupOutcome { success, retried, failed }

class BackupRecord {
  const BackupRecord({required this.at, required this.note, required this.outcome});
  final DateTime at;
  final String note;
  final BackupOutcome outcome;
}
