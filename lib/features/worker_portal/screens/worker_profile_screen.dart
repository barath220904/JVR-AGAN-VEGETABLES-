import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/language_provider.dart';
import '../../../core/l10n/tr.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/providers/orders_provider.dart';
import '../../reports/services/report_service.dart';
import '../../settings/screens/more_screen.dart';
import '../../workers/providers/workforce_provider.dart';

/// The worker's details, this month's figures, the Tamil switch and logout.
class WorkerProfileScreen extends StatelessWidget {
  const WorkerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tr = Tr.of(context);
    final auth = context.watch<AuthProvider>();
    final orders = context.watch<OrdersProvider>();
    final workforce = context.watch<WorkforceProvider>();
    final me = workforce.byId(auth.user?.workerId);
    final stat = me == null ? null : ReportService.month([me], orders.workerTotals, orders.todayTasks).single;

    return AppScaffold(
      appBar: WhiteAppBar(title: tr('Profile', 'சுயவிவரம்'), showBack: false, large: true),
      children: [
        const UserCard(),
        SectionHeader(tr('This month', 'இந்த மாதம்')),
        Row(
          children: [
            Expanded(child: KpiCard(label: tr('Tasks', 'வேலைகள்'), value: '${stat?.done ?? 0}/${stat?.given ?? 0}', centered: true)),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(label: tr('Done', 'முடிந்தது'), value: '${stat?.pct ?? 0}%', valueColor: AppColors.green, centered: true),
            ),
            const SizedBox(width: 10),
            Expanded(child: KpiCard(label: tr('Kg packed', 'பேக் கிலோ'), value: Money.format(stat?.kg ?? 0), centered: true)),
          ],
        ),
        ListCard(children: [
          ListRow(
            title: tr('Manager', 'மேலாளர்'),
            trailing: Text(workforce.managers.firstOrNull?.name ?? tr('Owner', 'உரிமையாளர்'),
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          ListRow(
            title: tr('Change password', 'PIN மாற்ற'),
            trailing: const AppIcon(AppIcons.right, size: 18),
            onTap: () => AppToast.show(
                context, tr('Ask the owner to reset your password.', 'PIN எண்ணை மாற்ற உரிமையாளரிடம் கேளுங்கள்.')),
          ),
        ]),
        SectionHeader(tr('Settings', 'அமைப்புகள்')),
        AppCard(
          child: SwitchRow(
            title: 'தமிழ்',
            subtitle: tr('Show the app in Tamil', 'செயலி தமிழில் காட்டப்படுகிறது'),
            value: tr.tamil,
            onChanged: (on) => context.read<LanguageProvider>().setTamil(auth.user!.phone, on),
          ),
        ),
        AppButton(
          label: tr('Logout', 'வெளியேறு'),
          icon: AppIcons.logout,
          kind: ButtonKind.dangerOutline,
          onPressed: () => confirmLogout(context),
        ),
      ],
    );
  }
}
