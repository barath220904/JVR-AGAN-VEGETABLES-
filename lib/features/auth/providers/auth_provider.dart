import 'package:material_ui/material_ui.dart';

import '../../../core/data/app_exception.dart';
import '../../settings/models/settings_models.dart';
import '../data/auth_repository.dart';
import '../models/app_user.dart';

/// Holds the signed-in user. The router listens to this to guard screens by role.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repo);
  final AuthRepository _repo;

  AppUser? _user;
  bool _busy = false;
  String? _error;
  AppLanguage _language = AppLanguage.english;

  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;
  UserRole? get role => _user?.role;
  bool get isBusy => _busy;
  String? get error => _error;

  /// Choice made on the Profile screen. The app text is not translated yet.
  AppLanguage get language => _language;

  void setLanguage(AppLanguage value) {
    _language = value;
    notifyListeners();
  }

  bool isOwnerPhone(String phone) => _repo.isOwnerPhone(phone);

  Future<bool> login({required String phone, required String password}) =>
      _signIn(() => _repo.login(phone: phone, password: password));

  Future<bool> register({required String name, required String phone, required String password, String? warehouse}) =>
      _signIn(() => _repo.register(name: name, phone: phone, password: password, warehouse: warehouse));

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
