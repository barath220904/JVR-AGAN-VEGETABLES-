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

/// One store's balance and statement, with buttons to add an entry.
class StoreAccountScreen extends StatelessWidget {
  const StoreAccountScreen({super.key, required this.storeId});
  final String storeId;

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final store = context.watch<OrdersProvider>().storeById(storeId);
    final balance = finance.balanceOf(storeId);
    final statement = finance.statement(storeId);

    /// Opens the entry form with this store already chosen.
    void entry({required bool gave}) => context.push(Routes.moneyEntry(storeId: storeId, gave: gave));

    return AppScaffold(
      appBar: WhiteAppBar(title: store?.name ?? 'Store', backFallback: Routes.finance),
      bottomBar: ActionBar(children: [
        Expanded(child: AppButton(label: 'I got money', kind: ButtonKind.outline, onPressed: () => entry(gave: false))),
        Expanded(child: AppButton(label: 'I gave money', onPressed: () => entry(gave: true))),
      ]),
      children: [
        if (finance.hasError)
          ErrorState(onRetry: finance.load)
        else if (finance.isLoading)
          const SkeletonRows()
        else ...[
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  balance > 0
                      ? 'This store has to give you'
                      : (balance < 0 ? 'You have to give this store' : 'This store is settled'),
                  style: const TextStyle(fontSize: 13, color: Color(0xE6FFFFFF)),
                ),
                Text(Money.rupees(balance.abs()), style: AppText.display.copyWith(color: Colors.white)),
              ],
            ),
          ),
          if (statement.isEmpty)
            const EmptyState(icon: AppIcons.book, title: 'No entries yet')
          else
            ListCard(children: [
              for (final (:entry, :balance) in statement)
                ListRow(
                  title: entry.gave ? 'I gave' : 'I got',
                  subtitle: [
                    AppDates.dayMonth(entry.at),
                    'balance ${Money.rupees(balance.abs())}',
                    if (entry.note.isNotEmpty) entry.note,
                  ].join(' · '),
                  trailing: Text(
                    Money.rupees(entry.amount),
                    style: AppText.num.copyWith(
                        fontWeight: FontWeight.w700, color: entry.gave ? AppColors.red : AppColors.green),
                  ),
                ),
            ]),
        ],
      ],
    );
  }
}
