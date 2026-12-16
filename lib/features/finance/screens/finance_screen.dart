import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../orders/providers/orders_provider.dart';
import '../providers/finance_provider.dart';

/// The two views of the screen.
enum _Tab {
  stores('Stores'),
  expenses('My expenses');

  const _Tab(this.label);
  final String label;
}

/// Owner's money overview: store balances, or business expenses.
class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  _Tab _tab = _Tab.stores;

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final orders = context.watch<OrdersProvider>();
    final stores = _tab == _Tab.stores;

    /// Two summary figures side by side.
    Widget totals(String a, String aLabel, Color? aColor, String b, String bLabel, Color? bColor) => Row(
          children: [
            Expanded(child: KpiCard(label: aLabel, value: a, valueColor: aColor, centered: true)),
            const SizedBox(width: 12),
            Expanded(child: KpiCard(label: bLabel, value: b, valueColor: bColor, centered: true)),
          ],
        );

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Finance', showBack: false, large: true),
      fab: AppFab(
        label: stores ? 'Add money entry' : 'Add expense',
        icon: AppIcons.plus,
        onPressed: () => context.push(stores ? Routes.moneyEntry() : Routes.addExpense),
      ),
      children: [
        SegmentedTabs<_Tab>(
          values: _Tab.values,
          labelOf: (t) => t.label,
          selected: _tab,
          onChanged: (t) => setState(() => _tab = t),
        ),
        if (finance.hasError || orders.hasError)
          ErrorState(onRetry: () {
            finance.load();
            orders.load();
          })
        else if (finance.isLoading || orders.isLoading)
          const SkeletonRows()
        else if (stores) ...[
          totals(Money.rupees(finance.willGet), 'You will get', AppColors.green, Money.rupees(finance.willGive),
              'You will give', AppColors.red),
          ListCard(children: [
            for (final s in orders.stores)
              () {
                final balance = finance.balanceOf(s.id);
                return ListRow(
                  title: s.name,
                  onTap: () => context.push(Routes.store(s.id)),
                  trailing: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Money.rupees(balance.abs()),
                        style: AppText.num.copyWith(
                          fontWeight: FontWeight.w700,
                          color: balance > 0 ? AppColors.green : (balance < 0 ? AppColors.red : AppColors.muted),
                        ),
                      ),
                      Text(balance > 0 ? 'You will get' : (balance < 0 ? 'You will give' : 'Settled'),
                          style: AppText.caption),
                    ],
                  ),
                );
              }(),
          ]),
        ] else ...[
          totals(Money.rupees(finance.spentToday), 'Spent today', null, Money.rupees(finance.spentThisMonth),
              'This month', null),
          ListCard(children: [
            for (final e in finance.expenses)
              ListRow(
                title: e.title,
                subtitle: AppDates.daysFromToday(e.at) == 0 ? 'Today' : AppDates.dayMonth(e.at),
                trailing: Text(Money.rupees(e.amount), style: AppText.num.copyWith(fontWeight: FontWeight.w700)),
              ),
          ]),
        ],
      ],
    );
  }
}
