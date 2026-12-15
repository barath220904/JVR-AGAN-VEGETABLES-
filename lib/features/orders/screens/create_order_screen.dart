import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../reports/services/report_service.dart';
import '../../workers/providers/workforce_provider.dart';
import '../models/order.dart';
import '../providers/orders_provider.dart';
import '../widgets/order_widgets.dart';

class _Line {
  _Line(this.name);
  final String name;
  final kg = TextEditingController();
  String? workerId;

  double get value => double.tryParse(kg.text.trim()) ?? 0;
}

class CreateOrderScreen extends StatefulWidget {
  const CreateOrderScreen({super.key});

  @override
  State<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends State<CreateOrderScreen> {
  static const _vegetables = ['Tomato', 'Onion', 'Potato', 'Carrot', 'Beans', 'Cabbage', 'Brinjal', 'Ladies finger'];

  final _newStore = TextEditingController();
  final _extra = TextEditingController();
  final _lines = <_Line>[];
  String? _store;

  /// Days from today the order has to be packed.
  int _day = 0;
  bool _calendarOpen = false;
  bool _saving = false;

  @override
  void dispose() {
    _newStore.dispose();
    _extra.dispose();
    for (final l in _lines) {
      l.kg.dispose();
    }
    super.dispose();
  }

  String get _storeName => _newStore.text.trim().isNotEmpty ? _newStore.text.trim() : (_store ?? '');

  DateTime _dateAt(int days) {
    final t = AppClock.today();
    return DateTime(t.year, t.month, t.day + days);
  }

  String get _reminder => switch (_day) {
        0 => 'This order is for today.',
        1 => 'This order is for tomorrow. It shows in your reminders now.',
        _ => 'You will be reminded on ${AppDates.dowDayMonth(_dateAt(_day - 1))}, the day before.',
      };

  void _add(String name) {
    if (name.isEmpty || _lines.any((l) => l.name.toLowerCase() == name.toLowerCase())) return;
    setState(() {
      _lines.add(_Line(name));
      _extra.clear();
    });
  }

  void _remove(_Line line) {
    setState(() => _lines.remove(line));
    WidgetsBinding.instance.addPostFrameCallback((_) => line.kg.dispose());
  }

  String? get _warning {
    if (_lines.isEmpty) return 'Tap a vegetable to add it to the order.';
    if (_storeName.isEmpty) return 'Choose the store.';
    if (_lines.any((l) => l.value <= 0)) return 'Enter the kg for every vegetable.';
    if (_lines.any((l) => l.value > 100000)) return 'Quantity cannot be more than 1,00,000 kg.';
    final free = _lines.where((l) => l.workerId == null).length;
    if (free == 0) return null;
    return '$free ${free == 1 ? 'vegetable has' : 'vegetables have'} no worker yet. You can choose later.';
  }

  bool get _blocked => _lines.isEmpty || _storeName.isEmpty || _lines.any((l) => l.value <= 0 || l.value > 100000);

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final orders = context.read<OrdersProvider>();
    Order? saved;
    final ok = await runGuarded(context, () async {
      saved = await orders.createOrder(
        storeName: _storeName,
        packDate: _dateAt(_day),
        items: [for (final l in _lines) NewItem(vegetable: l.name, kg: l.value, workerId: l.workerId)],
      );
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) _showSaved(saved!);
  }

  void _showSaved(Order order) {
    final workforce = context.read<WorkforceProvider>();
    showSuccessDialog(
      context,
      title: 'Order saved for ${order.storeName}',
      message: TextSpan(children: [
        const TextSpan(text: 'Pack for '),
        boldSpan(AppDates.dowDayMonth(order.packDate)),
        TextSpan(text: '. $_reminder'),
        for (final i in order.items)
          TextSpan(text: '\n${i.shortText} · ${workforce.nameOf(i.workerId) ?? 'No worker yet'}'),
      ]),
      primaryLabel: 'Done',
      onPrimary: () => context.go(Routes.home),
      secondaryLabel: 'Edit order',
      onSecondary: () => context.pushReplacement(Routes.order(order.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final workforce = context.watch<WorkforceProvider>();
    final warning = _warning;
    final typed = _newStore.text.trim().isNotEmpty;

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'New order'),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (warning != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: StatBanner.simple(tone: BannerTone.warning, icon: AppIcons.alert, message: warning),
            ),
          ActionBar(children: [
            Expanded(child: AppButton(label: 'Cancel', kind: ButtonKind.outline, onPressed: () => goBack(context))),
            Expanded(
              flex: 2,
              child: AppButton(label: _saving ? 'Saving...' : 'Save order', onPressed: _blocked || _saving ? null : _save),
            ),
          ]),
        ],
      ),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: gapped([
              const CapsLabel('1. Which store?'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in orders.stores)
                    AppChip(
                      label: s.name,
                      selected: !typed && _store == s.name,
                      onTap: () => setState(() {
                        _store = s.name;
                        _newStore.clear();
                      }),
                    ),
                ],
              ),
              AppTextField(controller: _newStore, hint: 'Or type a new store name', onChanged: (_) => setState(() {})),
              const FieldLabel('Pack for'),
              SegmentedTabs<int>(
                values: const [0, 1, 2],
                labelOf: (v) => switch (v) {
                  0 => 'Today',
                  1 => 'Tomorrow',
                  _ => _day > 1 ? AppDates.dowDayMonth(_dateAt(_day)) : 'Pick date',
                },
                selected: _day > 1 ? 2 : _day,
                onChanged: (v) => setState(() {
                  if (v == 2) {
                    _calendarOpen = !_calendarOpen;
                  } else {
                    _day = v;
                    _calendarOpen = false;
                  }
                }),
              ),
              if (_calendarOpen)
                _Calendar(
                  selected: _dateAt(_day),
                  onPick: (d) => setState(() {
                    // The server refuses dates more than a year ahead.
                    if (AppDates.daysFromToday(d) > 365) return;
                    _day = AppDates.daysFromToday(d);
                    _calendarOpen = false;
                  }),
                ),
              if (_day > 1) StatBanner.simple(tone: BannerTone.info, icon: AppIcons.bell, message: _reminder),
            ], gap: 12),
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: gapped([
              const CapsLabel('2. Add vegetables'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final v in _vegetables)
                    AppChip(label: v, selected: _lines.any((l) => l.name == v), onTap: () => _add(v)),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(controller: _extra, hint: 'Other vegetable', onSubmitted: (v) => _add(v.trim())),
                  ),
                  const SizedBox(width: 10),
                  AppButton(
                    label: 'Add',
                    kind: ButtonKind.secondary,
                    small: true,
                    fill: false,
                    onPressed: () => _add(_extra.text.trim()),
                  ),
                ],
              ),
              for (final line in _lines)
                Container(
                  key: ValueKey(line),
                  padding: const EdgeInsets.only(top: 12),
                  decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.border))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: gapped([
                      Row(
                        children: [
                          Expanded(child: Text(line.name, style: AppText.heading)),
                          IconBtn(icon: AppIcons.trash, semanticLabel: 'Remove ${line.name}', size: 18, onPressed: () => _remove(line)),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              controller: line.kg,
                              hint: 'Quantity',
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
                              textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink),
                              suffix: const Text('kg', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.muted)),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: WorkerDropdown(
                              workers: workforce.onDuty,
                              selected: line.workerId,
                              onChanged: (id) => setState(() => line.workerId = id),
                            ),
                          ),
                        ],
                      ),
                    ], gap: 10),
                  ),
                ),
            ], gap: 12),
          ),
        ),
      ],
    );
  }
}

