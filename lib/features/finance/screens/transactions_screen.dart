import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../models/money_transaction.dart';
import '../providers/finance_provider.dart';
import '../widgets/finance_widgets.dart';

enum _Kind { all, collections, supplier, expenses }

/// Money that actually moved: collections in, supplier payments and expenses out.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  _Kind _kind = _Kind.all;

  String _label(_Kind k) => switch (k) {
        _Kind.all => 'All',
        _Kind.collections => 'Collections',
        _Kind.supplier => 'Supplier payments',
        _Kind.expenses => 'Expenses',
      };

  bool _matches(MoneyTransaction t) => switch (_kind) {
        _Kind.all => true,
        _Kind.collections => t.kind == TransactionKind.collection,
        _Kind.supplier => t.kind == TransactionKind.supplierPayment,
        _Kind.expenses => t.kind == TransactionKind.expense,
      };

  MoneyTagKind _tag(TransactionKind k) => switch (k) {
        TransactionKind.collection => MoneyTagKind.collection,
        TransactionKind.supplierPayment => MoneyTagKind.supplierPayment,
        TransactionKind.expense => MoneyTagKind.expense,
      };

  @override
  Widget build(BuildContext context) {
    final f = context.watch<FinanceProvider>();
    final rows = f.transactions.where(_matches).toList();

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Transactions', backFallback: Routes.finance),
      onRefresh: f.refresh,
      children: [
        if (f.hasError)
          ErrorState(onRetry: f.load)
        else if (f.isLoading)
          const SkeletonRows(count: 6)
        else ...[
          Row(children: [
            Expanded(child: KpiCard(label: 'Money in today', value: Money.rupees(f.moneyInToday), icon: AppIcons.inn, valueColor: AppColors.green, outlined: true)),
            const SizedBox(width: 12),
            Expanded(child: KpiCard(label: 'Money out today', value: Money.rupees(f.moneyOutToday), icon: AppIcons.out, tone: IconTone.red, valueColor: AppColors.red, outlined: true)),
          ]),
          FilterChips<_Kind>(values: _Kind.values, labelOf: _label, selected: _kind, onChanged: (k) => setState(() => _kind = k)),
          if (rows.isEmpty)
            const EmptyState(icon: AppIcons.receipt, title: 'No transactions', message: 'Nothing recorded for this filter yet.')
          else
            ListCard(children: [
              for (final t in rows)
                ListRow(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  leading: IconBox(transactionStyle(t.kind).$1, tone: transactionStyle(t.kind).$2),
                  title: t.who,
                  subtitleWidget: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      MoneyTag(transactionStyle(t.kind).$3, _tag(t.kind)),
                      Text('${t.related} · ${t.method} · ${AppDates.dayTime(t.at)}', style: AppText.caption),
                    ]),
                  ),
                  trailing: Text(Money.signed(t.amount, incoming: t.isIncoming),
                      style: AppText.num.copyWith(fontWeight: FontWeight.w700, color: t.isIncoming ? AppColors.green : AppColors.red)),
                ),
            ]),
          const AppCard(
            dashed: true,
            child: Text('Sales and receivables are not transactions. A transaction is only recorded when money actually moves.',
                style: TextStyle(fontSize: 12, color: AppColors.muted)),
          ),
        ],
      ],
    );
  }
}
