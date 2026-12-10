import '../models/app_user.dart';

abstract class AuthRepository {
  /// The role comes from the account, not from the person signing in.
  /// Throws [AuthException] when the credentials do not match.
  Future<AppUser> login({required String phone, required String password});

  /// Creates an account and signs it in. The owner's number gets the owner account
  /// (and may set the warehouse name); every other number starts as a worker.
  Future<AppUser> register({required String name, required String phone, required String password, String? warehouse});

  Future<void> logout();

  bool isOwnerPhone(String phone);
}
