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
import '../services/finance_calculator.dart';
import '../widgets/finance_widgets.dart';

/// Pay a supplier in full or in part. [supplierId] may be null to pick one.
class PaySupplierScreen extends StatefulWidget {
  const PaySupplierScreen({super.key, this.supplierId});
  final String? supplierId;

  @override
  State<PaySupplierScreen> createState() => _PaySupplierScreenState();
}

class _PaySupplierScreenState extends State<PaySupplierScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  String? _supplierId;
  PayMethod _method = PayMethod.bank;
  DateTime _date = AppClock.today();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _supplierId = widget.supplierId;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  int get _entered => Money.parse(_amount.text);

  void _pick(FinanceProvider f) async {
    final owing = f.supplierAccounts.where((a) => a.hasBalance).toList();
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      barrierColor: AppColors.scrim,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          children: [
            const Text('Choose supplier', style: AppText.heading),
            const SizedBox(height: 8),
            for (final a in owing)
              ListRow(
                onTap: () => Navigator.pop(ctx, a.supplier.id),
                leading: Avatar(Avatar.initialsOf(a.supplier.name), background: AppColors.purple50, foreground: AppColors.purpleText),
                title: '${a.supplier.name}, ${a.supplier.village}',
                subtitle: 'You owe ${Money.rupees(a.balance)}',
              ),
          ],
        ),
      ),
    );
    if (picked != null) {
      setState(() {
        _supplierId = picked;
        _amount.clear();
      });
    }
  }

  Future<void> _save(SupplierAccount account) async {
    final f = context.read<FinanceProvider>();
    final due = account.balance;
    if (f.calc.validatePayment(due, _entered) != null) return;
    setState(() => _saving = true);
    try {
      final paid = _entered;
      await f.paySupplier(
        supplierId: account.supplier.id,
        amount: paid,
        method: _method,
        date: _date,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      );
      if (!mounted) return;
      await showSuccessDialog(
        context,
        title: 'Payment saved',
        message: TextSpan(children: [
          TextSpan(text: '${Money.rupees(paid)} paid to ${account.supplier.name}. You still owe '),
          boldSpan(Money.rupees(f.calc.balanceAfter(due, paid))),
          const TextSpan(text: '.'),
        ]),
        primaryLabel: 'Open ledger',
        onPrimary: () => context.go(Routes.supplierLedger(account.supplier.id)),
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
    final account = _supplierId == null ? null : f.supplierAccount(_supplierId!);
    final back = _supplierId == null ? Routes.payables : Routes.supplierLedger(_supplierId!);

    if (f.isLoading && f.suppliers.isEmpty) {
      return AppScaffold(appBar: WhiteAppBar(title: 'Pay supplier', backFallback: back), children: const [SkeletonRows(count: 3)]);
    }

    final due = account?.balance ?? 0;
    final error = (account == null || _entered == 0) ? null : f.calc.validatePayment(due, _entered, over: 'Amount is more than you owe');
    final valid = account != null && f.calc.validatePayment(due, _entered) == null;

    return AppScaffold(
      appBar: WhiteAppBar(title: 'Pay supplier', backFallback: back),
      bottomBar: ActionBar(children: [
        Expanded(child: AppButton(label: 'Cancel', kind: ButtonKind.outline, onPressed: () => goBack(context, fallback: back))),
        Expanded(
          flex: 2,
          child: AppButton(
            label: _saving ? 'Saving...' : 'Save payment',
            background: AppColors.purpleText,
            foreground: Colors.white,
            onPressed: (valid && !_saving) ? () => _save(account) : null,
          ),
        ),
      ]),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LabeledField(
                label: 'Supplier',
                helper: account == null ? null : 'You owe ${Money.rupees(due)}',
                child: PickerField(
                  icon: AppIcons.search,
                  trailing: AppIcons.down,
                  emphasised: false,
                  text: account == null ? 'Select supplier' : '${account.supplier.name}, ${account.supplier.village}',
                  onTap: () => _pick(f),
                ),
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Amount paying',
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
              Wrap(spacing: 8, runSpacing: 8, children: [
                AppChip(label: 'Full ${Money.rupees(due)}', selected: account != null && _entered == due, onTap: account == null ? () {} : () => setState(() => _amount.text = '$due')),
                AppChip(label: 'Half ${Money.rupees((due / 2).round())}', selected: account != null && _entered == (due / 2).round() && due > 0, onTap: account == null ? () {} : () => setState(() => _amount.text = '${(due / 2).round()}')),
              ]),
              const SizedBox(height: 14),
              BalancePreview(label: 'You will still owe', amount: f.calc.balanceAfter(due, _entered)),
              const SizedBox(height: 14),
              PayMethodPicker(selected: _method, onChanged: (m) => setState(() => _method = m)),
              const SizedBox(height: 14),
              DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
              const SizedBox(height: 14),
              AppTextField(label: 'Note (optional)', controller: _note, hint: 'e.g. Against tomato load of 7 Dec'),
            ],
          ),
        ),
        const StatBanner(
          tone: BannerTone.warning,
          icon: AppIcons.alert,
          text: TextSpan(text: 'Supplier payments are money going out. They are separate from expenses like diesel or wages.'),
        ),
      ],
    );
  }
}
