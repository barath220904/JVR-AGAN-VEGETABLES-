import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/data/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../auth/models/app_user.dart';
import '../../auth/models/role_permissions.dart';
import '../providers/settings_provider.dart';
import '../../dashboard/widgets/dashboard_widgets.dart';

BadgeTone _roleTone(UserRole r) => switch (r) {
      UserRole.owner => BadgeTone.done,
      UserRole.manager => BadgeTone.progress,
      UserRole.worker => BadgeTone.grey,
    };

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  UserRole? _filter;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final users = settings.users;
    final q = _query.trim().toLowerCase();
    final list = users
        .where((u) => (_filter == null || u.role == _filter) && (q.isEmpty || u.name.toLowerCase().contains(q) || u.phone.contains(q)))
        .toList();

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'User management', backFallback: Routes.more),
      fab: AppFab(label: 'Add user', icon: AppIcons.userPlus, onPressed: () => context.push(Routes.newUser)),
      onRefresh: settings.refresh,
      children: [
        AppSearchField(hint: 'Search user', onChanged: (v) => setState(() => _query = v)),
        FilterChips<UserRole?>(
          values: [null, ...UserRole.values],
          labelOf: (r) => r?.label ?? 'All',
          selected: _filter,
          countOf: (r) => r == null ? users.length : users.where((u) => u.role == r).length,
          onChanged: (r) => setState(() => _filter = r),
        ),
        if (settings.isLoading)
          const SkeletonRows(count: 5)
        else if (settings.hasError)
          ErrorState(onRetry: settings.load)
        else if (list.isEmpty)
          const EmptyState(icon: AppIcons.user, title: 'No users found', message: 'Try a different name or role.')
        else
          ListCard(children: [
            for (final u in list)
              ListRow(
                onTap: () => context.push(Routes.user(u.id)),
                leading: u.active ? Avatar(Avatar.initialsOf(u.name)) : Avatar.grey(Avatar.initialsOf(u.name)),
                title: u.name,
                subtitle: u.phone,
                trailing: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    StatusBadge(u.role.label, _roleTone(u.role)),
                    const SizedBox(height: 4),
                    Text(u.active ? 'Active' : 'Disabled', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
                  ],
                ),
              ),
          ]),
        const Footnote('Version 1 supports up to 20 users.'),
      ],
    );
  }
}

/// Add a user, or edit one when [userId] is given.
class UserFormScreen extends StatefulWidget {
  const UserFormScreen({super.key, this.userId});
  final String? userId;

  @override
  State<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<UserFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController(text: 'mandi2026');
  UserRole _role = UserRole.manager;
  bool _active = true;
  bool _loaded = false;
  bool _saving = false;
  AppUser? _existing;

  bool get _isEdit => widget.userId != null;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final base = _existing;
      await context.read<SettingsProvider>().saveUser(AppUser(
            id: base?.id ?? '',
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            role: _role,
            active: _active,
            password: _isEdit ? (base?.password ?? 'mandi1234') : _password.text,
            workerId: base?.workerId,
          ));
      if (!mounted) return;
      AppToast.show(context, _isEdit ? 'User updated' : 'User added. Login details sent by SMS.');
      goBack(context, fallback: Routes.users);
    } on AppException catch (e) {
      if (mounted) AppToast.error(context, e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<(String, String, Color, String)> _capabilities(RolePermissions perms) {
    if (_role == UserRole.owner) {
      return const [(AppIcons.check, 'Everything, including finance, users and settings', AppColors.green, '')];
    }
    final allowed = perms.of(_role);
    final lines = <(String, String, Color, String)>[
      for (final p in Permission.values.where(allowed.contains)) (AppIcons.check, p.subtitle, AppColors.green, ''),
    ];
    final denied = Permission.values.where((p) => !allowed.contains(p)).map((p) => p.title.toLowerCase()).toList();
    if (denied.isNotEmpty) lines.add((AppIcons.x, 'Cannot open: ${denied.join(', ')}', AppColors.red, ''));
    if (_role == UserRole.worker) {
      return const [
        (AppIcons.check, 'See tasks assigned to them', AppColors.green, ''),
        (AppIcons.check, 'Update task progress and order status', AppColors.green, ''),
        (AppIcons.x, 'Cannot see any money or customer balances', AppColors.red, ''),
        (AppIcons.x, 'Cannot open settings', AppColors.red, ''),
      ];
    }
    return lines;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    if (_isEdit && !_loaded && settings.isReady) {
      for (final u in settings.users) {
        if (u.id == widget.userId) {
          _existing = u;
          _name.text = u.name;
          _phone.text = u.phone;
          _role = u.role;
          _active = u.active;
        }
      }
      _loaded = true;
    }
    final missing = _isEdit && settings.isReady && _existing == null;
    final isOwnerRow = _existing?.role == UserRole.owner;

    return Form(
      key: _form,
      child: AppScaffold(
        appBar: WhiteAppBar(title: _isEdit ? 'Edit user' : 'Add user', backFallback: Routes.users),
        bottomBar: missing
            ? null
            : ActionBar(children: [
                Expanded(child: AppButton(label: 'Cancel', kind: ButtonKind.outline, onPressed: () => goBack(context, fallback: Routes.users))),
                Expanded(flex: 2, child: AppButton(label: _saving ? 'Saving...' : 'Save user', onPressed: _saving ? null : _save)),
              ]),
        children: [
          if (_isEdit && settings.isLoading)
            const SkeletonRows(count: 3)
          else if (missing)
            EmptyState(icon: AppIcons.user, title: 'User not found', actionLabel: 'Back to users', onAction: () => goBack(context, fallback: Routes.users))
          else ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTextField(label: 'Full name', controller: _name, prefixIcon: AppIcons.user, hint: "Person's name", validator: (v) => Validators.required(v, 'Please enter the name')),
                  const SizedBox(height: 14),
                  AppTextField(label: 'Mobile number (used to log in)', controller: _phone, prefixText: '+91', hint: '10 digit number', keyboardType: TextInputType.phone, validator: Validators.phone),
                  if (!_isEdit) ...[
                    const SizedBox(height: 14),
                    AppTextField(label: 'Temporary password', controller: _password, prefixIcon: AppIcons.lock, validator: Validators.password, helper: 'They will be asked to change it on first login.'),
                  ],
                  const SizedBox(height: 14),
                  const FieldLabel('Role'),
                  const SizedBox(height: 6),
                  if (isOwnerRow)
                    const StatusBadge('Owner · Full access', BadgeTone.done)
                  else
                    SegmentedTabs<UserRole>(
                      values: const [UserRole.manager, UserRole.worker],
                      labelOf: (r) => r.label,
                      selected: _role,
                      onChanged: (r) => setState(() => _role = r),
                    ),
                ],
              ),
            ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CapsLabel('${_role.label} can'),
                  const SizedBox(height: 8),
                  for (final c in _capabilities(settings.permissions))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(children: [
                        AppIcon(c.$1, size: 18, color: c.$3),
                        const SizedBox(width: 8),
                        Expanded(child: Text(c.$2)),
                      ]),
                    ),
                  if (_role != UserRole.owner)
                    InkWell(
                      onTap: () => context.push(Routes.permissions),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Change role permissions', style: TextStyle(color: AppColors.emerald, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            AppCard(
              child: SwitchRow(
                title: 'Account active',
                subtitle: 'Turn off to block login',
                value: _active,
                onChanged: isOwnerRow ? null : (v) => setState(() => _active = v),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
