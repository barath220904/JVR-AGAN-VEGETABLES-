import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../providers/finance_provider.dart';
import '../services/finance_calculator.dart';

enum _Filter { all, overdue, thisWeek }

/// Customers who owe money. Receivables are shown separately from supplier payables.
class ReceivablesScreen extends StatefulWidget {
  const ReceivablesScreen({super.key});

  @override
  State<ReceivablesScreen> createState() => _ReceivablesScreenState();
}

class _ReceivablesScreenState extends State<ReceivablesScreen> {
  _Filter _filter = _Filter.all;
  String _query = '';

  String _label(_Filter f) => switch (f) {
        _Filter.all => 'All',
        _Filter.overdue => 'Overdue',
        _Filter.thisWeek => 'Due this week',
      };

  @override
  Widget build(BuildContext context) {
    final f = context.watch<FinanceProvider>();
    final q = _query.trim().toLowerCase();
    final owing = f.customerAccounts.where((a) => a.hasBalance).toList();
    final list = owing.where((a) {
      final byFilter = switch (_filter) {
        _Filter.all => true,
        _Filter.overdue => a.isOverdue,
        _Filter.thisWeek => a.dueThisWeek,
      };
      return byFilter && (q.isEmpty || a.customer.name.toLowerCase().contains(q));
    }).toList();

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Customer receivables', backFallback: Routes.finance),
      onRefresh: f.refresh,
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
                const Text('Customers owe you', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xE6FFFFFF))),
                Text(Money.rupees(f.totalReceivable), style: AppText.display.copyWith(color: Colors.white)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${f.customersOwing} customers', style: const TextStyle(fontSize: 13)),
                    StatusBadge('Overdue ${Money.rupees(f.overdueReceivable)}', BadgeTone.pending, background: const Color(0xFFFDE68A), foreground: const Color(0xFF78350F)),
                  ],
                ),
              ],
            ),
          ),
          AppSearchField(hint: 'Search customer', onChanged: (v) => setState(() => _query = v)),
          FilterChips<_Filter>(values: _Filter.values, labelOf: _label, selected: _filter, onChanged: (v) => setState(() => _filter = v)),
          if (list.isEmpty)
            EmptyState(
              icon: AppIcons.users,
              title: owing.isEmpty ? 'No pending balances' : 'No customers here',
              message: owing.isEmpty ? 'Every customer has paid in full.' : 'Try a different filter or name.',
            )
          else
            ListCard(children: [for (final a in list) _CustomerRow(a)]),
        ],
      ],
    );
  }
}

class _CustomerRow extends StatelessWidget {
  const _CustomerRow(this.account);
  final CustomerAccount account;

  @override
  Widget build(BuildContext context) {
    final last = account.lastPayment;
    final lastText = last == null
        ? 'No payments yet'
        : 'Last paid ${Money.rupees(last.amount)} ${AppDates.daysFromToday(last.date) == 0 ? 'today' : 'on ${AppDates.dayMonth(last.date)}'}';
    return ListRow(
      onTap: () => context.push(Routes.customerLedger(account.customer.id)),
      leading: Avatar(Avatar.initialsOf(account.customer.name)),
      title: account.customer.name,
      subtitle: lastText,
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(Money.rupees(account.balance), style: AppText.num.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          StatusBadge(account.dueLabel, account.isOverdue ? BadgeTone.cancelled : BadgeTone.pending, small: true),
        ],
      ),
    );
  }
}
