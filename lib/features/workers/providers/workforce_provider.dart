import '../../../core/state/repo_notifier.dart';
import '../../../core/utils/app_clock.dart';
import '../../tasks/models/task.dart';
import '../../tasks/services/task_service.dart';
import '../data/workforce_repository.dart';
import '../models/worker.dart';

/// Workers and their tasks.
class WorkforceProvider extends RepoNotifier {
  WorkforceProvider(this._repo, {this.service = const TaskService()}) : super(_repo.changes);

  final WorkforceRepository _repo;
  final TaskService service;

  List<Worker> _workers = const [];
  List<WorkTask> _tasks = const [];

  List<Worker> get workers => _workers;

  /// Newest/most urgent first is decided by screens; this is data order.
  List<WorkTask> get tasks => _tasks;

  @override
  Future<void> fetch() async {
    final r = await Future.wait<Object>([_repo.fetchWorkers(), _repo.fetchTasks()]);
    _workers = r[0] as List<Worker>;
    _tasks = r[1] as List<WorkTask>;
  }

  Worker? workerById(String? id) {
    for (final w in _workers) {
      if (w.id == id) return w;
    }
    return null;
  }

  WorkTask? taskById(String id) {
    for (final t in _tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  WorkerAvailability availability(Worker w) => service.availability(w, _tasks, AppClock.today());
  int tasksTodayFor(Worker w) => service.todayFor(w.id, _tasks, AppClock.today()).length;

  int get onDutyCount => _workers.where((w) => w.onDuty).length;
  int get onLeaveCount => _workers.where((w) => !w.onDuty).length;

  TaskStatus statusOf(WorkTask t) => t.statusOn(AppClock.today());

  Future<Worker> saveWorker(Worker w) async {
    final saved = await _repo.saveWorker(w);
    await refresh();
    return saved;
  }

  Future<void> removeWorker(String id) async {
    await _repo.removeWorker(id);
    await refresh();
  }

  Future<WorkTask> createTask(NewTaskInput input) async {
    final t = await _repo.createTask(input);
    await refresh();
    return t;
  }

  Future<void> updateProgress(String taskId, int progress) async {
    await _repo.updateTaskProgress(taskId, progress);
    await refresh();
  }
}
