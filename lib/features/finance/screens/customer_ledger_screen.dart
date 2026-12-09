import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/services/access_policy.dart';
import '../providers/finance_provider.dart';
import '../widgets/finance_widgets.dart';

/// One customer's ledger: sales raise the balance, payments reduce it.
class CustomerLedgerScreen extends StatefulWidget {
  const CustomerLedgerScreen({super.key, required this.customerId});
  final String customerId;

  @override
  State<CustomerLedgerScreen> createState() => _CustomerLedgerScreenState();
}

class _CustomerLedgerScreenState extends State<CustomerLedgerScreen> {
  LedgerView _view = LedgerView.full;

  @override
  Widget build(BuildContext context) {
    final f = context.watch<FinanceProvider>();
    final role = context.watch<AuthProvider>().role!;
    final account = f.customerAccount(widget.customerId);

    if (f.isLoading && account == null) {
      return const AppScaffold(appBar: WhiteAppBar(title: 'Customer ledger', backFallback: Routes.receivables), children: [SkeletonRows(count: 4)]);
    }
    if (account == null) {
      return AppScaffold(
        appBar: const WhiteAppBar(title: 'Customer ledger', backFallback: Routes.receivables),
        children: [EmptyState(icon: AppIcons.users, title: 'Customer not found', actionLabel: 'Back', onAction: () => goBack(context, fallback: Routes.receivables))],
      );
    }

    final c = account.customer;
    final lines = f.customerLedger(c.id, paymentsOnly: _view == LedgerView.payments);
    final canRecord = AccessPolicy.canRecordPayments(role) && account.hasBalance;
    final month = AppClock.today();

    return AppScaffold(
      appBar: WhiteAppBar(
        title: 'Customer ledger',
        backFallback: Routes.receivables,
        actions: [IconBtn(icon: AppIcons.phone, size: 20, semanticLabel: 'Call', onPressed: () => AppToast.show(context, 'Calling ${c.phone}'))],
      ),
      onRefresh: f.refresh,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Avatar(Avatar.initialsOf(c.name)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.name, style: AppText.heading),
                    Text('${c.phone}${c.area.isEmpty ? '' : ' · ${c.area}'}', style: AppText.caption),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _Kpi('Balance due', Money.rupees(account.balance), color: account.hasBalance ? AppColors.amberText : AppColors.green)),
                Expanded(child: _Kpi('Total billed (${AppDatesMonth.name(month)})', Money.rupees(account.billedThisMonth))),
              ]),
              if (account.hasBalance) ...[
                const SizedBox(height: 12),
                StatusBadge(account.dueLabel, account.isOverdue ? BadgeTone.cancelled : BadgeTone.pending),
              ] else ...[
                const SizedBox(height: 12),
                const StatusBadge('Settled', BadgeTone.done),
              ],
              if (canRecord) ...[
                const SizedBox(height: 12),
                AppButton(label: 'Record payment', icon: AppIcons.cash, onPressed: () => context.push(Routes.recordPayment(c.id))),
              ],
            ],
          ),
        ),
        SegmentedTabs<LedgerView>(
          values: LedgerView.values,
          labelOf: (v) => v == LedgerView.full ? 'Full ledger' : 'Payments only',
          selected: _view,
          onChanged: (v) => setState(() => _view = v),
        ),
        if (lines.isEmpty)
          const EmptyState(icon: AppIcons.book, title: 'No entries yet', message: 'Sales and payments for this customer appear here.')
        else
          ListCard(children: [for (final l in lines) LedgerRow(line: l, supplier: false)]),
        const Text('Sale increases the balance. Payment reduces it.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: AppText.kpiValue.copyWith(color: color))),
      ],
    );
  }
}

/// Month names for ledger captions.
abstract final class AppDatesMonth {
  static const _names = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static String name(DateTime d) => _names[d.month - 1];
}