/// Inline month calendar. Days before today cannot be picked.
class _Calendar extends StatefulWidget {
  const _Calendar({required this.selected, required this.onPick});
  final DateTime selected;
  final ValueChanged<DateTime> onPick;

  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  /// Months ahead of the current one.
  int _view = 0;

  @override
  Widget build(BuildContext context) {
    final today = AppClock.today();
    final first = DateTime(today.year, today.month + _view);
    final length = DateTime(first.year, first.month + 1, 0).day;
    final blanks = first.weekday % 7; // The week starts on Sunday.

    Widget cell(int index) {
      if (index < blanks || index >= blanks + length) return const SizedBox(height: 42);
      final d = DateTime(first.year, first.month, index - blanks + 1);
      final past = d.isBefore(today);
      final on = AppDates.sameDay(d, widget.selected);
      return Semantics(
        button: true,
        selected: on,
        enabled: !past,
        label: AppDates.full(d),
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: past ? null : () => widget.onPick(d),
          child: Container(
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: on ? AppColors.forest : null, borderRadius: BorderRadius.circular(10)),
            child: Text('${d.day}',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: on ? Colors.white : (past ? const Color(0xFFA9B5AE) : AppColors.ink))),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border, width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Opacity(
                opacity: _view == 0 ? .35 : 1,
                child: IconBtn(
                  icon: AppIcons.back,
                  semanticLabel: 'Previous month',
                  size: 18,
                  onPressed: _view == 0 ? null : () => setState(() => _view--),
                ),
              ),
              Expanded(child: Text(ReportService.monthName(first), textAlign: TextAlign.center, style: AppText.bodyBold)),
              IconBtn(icon: AppIcons.right, semanticLabel: 'Next month', size: 18, onPressed: () => setState(() => _view++)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final d in const ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'])
                Expanded(
                  child: Text(d,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted)),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var week = 0; week * 7 < blanks + length; week++)
            Row(children: [for (var i = 0; i < 7; i++) Expanded(child: cell(week * 7 + i))]),
        ],
      ),
    );
  }
}
