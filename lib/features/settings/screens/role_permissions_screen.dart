import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/app_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/models/app_user.dart';
import '../../auth/models/role_permissions.dart';
import '../providers/settings_provider.dart';

IconTone _tone(Permission p) => switch (p) {
      Permission.orders => IconTone.green,
      Permission.assign => IconTone.amber,
      Permission.status => IconTone.blue,
      Permission.receivables => IconTone.amber,
      Permission.payables => IconTone.purple,
      Permission.expenses => IconTone.red,
      Permission.transactions => IconTone.grey,
      Permission.settings => IconTone.grey,
    };

String _icon(Permission p) => switch (p) {
      Permission.orders => AppIcons.orders,
      Permission.assign => AppIcons.users,
      Permission.status => AppIcons.tasks,
      Permission.receivables => AppIcons.users,
      Permission.payables => AppIcons.truck,
      Permission.expenses => AppIcons.receipt,
      Permission.transactions => AppIcons.activity,
      Permission.settings => AppIcons.shield,
    };

/// Choose what Managers can open. Workers are fixed to status updates only.
class RolePermissionsScreen extends StatefulWidget {
  const RolePermissionsScreen({super.key});

  @override
  State<RolePermissionsScreen> createState() => _RolePermissionsScreenState();
}

class _RolePermissionsScreenState extends State<RolePermissionsScreen> {
  UserRole _role = UserRole.manager;
  Set<Permission>? _draft;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    if (_draft == null && settings.isReady) _draft = {...settings.permissions.manager};
    final worker = _role == UserRole.worker;
    final on = worker ? RolePermissions.workerFixed : (_draft ?? <Permission>{});

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Role permissions', backFallback: Routes.more),
      bottomBar: ActionBar(children: [
        Expanded(
          child: AppButton(
            label: _saving ? 'Saving...' : 'Save permissions',
            onPressed: (_saving || _draft == null)
                ? null
                : () async {
                    setState(() => _saving = true);
                    try {
                      await context.read<SettingsProvider>().saveManagerPermissions(_draft!);
                      if (context.mounted) AppToast.show(context, 'Permissions saved');
                    } on AppException catch (e) {
                      if (context.mounted) AppToast.error(context, e.message);
                    } finally {
                      if (mounted) setState(() => _saving = false);
                    }
                  },
          ),
        ),
      ]),
      children: [
        StatBanner(
          tone: BannerTone.info,
          icon: AppIcons.shield,
          text: TextSpan(children: [
            const TextSpan(text: 'The '),
            const TextSpan(text: 'Owner', style: TextStyle(fontWeight: FontWeight.w700)),
            const TextSpan(text: ' always has full access. Choose what Managers and Workers can open.'),
          ]),
        ),
        SegmentedTabs<UserRole>(
          values: const [UserRole.manager, UserRole.worker],
          labelOf: (r) => r.label,
          selected: _role,
          onChanged: (r) => setState(() => _role = r),
        ),
        if (settings.isLoading)
          const SkeletonRows(count: 6)
        else if (settings.hasError)
          ErrorState(onRetry: settings.load)
        else
          ListCard(children: [
            for (final p in Permission.values)
              ListRow(
                leading: IconBox(_icon(p), tone: _tone(p)),
                title: '',
                titleWidget: Text(p.title, style: AppText.bodyBold),
                subtitle: p.subtitle,
                trailing: AppSwitch(
                  value: on.contains(p),
                  semanticLabel: p.title,
                  onChanged: worker
                      ? null
                      : (v) => setState(() {
                            v ? _draft!.add(p) : _draft!.remove(p);
                          }),
                ),
              ),
          ]),
        const Text('Money screens are hidden from Workers and cannot be switched on.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }
}
