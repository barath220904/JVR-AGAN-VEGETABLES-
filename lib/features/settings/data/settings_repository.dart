import '../../../core/data/change_source.dart';
import '../models/settings_models.dart';

/// Business profile and backups.
abstract class SettingsRepository implements ChangeSource {
  Future<BusinessProfile> fetchProfile();
  Future<void> saveProfile(BusinessProfile profile);
  Future<List<BackupRecord>> fetchBackups();
  Future<BackupRecord> runBackup();
}
