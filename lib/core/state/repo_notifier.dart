import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../utils/load_status.dart';

/// Base class for feature providers: tracks [status], loads from a repository and
/// silently refreshes whenever the data source reports a change.
abstract class RepoNotifier extends ChangeNotifier {
  RepoNotifier(Stream<void> changes) {
    _sub = changes.listen((_) => refresh());
  }

  StreamSubscription<void>? _sub;
  bool _disposed = false;

  /// Whether the screens should show a skeleton, the data or an error.
  LoadStatus status = LoadStatus.loading;
  String? error;

  bool get isLoading => status == LoadStatus.loading;
  bool get hasError => status == LoadStatus.error;
  bool get isReady => status == LoadStatus.ready;

  /// Fetch everything this provider owns and store it. Throw on failure.
  Future<void> fetch();

  /// Shows the skeleton while loading (first load or "Try again").
  ///
  /// On failure the status becomes error and [error] holds the reason.
  Future<void> load() async {
    status = LoadStatus.loading;
    error = null;
    _notify();
    try {
      await fetch();
      status = LoadStatus.ready;
    } catch (e) {
      status = LoadStatus.error;
      error = e.toString();
    }
    _notify();
  }

  /// Background refresh: keeps the current data on screen and ignores failures.
  Future<void> refresh() async {
    try {
      await fetch();
      status = LoadStatus.ready;
      error = null;
      _notify();
    } catch (_) {
      // Keep showing what we have; the next explicit load() will surface errors.
    }
  }

  /// Avoids notifying after dispose, when a late reply arrives.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// For subclasses that change local state optimistically.
  void notifyChanged() => _notify();

  @override
  /// Stops listening for changes.
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}
