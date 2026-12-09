import 'app_user.dart';

/// Switchable capabilities listed on the "Role permissions" screen.
enum Permission {
  orders('Orders', 'Create and edit orders'),
  assign('Assign workers', 'Give tasks to workers'),
  status('Update status', 'Mark orders and tasks'),
  receivables('Customer balances', 'View receivables'),
  payables('Supplier payables', 'View and record payments'),
  expenses('Expenses', 'Add and view expenses'),
  transactions('Transactions', 'All money in and out'),
  settings('Settings and users', 'Business, users, backup');

  const Permission(this.title, this.subtitle);
  final String title;
  final String subtitle;
}

/// Permission matrix. The Owner always has everything; Workers are fixed to
/// "update status" and can never see money screens.
class RolePermissions {
  const RolePermissions({required this.manager});

  factory RolePermissions.defaults() => const RolePermissions(
        manager: {Permission.orders, Permission.assign, Permission.status, Permission.receivables},
      );

  final Set<Permission> manager;

  static const Set<Permission> workerFixed = {Permission.status};

  Set<Permission> of(UserRole role) {
    switch (role) {
      case UserRole.owner:
        return Permission.values.toSet();
      case UserRole.manager:
        return manager;
      case UserRole.worker:
        return workerFixed;
    }
  }

  bool allows(UserRole role, Permission p) => of(role).contains(p);

  RolePermissions withManager(Set<Permission> next) => RolePermissions(manager: Set.unmodifiable(next));
}
