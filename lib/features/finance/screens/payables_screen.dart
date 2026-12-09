import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/services/access_policy.dart';
import '../providers/finance_provider.dart';
import '../services/finance_calculator.dart';

/// Suppliers the business owes. Payables are separate from customer receivables.
class PayablesScreen extends StatefulWidget {
  const PayablesScreen({super.key});

  @override
  State<PayablesScreen> createState() => _PayablesScreenState();
}

class _PayablesScreenState extends State<PayablesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final f = context.watch<FinanceProvider>();
    final role = context.watch<AuthProvider>().role!;
    final q = _query.trim().toLowerCase();
    final list = f.supplierAccounts
        .where((a) => q.isEmpty || a.supplier.name.toLowerCase().contains(q) || a.supplier.village.toLowerCase().contains(q))
        .toList();

    return AppScaffold(
      appBar: WhiteAppBar(
        title: 'Supplier payables',
        backFallback: Routes.finance,
        actions: [
          if (AccessPolicy.canRecordPayments(role))
            IconBtn(icon: AppIcons.plus, semanticLabel: 'Pay supplier', onPressed: () => context.push(Routes.paySupplierAny)),
        ],
      ),
      onRefresh: f.refresh,
      children: [
        if (f.hasError)
          ErrorState(onRetry: f.load)
        else if (f.isLoading)
          const SkeletonRows(count: 5)
        else ...[
          HeroCard(
            color: AppColors.purpleDeep,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('You owe suppliers', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xE6FFFFFF))),
                Text(Money.rupees(f.totalPayable), style: AppText.display.copyWith(color: Colors.white)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${f.suppliersToPay} suppliers', style: const TextStyle(fontSize: 13)),
                    StatusBadge('Paid today ${Money.rupees(f.supplierPaidToday)}', BadgeTone.pending,
                        background: const Color(0x2EFFFFFF), foreground: Colors.white),
                  ],
                ),
              ],
            ),
          ),
          AppSearchField(hint: 'Search supplier or village', onChanged: (v) => setState(() => _query = v)),
          if (list.isEmpty)
            const EmptyState(icon: AppIcons.store, title: 'No suppliers found', message: 'Try a different name or village.')
          else
            ListCard(children: [for (final a in list) _SupplierRow(a)]),
        ],
      ],
    );
  }
}

class _SupplierRow extends StatelessWidget {
  const _SupplierRow(this.account);
  final SupplierAccount account;

  @override
  Widget build(BuildContext context) {
    final s = account.supplier;
    final last = account.lastPayment;
    final sub = (last != null && AppDates.daysFromToday(last.date) == 0)
        ? '${s.village} · Paid ${Money.rupees(last.amount)} today'
        : '${s.village}${s.products.isEmpty ? '' : ' · ${s.products}'}';
    return ListRow(
      onTap: () => context.push(Routes.supplierLedger(s.id)),
      leading: Avatar(Avatar.initialsOf(s.name), background: AppColors.purple50, foreground: AppColors.purpleText),
      title: s.name,
      subtitle: sub,
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(Money.rupees(account.balance), style: AppText.num.copyWith(fontWeight: FontWeight.w700, color: AppColors.purpleText)),
          const SizedBox(height: 2),
          if (account.hasBalance) StatusBadge(account.dueLabel, account.isOverdue ? BadgeTone.cancelled : BadgeTone.pending, small: true) else const StatusBadge('Settled', BadgeTone.done, small: true),
        ],
      ),
    );
  }
}
