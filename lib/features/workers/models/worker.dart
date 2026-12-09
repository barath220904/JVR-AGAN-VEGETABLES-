enum WorkRole {
  loader('Loader', 'Loader'),
  weigher('Weigher', 'Weigher'),
  sorter('Sorter', 'Sorter and grader'),
  driver('Driver', 'Tempo driver'),
  packer('Packer', 'Packer');

  const WorkRole(this.label, this.title);

  /// Short label for chips.
  final String label;

  /// Description used in lists.
  final String title;
}

enum WorkerAvailability { busy, available, onLeave }

class Worker {
  const Worker({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    this.canLogin = true,
    this.onDuty = true,
    this.backOn,
    this.managerName = 'Suresh Kumar',
  });

  final String id;
  final String name;
  final String phone;
  final WorkRole role;
  final bool canLogin;
  final bool onDuty;
  final DateTime? backOn;
  final String managerName;

  Worker copyWith({String? name, String? phone, WorkRole? role, bool? canLogin, bool? onDuty}) => Worker(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        role: role ?? this.role,
        canLogin: canLogin ?? this.canLogin,
        onDuty: onDuty ?? this.onDuty,
        backOn: backOn,
        managerName: managerName,
      );
}
