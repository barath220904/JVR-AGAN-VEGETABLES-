/// The kind of work a person does. Separate from the login role.
enum WorkRole {
  loader('Loader'),
  weigher('Weigher'),
  sorter('Sorter'),
  driver('Driver'),
  packer('Packer');

  const WorkRole(this.label);
  final String label;
}

/// One team member.
class Worker {
  const Worker({
    required this.id,
    required this.name,
    required this.phone,
    this.role = WorkRole.loader,
    this.canLogin = true,
    this.onDuty = true,
    this.isManager = false,
  });

  /// Empty for a worker that has not been saved yet.
  final String id;
  final String name;
  final String phone;
  final WorkRole role;
  final bool canLogin;
  final bool onDuty;

  /// Managers create orders, assign workers and see reports.
  final bool isManager;

  /// A changed copy.
  Worker copyWith({String? id, String? name, String? phone, WorkRole? role, bool? canLogin, bool? onDuty, bool? isManager}) =>
      Worker(
        id: id ?? this.id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        role: role ?? this.role,
        canLogin: canLogin ?? this.canLogin,
        onDuty: onDuty ?? this.onDuty,
        isManager: isManager ?? this.isManager,
      );
}
