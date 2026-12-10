import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/providers/orders_provider.dart';
import '../../reports/services/report_service.dart';
import '../../settings/models/settings_models.dart';
import '../../settings/screens/more_screen.dart';
import '../../workers/providers/workforce_provider.dart';

class WorkerProfileScreen extends StatelessWidget {
  const WorkerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final orders = context.watch<OrdersProvider>();
    final workforce = context.watch<WorkforceProvider>();
    final me = workforce.byId(auth.user?.workerId);
    final stat = me == null ? null : ReportService.month([me], orders.workerTotals, orders.todayTasks).single;

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Profile', showBack: false, large: true),
      children: [
        const UserCard(),
        const SectionHeader('This month'),
        Row(
          children: [
            Expanded(child: KpiCard(label: 'Tasks', value: '${stat?.done ?? 0}/${stat?.given ?? 0}', centered: true)),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(label: 'Done', value: '${stat?.pct ?? 0}%', valueColor: AppColors.green, centered: true),
            ),
            const SizedBox(width: 10),
            Expanded(child: KpiCard(label: 'Kg packed', value: Money.format(stat?.kg ?? 0), centered: true)),
          ],
        ),
        ListCard(children: [
          ListRow(
            title: 'Manager',
            trailing: Text(workforce.managers.firstOrNull?.name ?? 'Owner',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          ListRow(
            title: 'Change password',
            trailing: const AppIcon(AppIcons.right, size: 18),
            onTap: () => AppToast.show(context, 'Ask the owner to reset your password.'),
          ),
        ]),
        AppCard(
          child: LabeledField(
            label: 'App language',
            child: SegmentedTabs<AppLanguage>(
              values: AppLanguage.values,
              labelOf: (l) => l.label,
              selected: auth.language,
              onChanged: auth.setLanguage,
            ),
          ),
        ),
        AppButton(
          label: 'Logout',
          icon: AppIcons.logout,
          kind: ButtonKind.dangerOutline,
          onPressed: () => confirmLogout(context),
        ),
      ],
    );
  }
}
