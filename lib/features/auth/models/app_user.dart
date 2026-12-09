/// The three roles from the design. Each gets its own navigation and screen access.
enum UserRole {
  owner('Owner', 'Owner · Full access'),
  manager('Manager', 'Manager'),
  worker('Worker', 'Worker');

  const UserRole(this.label, this.badge);
  final String label;
  final String badge;
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    this.active = true,
    this.password = 'mandi1234',
    this.workerId,
  });

  final String id;
  final String name;

  /// Display format `98400 10001`.
  final String phone;
  final UserRole role;
  final bool active;

  /// Mock-only. The real backend never sends passwords to the client.
  final String password;

  /// Links a worker login to the worker record that owns the tasks.
  final String? workerId;

  String get firstName => name.split(' ').first;

  AppUser copyWith({String? name, String? phone, UserRole? role, bool? active, String? password, String? workerId}) =>
      AppUser(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        role: role ?? this.role,
        active: active ?? this.active,
        password: password ?? this.password,
        workerId: workerId ?? this.workerId,
      );
}
