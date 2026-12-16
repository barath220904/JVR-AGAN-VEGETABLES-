import '../models/app_user.dart';

/// What the server says about a mobile number, so the app knows what to ask next.
enum PhoneStatus {
  /// The owner's number and the owner account exists: ask for the password.
  ownerLogin,

  /// Already joined as a worker or manager: sign in with their PIN.
  member,

  /// Known, but has no PIN yet (the owner added them): choose one now.
  setPin,

  /// Known, but the owner turned their login off.
  disabled,

  /// Not seen before: join as a worker.
  unknown,
}

/// Sign-in operations. Implemented by the API and by the sample data.
abstract class AuthRepository {
  /// The owner's number and password are configured on the server only.
  Future<PhoneStatus> checkPhone(String phone);

  /// The owner sends the password from the server settings; workers and managers send their PIN.
  /// The role comes from the account. Throws [AuthException] when sign-in is refused.
  Future<AppUser> login({required String phone, required String password});

  /// A new number joins as a worker with a PIN they choose. The owner can promote them later.
  Future<AppUser> join({required String name, required String phone, required String pin});

  /// First sign-in for someone the owner added: choose a PIN.
  Future<AppUser> setPin({required String phone, required String pin});

  /// The signed-in account as the server sees it now (the role can change when the owner
  /// promotes someone). Null when there is nothing newer to report.
  Future<AppUser?> currentUser();

  /// Ends the session.
  Future<void> logout();
}
