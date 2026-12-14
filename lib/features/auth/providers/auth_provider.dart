import 'package:material_ui/material_ui.dart';

import '../../../core/data/app_exception.dart';
import '../data/auth_repository.dart';
import '../models/app_user.dart';

/// Holds the signed-in user. The router listens to this to guard screens by role.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repo);
  final AuthRepository _repo;

  AppUser? _user;
  bool _busy = false;
  String? _error;

  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;
  UserRole? get role => _user?.role;
  bool get isBusy => _busy;
  String? get error => _error;

  /// Asks the server what to do with this number. Returns null (and sets [error]) on failure.
  Future<PhoneStatus?> checkPhone(String phone) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      return await _repo.checkPhone(phone);
    } on AppException catch (e) {
      _error = e.message;
      return null;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void fail(String message) {
    _error = message;
    notifyListeners();
  }

  /// [password] is the owner's password, or a worker's or manager's PIN.
  Future<bool> login({required String phone, required String password}) =>
      _signIn(() => _repo.login(phone: phone, password: password));

  Future<bool> join({required String name, required String phone, required String pin}) =>
      _signIn(() => _repo.join(name: name, phone: phone, pin: pin));

  Future<bool> setPin({required String phone, required String pin}) => _signIn(() => _repo.setPin(phone: phone, pin: pin));

  Future<bool> _signIn(Future<AppUser> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _user = await action();
      return true;
    } on AppException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  /// Picks up a role change made by the owner without a new sign-in. The router then moves
  /// the person to the right screens and the app reloads its data.
  Future<void> syncUser() async {
    final current = _user;
    if (current == null) return;
    try {
      final next = await _repo.currentUser();
      if (next != null && _user != null && next.role != current.role) {
        _user = next;
        notifyListeners();
      }
    } catch (_) {
      // Offline or a passing error: keep the current session.
    }
  }

  /// The server rejected the session (for example after it timed out): go back to sign-in.
  void expireSession() {
    if (_user == null) return;
    _user = null;
    _error = 'Your session expired. Please sign in again.';
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await _repo.logout();
    } catch (_) {
      // Clear the local session even when the server cannot be reached.
    } finally {
      _user = null;
      _error = null;
      notifyListeners();
    }
  }
}
