import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../dashboard/widgets/dashboard_widgets.dart';
import '../models/money_transaction.dart';
import '../providers/finance_provider.dart';

/// Finance tab. Keeps sales (billed), collections (cash in) and payables separate.
class FinanceHubScreen extends StatelessWidget {
  const FinanceHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final f = context.watch<FinanceProvider>();
    final today = AppClock.today();
    final daily = f.periodSummary(DashboardPeriod.daily);

    Widget money(String label, String sub, String icon, IconTone tone, int amount, {Color? color}) => ListRow(
          leading: IconBox(icon, tone: tone),
          title: label,
          subtitle: sub,
          trailing: Text(Money.rupees(amount), style: AppText.num.copyWith(fontWeight: FontWeight.w700, color: color)),
        );

    return AppScaffold(
      appBar: WhiteAppBar(
        title: 'Finance',
        large: true,
        showBack: false,
        actions: [StatusBadge('Today, ${AppDates.dayMonth(today)}', BadgeTone.grey)],
      ),
      onRefresh: f.refresh,
      children: [
        if (f.hasError)
          ErrorState(onRetry: f.load)
        else if (f.isLoading)
          const SkeletonRows(count: 4)
        else ...[
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Net cash today', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xE6FFFFFF))),
                Text(Money.rupees(f.netCashToday), style: AppText.display.copyWith(color: Colors.white)),
                const SizedBox(height: 4),
                Text(
                  'Collected ${Money.rupees(f.collectedToday)} − supplier payments ${Money.rupees(f.supplierPaidToday)} − expenses ${Money.rupees(f.expensesToday)}',
                  style: const TextStyle(fontSize: 12, color: Color(0xE6FFFFFF)),
                ),
              ],
            ),
          ),
          StatBanner(
            tone: BannerTone.info,
            icon: AppIcons.alert,
            text: TextSpan(children: [
              const TextSpan(text: 'Sales are not cash.', style: TextStyle(fontWeight: FontWeight.w700)),
              const TextSpan(text: ' Sales is what you billed. Only '),
              const TextSpan(text: 'Collected', style: TextStyle(fontWeight: FontWeight.w700)),
              const TextSpan(text: ' and '),
              const TextSpan(text: 'Paid', style: TextStyle(fontWeight: FontWeight.w700)),
              const TextSpan(text: ' amounts move real money.'),
            ]),
          ),
          const SectionHeader('Money coming in'),
          ListCard(children: [
            money('Sales', 'Billed today, not yet cash', AppIcons.up, IconTone.blue, daily.sales),
            money('Collected', 'Actually received today', AppIcons.cash, IconTone.green, f.collectedToday, color: AppColors.green),
            money('Receivables', 'Total customers still owe', AppIcons.users, IconTone.amber, f.totalReceivable, color: AppColors.amberText),
          ]),
          const SectionHeader('Money going out'),
          ListCard(children: [
            money('Supplier payments', 'Paid to farmers today', AppIcons.out, IconTone.purple, f.supplierPaidToday, color: AppColors.red),
            money('Payables', 'Total you still owe', AppIcons.truck, IconTone.purple, f.totalPayable, color: AppColors.purpleText),
            money('Expenses', 'Diesel, wages, rent', AppIcons.receipt, IconTone.red, f.expensesToday, color: AppColors.red),
          ]),
          const SectionHeader('Open a ledger'),
          TileRow(gap: 12, tiles: [
            _LinkCard(AppIcons.users, IconTone.amber, 'Customer receivables', '${f.customersOwing} customers owe you', Routes.receivables),
            _LinkCard(AppIcons.truck, IconTone.purple, 'Supplier payables', '${f.suppliersToPay} suppliers to pay', Routes.payables),
          ]),
          TileRow(gap: 12, tiles: [
            _LinkCard(AppIcons.receipt, IconTone.red, 'Expenses', '${f.expenses.length} entries this month', Routes.expenses),
            const _LinkCard(AppIcons.activity, IconTone.green, 'Transactions', 'All money in and out', Routes.transactions),
          ]),
        ],
      ],
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard(this.icon, this.tone, this.title, this.sub, this.route);
  final String icon;
  final IconTone tone;
  final String title;
  final String sub;
  final String route;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push(route),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBox(icon, tone: tone, iconSize: 22),
          const SizedBox(height: 8),
          Text(title, style: AppText.bodyBold),
          const SizedBox(height: 8),
          Text(sub, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
        ],
      ),
    );
  }
}
