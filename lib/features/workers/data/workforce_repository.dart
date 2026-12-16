import '../../../core/data/change_source.dart';
import '../models/worker.dart';

/// Team members.
abstract class WorkforceRepository implements ChangeSource {
  Future<List<Worker>> fetchWorkers();

  /// Creates the worker when [Worker.id] is empty, otherwise updates it.
  Future<void> saveWorker(Worker worker);

  /// Forgot PIN: clears it so the person chooses a new one at their next sign-in.
  Future<void> resetPin(String id);

  /// Throws [AppException] while the worker still has items to pack.
  Future<void> removeWorker(String id);
}
