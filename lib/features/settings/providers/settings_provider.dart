import '../../../core/state/repo_notifier.dart';
import '../data/settings_repository.dart';
import '../models/settings_models.dart';

/// Business profile and backups.
class SettingsProvider extends RepoNotifier {
  SettingsProvider(this._repo) : super(_repo.changes);
  final SettingsRepository _repo;

  BusinessProfile profile = const BusinessProfile(name: 'JVR Agan Vegetables', ownerName: 'Rajendran S');
  List<BackupRecord> backups = const [];

  bool _backingUp = false;
  /// True while a backup is running.
  bool get isBackingUp => _backingUp;
  bool _justBackedUp = false;
  /// True after a successful backup, to show a confirmation.
  bool get justBackedUp => _justBackedUp;

  @override
  Future<void> fetch() async {
    final r = await Future.wait<Object>([_repo.fetchProfile(), _repo.fetchBackups()]);
    profile = r[0] as BusinessProfile;
    backups = r[1] as List<BackupRecord>;
  }

  /// Saves and updates the screen.
  Future<void> saveProfile(BusinessProfile p) async {
    await _repo.saveProfile(p);
    profile = p;
    notifyChanged();
  }

  /// Runs a backup. The history is reloaded even when it fails, then the error is passed on.
  Future<void> backUpNow() async {
    _backingUp = true;
    _justBackedUp = false;
    notifyChanged();
    try {
      await _repo.runBackup();
      _justBackedUp = true;
      await refresh();
    } catch (_) {
      await refresh();
      rethrow;
    } finally {
      _backingUp = false;
      notifyChanged();
    }
  }
}
