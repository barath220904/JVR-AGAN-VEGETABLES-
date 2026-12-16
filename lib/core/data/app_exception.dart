/// Errors surfaced to the UI. The real API client should map HTTP failures to these.
class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The server could not be reached.
class NetworkException extends AppException {
  const NetworkException([super.message = 'No internet. Your entry is kept. Try again when connected.']);
}

/// The sign-in was wrong or the session is no longer valid.
class AuthException extends AppException {
  const AuthException([super.message = 'Wrong mobile number or password']);
}
