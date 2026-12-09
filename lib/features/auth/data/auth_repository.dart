import '../models/app_user.dart';

abstract class AuthRepository {
  /// Throws [AuthException] when the credentials do not match an active user of [role].
  Future<AppUser> login({required String phone, required String password, required UserRole role});
}
