import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/services/access_policy.dart';
import '../providers/finance_provider.dart';
import '../widgets/finance_widgets.dart';

/// One supplier's ledger: purchases raise what we owe, payments reduce it.
class SupplierLedgerScreen extends StatefulWidget {
  const SupplierLedgerScreen({super.key, required this.supplierId});
  final String supplierId;

  @override
  State<SupplierLedgerScreen> createState() => _SupplierLedgerScreenState();
}

class _SupplierLedgerScreenState extends State<SupplierLedgerScreen> {
  LedgerView _view = LedgerView.full;

  @override
  Widget build(BuildContext context) {
    final f = context.watch<FinanceProvider>();
    final role = context.watch<AuthProvider>().role!;
    final account = f.supplierAccount(widget.supplierId);

    if (f.isLoading && account == null) {
      return const AppScaffold(appBar: WhiteAppBar(title: 'Supplier ledger', backFallback: Routes.payables), children: [SkeletonRows(count: 4)]);
    }
    if (account == null) {
      return AppScaffold(
        appBar: const WhiteAppBar(title: 'Supplier ledger', backFallback: Routes.payables),
        children: [EmptyState(icon: AppIcons.store, title: 'Supplier not found', actionLabel: 'Back', onAction: () => goBack(context, fallback: Routes.payables))],
      );
    }

    final s = account.supplier;
    final lines = f.supplierLedger(s.id, paymentsOnly: _view == LedgerView.payments);

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Supplier ledger', backFallback: Routes.payables),
      onRefresh: f.refresh,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Avatar(Avatar.initialsOf(s.name), background: AppColors.purple50, foreground: AppColors.purpleText),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.name, style: AppText.heading),
                    Text('${s.village} · ${s.phone}', style: AppText.caption),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _Kpi('You owe', Money.rupees(account.balance), color: AppColors.purpleText)),
                Expanded(child: _Kpi('Bought this month', Money.rupees(account.boughtThisMonth))),
              ]),
              const SizedBox(height: 12),
              if (account.hasBalance)
                StatusBadge(
                  account.isOverdue ? account.dueLabel : 'Next payment due ${account.daysToDue == null ? '' : account.daysToDue == 0 ? 'today' : 'in ${account.daysToDue} days'}'.trim(),
                  account.isOverdue ? BadgeTone.cancelled : BadgeTone.pending,
                )
              else
                const StatusBadge('Settled', BadgeTone.done),
              if (AccessPolicy.canRecordPayments(role) && account.hasBalance) ...[
                const SizedBox(height: 12),
                AppButton(
                  label: 'Pay supplier',
                  icon: AppIcons.out,
                  background: AppColors.purpleText,
                  foreground: Colors.white,
                  onPressed: () => context.push(Routes.paySupplier(s.id)),
                ),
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
          const EmptyState(icon: AppIcons.book, title: 'No entries yet', message: 'Purchases and payments for this supplier appear here.')
        else
          ListCard(children: [for (final l in lines) LedgerRow(line: l, supplier: true)]),
        const Text('Purchase increases what you owe. Payment reduces it.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.muted)),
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
