import '../../../core/state/repo_notifier.dart';
import '../../auth/models/app_user.dart';
import '../../auth/models/role_permissions.dart';
import '../data/settings_repository.dart';
import '../models/settings_models.dart';

/// Business profile, users, role permissions, notification preferences and backups.
class SettingsProvider extends RepoNotifier {
  SettingsProvider(this._repo) : super(_repo.changes);
  final SettingsRepository _repo;

  BusinessProfile profile = const BusinessProfile(name: 'JVR Agan Vegetables', ownerName: 'Rajendran S');
  List<AppUser> users = const [];
  RolePermissions permissions = RolePermissions.defaults();
  NotificationPrefs prefs = NotificationPrefs.defaults();
  List<BackupRecord> backups = const [];

  bool _backingUp = false;
  bool get isBackingUp => _backingUp;
  bool _justBackedUp = false;
  bool get justBackedUp => _justBackedUp;

  @override
  Future<void> fetch() async {
    final r = await Future.wait<Object>([
      _repo.fetchProfile(),
      _repo.fetchUsers(),
      _repo.fetchPermissions(),
      _repo.fetchPrefs(),
      _repo.fetchBackups(),
    ]);
    profile = r[0] as BusinessProfile;
    users = r[1] as List<AppUser>;
    permissions = r[2] as RolePermissions;
    prefs = r[3] as NotificationPrefs;
    backups = r[4] as List<BackupRecord>;
  }

  Future<void> saveProfile(BusinessProfile p) async {
    await _repo.saveProfile(p);
    profile = p;
    notifyChanged();
  }

  Future<void> saveUser(AppUser u) async {
    await _repo.saveUser(u);
    await refresh();
  }

  /// Manager permission switches; the owner always has everything and workers are fixed.
  Future<void> saveManagerPermissions(Set<Permission> next) async {
    final updated = permissions.withManager(next);
    await _repo.savePermissions(updated);
    permissions = updated;
    notifyChanged();
  }

  Future<void> setTopic(NotificationTopic topic, bool on) async {
    final topics = {...prefs.topics};
    on ? topics.add(topic) : topics.remove(topic);
    await _savePrefs(prefs.copyWith(topics: topics));
  }

  Future<void> setPhoneAlerts(bool v) => _savePrefs(prefs.copyWith(phoneAlerts: v));
  Future<void> setSmsUrgent(bool v) => _savePrefs(prefs.copyWith(smsUrgent: v));
  Future<void> setQuietHours(bool v) => _savePrefs(prefs.copyWith(quietHours: v));

  Future<void> _savePrefs(NotificationPrefs next) async {
    prefs = next; // optimistic: toggles feel instant
    notifyChanged();
    await _repo.savePrefs(next);
  }

  Future<void> backUpNow() async {
    _backingUp = true;
    _justBackedUp = false;
    notifyChanged();
    try {
      await _repo.runBackup();
      _justBackedUp = true;
      await refresh();
    } finally {
      _backingUp = false;
      notifyChanged();
    }
  }
}
