import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../settings/models/settings_models.dart';
import '../../tasks/models/task.dart';
import '../../workers/providers/workforce_provider.dart';
import '../../dashboard/widgets/dashboard_widgets.dart';

class WorkerProfileScreen extends StatefulWidget {
  const WorkerProfileScreen({super.key});

  @override
  State<WorkerProfileScreen> createState() => _WorkerProfileScreenState();
}

class _WorkerProfileScreenState extends State<WorkerProfileScreen> {
  AppLanguage _language = AppLanguage.english;

  Future<void> _logout() async {
    final yes = await showConfirmSheet(
      context,
      icon: AppIcons.logout,
      title: 'Logout?',
      message: 'You will need your mobile number and password to sign in again.',
      confirmLabel: 'Yes, logout',
      cancelLabel: 'Stay signed in',
      destructive: true,
    );
    if (yes && mounted) context.read<AuthProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    final workforce = context.watch<WorkforceProvider>();
    final worker = workforce.workerById(user.workerId);
    final mine = workforce.service.tasksFor(user.workerId ?? '', workforce.tasks);
    final today = AppClock.today();
    final completed = mine.where((t) => t.statusOn(today) == TaskStatus.completed).length;

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Profile', large: true, showBack: false),
      children: [
        AppCard(
          child: Column(
            children: [
              Avatar(Avatar.initialsOf(user.name), size: 72),
              const SizedBox(height: 6),
              Text(user.name, style: AppText.title),
              const SizedBox(height: 6),
              Text('${worker?.role.title ?? 'Worker'} · JVR Agan Vegetables', style: const TextStyle(color: Color(0xFF5B6B62))),
              const SizedBox(height: 6),
              StatusBadge(worker?.onDuty == false ? 'On leave' : 'On duty today', worker?.onDuty == false ? BadgeTone.grey : BadgeTone.done),
            ],
          ),
        ),
        TileRow(gap: 12, tiles: [
          KpiCard(label: 'Tasks assigned', value: '${mine.length}'),
          KpiCard(label: 'Completed', value: '$completed', valueColor: const Color(0xFF166534)),
        ]),
        ListCard(children: [
          ListRow(leading: const IconBox(AppIcons.phone, tone: IconTone.grey), title: '', titleWidget: Text(user.phone, style: AppText.bodyBold), subtitle: 'Mobile'),
          ListRow(
              leading: const IconBox(AppIcons.user, tone: IconTone.grey),
              title: '',
              titleWidget: Text(worker?.managerName ?? 'Suresh Kumar', style: AppText.bodyBold),
              subtitle: 'Manager'),
          ListRow(
            leading: const IconBox(AppIcons.lock, tone: IconTone.grey),
            title: 'Change password',
            trailing: const AppIcon(AppIcons.right, size: 18),
            onTap: () => AppToast.show(context, 'Ask your manager or the owner to reset your password.'),
          ),
        ]),
        LabeledField(
          label: 'App language',
          child: SegmentedTabs<AppLanguage>(
            values: AppLanguage.values,
            labelOf: (l) => l.label,
            selected: _language,
            onChanged: (l) => setState(() => _language = l),
          ),
        ),
        AppButton(label: 'Logout', icon: AppIcons.logout, kind: ButtonKind.dangerOutline, onPressed: _logout),
      ],
    );
  }
}
