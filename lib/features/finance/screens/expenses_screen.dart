import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../providers/finance_provider.dart';

/// Business expenses (diesel, wages, rent). Not supplier payments.
class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final f = context.watch<FinanceProvider>();
    final cats = f.expenseCategories;
    final maxCat = cats.isEmpty ? 1 : cats.first.amount;
    final month = AppDates.monthShort(AppClock.today());
    final history = [...f.expenses]..sort((a, b) => b.date.compareTo(a.date));

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Expenses', backFallback: Routes.finance),
      onRefresh: f.refresh,
      fab: AppFab(label: 'Add expense', icon: AppIcons.plus, onPressed: () => context.push(Routes.addExpense)),
      children: [
        if (f.hasError)
          ErrorState(onRetry: f.load)
        else if (f.isLoading)
          const SkeletonRows(count: 5)
        else ...[
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Spent this month', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xE6FFFFFF))),
                Text(Money.rupees(f.expensesThisMonth), style: AppText.display.copyWith(color: Colors.white)),
                const SizedBox(height: 4),
                Text('Today ${Money.rupees(f.expensesToday)} · ${f.expenseEntriesToday} entries', style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CapsLabel('By category ($month)'),
                const SizedBox(height: 12),
                for (final c in cats)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Flexible(child: Text(c.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                        Text(Money.rupees(c.amount), style: AppText.num.copyWith(fontSize: 13)),
                      ]),
                      const SizedBox(height: 4),
                      AppProgressBar(fraction: c.amount / maxCat),
                    ]),
                  ),
              ],
            ),
          ),
          const SectionHeader('Expense history'),
          if (history.isEmpty)
            EmptyState(icon: AppIcons.receipt, title: 'No expenses yet', actionLabel: 'Add expense', onAction: () => context.push(Routes.addExpense))
          else
            ListCard(children: [
              for (final x in history)
                ListRow(
                  leading: IconBox(x.category.icon, tone: IconTone.red),
                  title: x.title,
                  subtitle: '${x.category.label} · ${x.method} · ${AppDates.relativeDay(x.date)}',
                  trailing: Text(Money.rupees(x.amount), style: AppText.num.copyWith(fontWeight: FontWeight.w700)),
                ),
            ]),
          const SizedBox(height: 56),
        ],
      ],
    );
  }
}
