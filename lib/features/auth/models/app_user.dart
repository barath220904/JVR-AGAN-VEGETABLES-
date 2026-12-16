/// The three roles from the design. Each gets its own navigation and screen access.
enum UserRole {
  owner('Owner'),
  manager('Manager'),
  worker('Worker');

  const UserRole(this.label);
  final String label;
}

/// The signed-in person.
class AppUser {
  const AppUser({required this.name, required this.phone, required this.role, this.workerId});

  final String name;

  /// Display format `98765 43210`.
  final String phone;
  final UserRole role;

  /// Set for managers and workers: the worker record behind this login.
  final String? workerId;

  /// Used in the home screen greeting.
  String get firstName => name.split(' ').first;
}
