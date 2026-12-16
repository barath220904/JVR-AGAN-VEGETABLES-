import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../orders/providers/orders_provider.dart';
import '../../orders/widgets/order_widgets.dart';
import '../models/finance_models.dart';
import '../providers/finance_provider.dart';

/// Form for "I gave" or "I got" money with a store. The store and direction can be
/// filled in by the screen that opens it.
class AddMoneyEntryScreen extends StatefulWidget {
  const AddMoneyEntryScreen({super.key, this.storeId, this.gave = false});
  final String? storeId;
  final bool gave;

  @override
  State<AddMoneyEntryScreen> createState() => _AddMoneyEntryScreenState();
}

class _AddMoneyEntryScreenState extends State<AddMoneyEntryScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late bool _gave = widget.gave;
  late String? _storeId = widget.storeId;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Saves the entry and goes back.
  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final finance = context.read<FinanceProvider>();
    final ok = await runGuarded(
      context,
      () => finance.addEntry(MoneyEntry(
        storeId: _storeId!,
        gave: _gave,
        amount: Money.parse(_amount.text),
        at: AppClock.now(),
        note: _note.text.trim(),
      )),
    );
    if (!mounted) return;
    if (!ok) return setState(() => _saving = false);
    AppToast.show(context, 'Entry saved');
    goBack(context, fallback: Routes.finance);
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final orders = context.watch<OrdersProvider>();
    final amount = Money.parse(_amount.text);
    final store = _storeId == null ? null : orders.storeById(_storeId!);

    /// A sentence showing what the balance will be once this is saved.
    String preview() {
      final after = finance.balanceOf(store!.id) + (_gave ? amount : -amount);
      if (after > 0) return 'After this, ${store.name} has to give you ${Money.rupees(after)}.';
      if (after < 0) return 'After this, you have to give ${store.name} ${Money.rupees(-after)}.';
      return 'After this, ${store.name} is fully settled.';
    }

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Add money entry', backFallback: Routes.finance),
      bottomBar: ActionBar(children: [
        Expanded(
          child: AppButton(
              label: 'Cancel', kind: ButtonKind.outline, onPressed: () => goBack(context, fallback: Routes.finance)),
        ),
        Expanded(
          flex: 2,
          child: AppButton(
              label: _saving ? 'Saving...' : 'Save entry',
              onPressed: amount > 0 && store != null && !_saving ? _save : null),
        ),
      ]),
      children: [
        SegmentedTabs<bool>(
          values: const [true, false],
          labelOf: (gave) => gave ? 'I gave money' : 'I got money',
          selected: _gave,
          onChanged: (v) => setState(() => _gave = v),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: gapped([
              LabeledField(
                label: 'Store',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in orders.stores)
                      AppChip(label: s.name, selected: s.id == _storeId, onTap: () => setState(() => _storeId = s.id)),
                  ],
                ),
              ),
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
              AppTextField(label: 'Note (optional)', controller: _note, hint: 'e.g. Cash, UPI'),
            ]),
          ),
        ),
        if (store != null && amount > 0)
          StatBanner.simple(tone: BannerTone.info, icon: AppIcons.alert, message: preview()),
      ],
    );
  }
}
