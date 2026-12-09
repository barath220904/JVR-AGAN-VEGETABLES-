import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../models/ledger_entry.dart';
import '../models/money_transaction.dart';

/// Row for a money movement (dashboard "Recent transactions").
class TransactionRow extends StatelessWidget {
  const TransactionRow(this.t, {super.key});
  final MoneyTransaction t;

  @override
  Widget build(BuildContext context) {
    final (icon, tone, label) = transactionStyle(t.kind);
    return ListRow(
      leading: IconBox(icon, tone: tone),
      title: t.who,
      subtitle: '$label · ${t.method} · ${AppDates.time(t.at)}',
      trailing: Text(Money.signed(t.amount, incoming: t.isIncoming),
          style: AppText.num.copyWith(fontWeight: FontWeight.w700, color: t.isIncoming ? AppColors.green : AppColors.red)),
    );
  }
}

/// Icon, tone and label for each transaction kind.
(String, IconTone, String) transactionStyle(TransactionKind k) => switch (k) {
      TransactionKind.collection => (AppIcons.inn, IconTone.green, 'Collection'),
      TransactionKind.supplierPayment => (AppIcons.out, IconTone.purple, 'Supplier payment'),
      TransactionKind.expense => (AppIcons.receipt, IconTone.red, 'Expense'),
    };

/// Tabs shared by the customer and supplier ledgers.
enum LedgerView { full, payments }

/// One ledger line (customer or supplier). Shows the signed amount and running balance.
class LedgerRow extends StatelessWidget {
  const LedgerRow({super.key, required this.line, required this.supplier});
  final LedgerLine line;
  final bool supplier;

  @override
  Widget build(BuildContext context) {
    final e = line.entry;
    final pay = e.isPayment;
    final IconTone tone = supplier ? (pay ? IconTone.purple : IconTone.grey) : (pay ? IconTone.green : IconTone.blue);
    final icon = supplier ? (pay ? AppIcons.out : AppIcons.box) : (pay ? AppIcons.inn : AppIcons.up);
    final detail = pay ? (e.method == null ? e.subtitle : _methodLabel(e.method!, supplier)) : e.subtitle;
    final color = pay ? (supplier ? AppColors.red : AppColors.green) : null;
    return ListRow(
      leading: IconBox(icon, tone: tone),
      title: e.title,
      subtitle: '${AppDates.dayMonth(e.date)} · $detail',
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('${e.delta < 0 ? '−' : '+'}${Money.rupees(e.amount)}',
              style: AppText.num.copyWith(fontWeight: FontWeight.w700, color: color)),
          Text('${supplier ? 'Owed' : 'Bal'} ${Money.rupees(line.balance)}',
              style: AppText.caption.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
        ],
      ),
    );
  }

  String _methodLabel(PayMethod m, bool supplier) => (supplier && m == PayMethod.bank) ? 'Bank transfer' : m.label;
}

/// Beige-grey summary strip ("Balance after this payment").
class BalancePreview extends StatelessWidget {
  const BalancePreview({super.key, required this.label, required this.amount});
  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label, style: const TextStyle(color: AppColors.muted))),
          const SizedBox(width: 8),
          Text(Money.rupees(amount), style: AppText.num.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// Payment method segmented selector shared by payment and expense forms.
class PayMethodPicker extends StatelessWidget {
  const PayMethodPicker({super.key, required this.selected, required this.onChanged});
  final PayMethod selected;
  final ValueChanged<PayMethod> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel('Payment method'),
        const SizedBox(height: 6),
        SegmentedTabs<PayMethod>(values: PayMethod.values, labelOf: (m) => m.label, selected: selected, onChanged: onChanged),
      ],
    );
  }
}

/// Date field that opens the system date picker.
class DateField extends StatelessWidget {
  const DateField({super.key, required this.value, required this.onChanged, this.label = 'Date'});
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: label,
      child: PickerField(
        icon: AppIcons.calendar,
        emphasised: false,
        text: AppDates.full(value),
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: value,
            firstDate: DateTime(value.year - 1),
            lastDate: AppClock.today(),
          );
          if (picked != null) onChanged(picked);
        },
      ),
    );
  }
}
