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
  bool get isBackingUp => _backingUp;
  bool _justBackedUp = false;
  bool get justBackedUp => _justBackedUp;

  @override
  Future<void> fetch() async {
    final r = await Future.wait<Object>([_repo.fetchProfile(), _repo.fetchBackups()]);
    profile = r[0] as BusinessProfile;
    backups = r[1] as List<BackupRecord>;
  }

  Future<void> saveProfile(BusinessProfile p) async {
    await _repo.saveProfile(p);
    profile = p;
    notifyChanged();
  }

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
