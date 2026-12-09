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

  Future<bool> login({required String phone, required String password, required UserRole role}) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _repo.login(phone: phone, password: password, role: role);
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

  void logout() {
    _user = null;
    _error = null;
    notifyListeners();
  }
}
