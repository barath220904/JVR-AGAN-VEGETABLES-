import '../../../core/state/repo_notifier.dart';
import '../data/workforce_repository.dart';
import '../models/worker.dart';

/// The team, and the groupings used when assigning work.
class WorkforceProvider extends RepoNotifier {
  WorkforceProvider(this._repo) : super(_repo.changes);
  final WorkforceRepository _repo;

  /// Everyone on the team, including managers.
  List<Worker> everyone = const [];

  @override
  Future<void> fetch() async => everyone = await _repo.fetchWorkers();

  /// Team members who manage.
  List<Worker> get managers => everyone.where((w) => w.isManager).toList();
  /// Team members who pack.
  List<Worker> get workers => everyone.where((w) => !w.isManager).toList();

  /// Workers who can be given work today.
  List<Worker> get onDuty => workers.where((w) => w.onDuty).toList();

  /// One person by id.
  Worker? byId(String? id) => everyone.where((w) => w.id == id).firstOrNull;
  /// Their name, or null if unknown.
  String? nameOf(String? id) => byId(id)?.name;

  /// Adds or updates a person.
  Future<void> save(Worker w) async {
    await _repo.saveWorker(w);
    await refresh();
  }

  /// Clears their PIN.
  Future<void> resetPin(String id) => _repo.resetPin(id);

  /// Removes a person.
  Future<void> remove(String id) async {
    await _repo.removeWorker(id);
    await refresh();
  }
}
