import '../../../core/data/change_source.dart';
import '../models/worker.dart';

abstract class WorkforceRepository implements ChangeSource {
  Future<List<Worker>> fetchWorkers();

  /// Creates the worker when [Worker.id] is empty, otherwise updates it.
  Future<void> saveWorker(Worker worker);

  /// Throws [AppException] while the worker still has items to pack.
  Future<void> removeWorker(String id);
}
