import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/app_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../models/ledger_entry.dart';
import '../providers/finance_provider.dart';
import '../widgets/finance_widgets.dart';

/// Record a (full or partial) customer payment and see the balance update.
class RecordPaymentScreen extends StatefulWidget {
  const RecordPaymentScreen({super.key, required this.customerId});
  final String customerId;

  @override
  State<RecordPaymentScreen> createState() => _RecordPaymentScreenState();
}

class _RecordPaymentScreenState extends State<RecordPaymentScreen> {
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  PayMethod _method = PayMethod.upi;
  DateTime _date = AppClock.today();
  bool _saving = false;
  bool _seeded = false;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  int get _entered => Money.parse(_amount.text);

  void _setAmount(int v) => setState(() => _amount.text = v.toString());

  Future<void> _save(int due, String name) async {
    final f = context.read<FinanceProvider>();
    final error = f.calc.validatePayment(due, _entered);
    if (error != null) return;
    final after = f.calc.balanceAfter(due, _entered);
    final yes = await showConfirmSheet(
      context,
      title: 'Save this payment?',
      message: '${Money.rupees(_entered)} by ${_method.label} from $name. The balance becomes ${Money.rupees(after)}.',
      confirmLabel: 'Yes, save payment',
      cancelLabel: 'Go back',
    );
    if (!yes || !mounted) return;
    setState(() => _saving = true);
    try {
      final paid = _entered;
      await f.recordCustomerPayment(
        customerId: widget.customerId,
        amount: paid,
        method: _method,
        date: _date,
        reference: _reference.text.trim().isEmpty ? null : _reference.text.trim(),
      );
      if (!mounted) return;
      await showSuccessDialog(
        context,
        title: 'Payment saved',
        message: TextSpan(children: [
          TextSpan(text: '${Money.rupees(paid)} recorded. Remaining balance is '),
          boldSpan(Money.rupees(f.calc.balanceAfter(due, paid))),
          const TextSpan(text: '.'),
        ]),
        primaryLabel: 'Open ledger',
        onPrimary: () => context.go(Routes.customerLedger(widget.customerId)),
      );
    } on AppException catch (e) {
      if (mounted) AppToast.show(context, e.message, success: false);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = context.watch<FinanceProvider>();
    final account = f.customerAccount(widget.customerId);
    final back = Routes.customerLedger(widget.customerId);

    if (f.isLoading && account == null) {
      return AppScaffold(appBar: WhiteAppBar(title: 'Record payment', backFallback: back), children: const [SkeletonRows(count: 3)]);
    }
    if (account == null) {
      return AppScaffold(
        appBar: WhiteAppBar(title: 'Record payment', backFallback: Routes.receivables),
        children: [EmptyState(icon: AppIcons.users, title: 'Customer not found', actionLabel: 'Back', onAction: () => goBack(context, fallback: Routes.receivables))],
      );
    }

    final due = account.balance;
    if (!_seeded) {
      _seeded = true;
      _amount.text = (due >= 120000 ? 120000 : due).clamp(0, due).toString();
    }
    final error = _entered == 0 ? null : f.calc.validatePayment(due, _entered);
    final valid = f.calc.validatePayment(due, _entered) == null;
    final half = (due / 2).round();

    return AppScaffold(
      appBar: WhiteAppBar(title: 'Record payment', backFallback: back),
      bottomBar: ActionBar(children: [
        Expanded(child: AppButton(label: 'Cancel', kind: ButtonKind.outline, onPressed: () => goBack(context, fallback: back))),
        Expanded(flex: 2, child: AppButton(label: _saving ? 'Saving...' : 'Save payment', onPressed: (valid && !_saving) ? () => _save(due, account.customer.name) : null)),
      ]),
      children: [
        AppCard(
          child: Row(children: [
            Avatar(Avatar.initialsOf(account.customer.name)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(account.customer.name, style: AppText.bodyBold),
                Text('Balance due', style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ]),
            ),
            Text(Money.rupees(due), style: AppText.num.copyWith(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.amberText)),
          ]),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                label: 'Amount received',
                controller: _amount,
                prefixText: '₹',
                hint: '0',
                keyboardType: TextInputType.number,
                inputFormatters: digitsOnly,
                textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                errorText: error,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 46,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  AppChip(label: 'Full ${Money.rupees(due)}', selected: _entered == due, onTap: () => _setAmount(due)),
                  const SizedBox(width: 8),
                  AppChip(label: 'Half ${Money.rupees(half)}', selected: _entered == half, onTap: () => _setAmount(half)),
                  if (due > 50000) ...[
                    const SizedBox(width: 8),
                    AppChip(label: '₹50,000', selected: _entered == 50000, onTap: () => _setAmount(50000)),
                  ],
                ]),
              ),
              const SizedBox(height: 14),
              BalancePreview(label: 'Balance after this payment', amount: f.calc.balanceAfter(due, _entered)),
              const SizedBox(height: 14),
              PayMethodPicker(selected: _method, onChanged: (m) => setState(() => _method = m)),
              const SizedBox(height: 14),
              DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
              const SizedBox(height: 14),
              AppTextField(label: 'Reference (optional)', controller: _reference, hint: 'UPI ref / cheque no.'),
            ],
          ),
        ),
      ],
    );
  }
}
