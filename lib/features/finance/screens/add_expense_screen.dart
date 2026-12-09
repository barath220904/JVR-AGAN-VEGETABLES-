import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/app_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../models/expense.dart';
import '../models/ledger_entry.dart';
import '../providers/finance_provider.dart';
import '../widgets/finance_widgets.dart';

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _amount = TextEditingController();
  final _description = TextEditingController();
  ExpenseCategory _category = ExpenseCategory.fuel;
  PayMethod _method = PayMethod.cash;
  DateTime _date = AppClock.today();
  bool _submitted = false;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  int get _entered => Money.parse(_amount.text);

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (_entered <= 0) return;
    setState(() => _saving = true);
    try {
      final f = context.read<FinanceProvider>();
      final description = _description.text.trim();
      await f.addExpense(
        title: description.isEmpty ? _category.label : description,
        amount: _entered,
        category: _category,
        method: _method,
        date: _date,
      );
      if (!mounted) return;
      final amount = _entered;
      final router = GoRouter.of(context);
      AppToast.show(
        context,
        'Expense of ${Money.rupees(amount)} saved under ${_category.label}',
        actionLabel: 'View',
        onAction: () => router.go(Routes.expenses),
      );
      router.go(Routes.expenses);
    } on AppException catch (e) {
      if (mounted) AppToast.show(context, e.message, success: false);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Add expense', backFallback: Routes.expenses),
      bottomBar: ActionBar(children: [
        Expanded(child: AppButton(label: 'Cancel', kind: ButtonKind.outline, onPressed: () => goBack(context, fallback: Routes.expenses))),
        Expanded(flex: 2, child: AppButton(label: _saving ? 'Saving...' : 'Save expense', onPressed: _saving ? null : _save)),
      ]),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                label: 'Amount',
                controller: _amount,
                prefixText: '₹',
                hint: '0',
                keyboardType: TextInputType.number,
                inputFormatters: digitsOnly,
                textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                errorText: (_submitted && _entered <= 0) ? 'Please enter the amount' : null,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              const FieldLabel('Category'),
              const SizedBox(height: 6),
              ChoiceChips<ExpenseCategory>(
                values: ExpenseCategory.values,
                labelOf: (c) => c.label,
                selected: _category,
                onChanged: (c) => setState(() => _category = c),
              ),
              const SizedBox(height: 14),
              AppTextField(label: 'Description', controller: _description, hint: 'e.g. Diesel for tempo, 45 litres'),
              const SizedBox(height: 14),
              DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
              const SizedBox(height: 14),
              PayMethodPicker(selected: _method, onChanged: (m) => setState(() => _method = m)),
            ],
          ),
        ),
      ],
    );
  }
}
