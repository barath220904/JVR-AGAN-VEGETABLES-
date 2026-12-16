import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../orders/widgets/order_widgets.dart';
import '../models/finance_models.dart';
import '../providers/finance_provider.dart';

/// Form for recording a business expense.
class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  ExpenseCategory? _category;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Saves the expense, confirms it and returns to Finance.
  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final finance = context.read<FinanceProvider>();
    final amount = Money.parse(_amount.text);
    final ok = await runGuarded(
      context,
      () => finance.addExpense(
          Expense(category: _category!, amount: amount, at: AppClock.now(), note: _note.text.trim())),
    );
    if (!mounted) return;
    if (!ok) return setState(() => _saving = false);
    AppToast.show(context, 'Expense of ${Money.rupees(amount)} saved under ${_category!.label}');
    goBack(context, fallback: Routes.finance);
  }

  @override
  Widget build(BuildContext context) {
    final valid = Money.parse(_amount.text) > 0 && _category != null;

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Add expense', backFallback: Routes.finance),
      bottomBar: ActionBar(children: [
        Expanded(
          child: AppButton(
              label: 'Cancel', kind: ButtonKind.outline, onPressed: () => goBack(context, fallback: Routes.finance)),
        ),
        Expanded(
          flex: 2,
          child: AppButton(label: _saving ? 'Saving...' : 'Save expense', onPressed: valid && !_saving ? _save : null),
        ),
      ]),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: gapped([
              AppTextField(
                label: 'Amount',
                controller: _amount,
                prefixText: '₹',
                hint: '0',
                keyboardType: TextInputType.number,
                inputFormatters: digitsOnly,
                textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink),
                onChanged: (_) => setState(() {}),
              ),
              LabeledField(
                label: 'Spent on',
                child: ChoiceChips<ExpenseCategory?>(
                  values: ExpenseCategory.values,
                  labelOf: (c) => c!.label,
                  selected: _category,
                  onChanged: (c) => setState(() => _category = c),
                ),
              ),
              AppTextField(label: 'Note (optional)', controller: _note, hint: 'e.g. 45 litres'),
            ]),
          ),
        ),
      ],
    );
  }
}
