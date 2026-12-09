import '../../../core/data/change_source.dart';
import '../../tasks/models/task.dart';
import '../models/worker.dart';

/// Workers and their tasks.
abstract class WorkforceRepository implements ChangeSource {
  Future<List<Worker>> fetchWorkers();

  /// Creates the worker when [Worker.id] is empty, otherwise updates it.
  Future<Worker> saveWorker(Worker worker);
  Future<void> removeWorker(String workerId);

  Future<List<WorkTask>> fetchTasks();
  Future<WorkTask> createTask(NewTaskInput input);
  Future<void> updateTaskProgress(String taskId, int progress);
}
