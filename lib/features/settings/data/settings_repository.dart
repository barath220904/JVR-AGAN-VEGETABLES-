import '../../../core/data/change_source.dart';
import '../../auth/models/app_user.dart';
import '../../auth/models/role_permissions.dart';
import '../models/settings_models.dart';

abstract class SettingsRepository implements ChangeSource {
  Future<BusinessProfile> fetchProfile();
  Future<void> saveProfile(BusinessProfile profile);

  Future<List<AppUser>> fetchUsers();

  /// Creates the user when [AppUser.id] is empty, otherwise updates it.
  Future<void> saveUser(AppUser user);

  Future<RolePermissions> fetchPermissions();
  Future<void> savePermissions(RolePermissions permissions);

  Future<NotificationPrefs> fetchPrefs();
  Future<void> savePrefs(NotificationPrefs prefs);

  Future<List<BackupRecord>> fetchBackups();
  Future<BackupRecord> runBackup();
}
