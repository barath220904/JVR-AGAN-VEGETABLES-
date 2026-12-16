/// Repositories expose a stream that fires when server data changed so providers
/// can silently refresh (a real backend can map this to polling or websockets).
///
/// Base of every repository.
abstract class ChangeSource {
  Stream<void> get changes;
}
