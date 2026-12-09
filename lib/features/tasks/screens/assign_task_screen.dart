import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/app_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/models/order.dart';
import '../../orders/providers/orders_provider.dart';
import '../../workers/models/worker.dart';
import '../../workers/providers/workforce_provider.dart';
import '../models/task.dart';

/// Assign a task for an order to one or more workers.
class AssignTaskScreen extends StatefulWidget {
  const AssignTaskScreen({super.key, this.orderId});
  final String? orderId;

  @override
  State<AssignTaskScreen> createState() => _AssignTaskScreenState();
}

class _AssignTaskScreenState extends State<AssignTaskScreen> {
  final _notes = TextEditingController();
  String? _orderId;
  TaskType _type = TaskType.loading;
  TaskPriority _priority = TaskPriority.normal;
  DateTime? _date;
  TimeOfDay _time = const TimeOfDay(hour: 4, minute: 0);
  final Set<String> _selected = {};
  String? _orderError;
  String? _workersError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _orderId = widget.orderId;
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Order? _currentOrder(List<Order> open) {
    if (_orderId != null) {
      for (final o in open) {
        if (o.id == _orderId) return o;
      }
    }
    return null;
  }

  void _chooseOrder(Order o) {
    setState(() {
      _orderId = o.id;
      _orderError = null;
      _date = DateTime(o.deliveryAt.year, o.deliveryAt.month, o.deliveryAt.day);
      final due = o.deliveryAt.subtract(const Duration(hours: 1));
      _time = TimeOfDay(hour: due.hour, minute: due.minute);
      _selected
        ..clear()
        ..addAll(o.workerIds);
    });
  }

  Future<void> _pickOrder(List<Order> open) async {
    final picked = await showModalBottomSheet<Order>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      barrierColor: AppColors.scrim,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .75),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Align(alignment: Alignment.centerLeft, child: Text('Choose order', style: AppText.barTitle)),
              ),
              Flexible(
                child: ListView(shrinkWrap: true, children: [
                  for (final o in open)
                    ListTile(
                      minTileHeight: 56,
                      title: Text('#${o.id} · ${o.customerName}', style: AppText.bodyBold),
                      subtitle: Text('${AppDates.dowDayMonth(o.deliveryAt)}, ${AppDates.time(o.deliveryAt)} · ${o.itemsSummary}', maxLines: 1, overflow: TextOverflow.ellipsis),
                      selected: o.id == _orderId,
                      selectedTileColor: AppColors.emerald50,
                      onTap: () => Navigator.of(ctx).pop(o),
                    ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) _chooseOrder(picked);
  }

  Future<void> _assign(Order order) async {
    final workforce = context.read<WorkforceProvider>();
    final by = context.read<AuthProvider>().user!.firstName;
    setState(() {
      _orderError = null;
      _workersError = _selected.isEmpty ? 'Choose at least one worker' : null;
    });
    if (_selected.isEmpty) return;

    final yes = await showConfirmSheet(
      context,
      title: 'Assign this task?',
      message: '${_selected.length} worker(s) will get a notification for ${_type.label} on order #${order.id}.',
      confirmLabel: 'Yes, assign',
      cancelLabel: 'Go back',
    );
    if (!yes || !mounted) return;

    final d = _date ?? order.deliveryAt;
    setState(() => _saving = true);
    try {
      await workforce.createTask(NewTaskInput(
        orderId: order.id,
        type: _type,
        priority: _priority,
        dueAt: DateTime(d.year, d.month, d.day, _time.hour, _time.minute),
        workerIds: _selected.toList(),
        instructions: _notes.text.trim(),
        assignedBy: by,
      ));
      if (!mounted) return;
      await context.read<OrdersProvider>().refresh();
      if (!mounted) return;
      AppToast.show(context, 'Task assigned. Workers notified.', actionLabel: 'View', onAction: () => context.go(Routes.tasks));
      goBack(context, fallback: Routes.tasks);
    } on AppException catch (e) {
      if (mounted) AppToast.error(context, e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final workforce = context.watch<WorkforceProvider>();
    final open = orders.orders.where((o) => o.isOpen).toList()..sort((a, b) => a.deliveryAt.compareTo(b.deliveryAt));

    // Preselect: the order from the link, otherwise the first upcoming order with no workers.
    if (_orderId == null && open.isNotEmpty && orders.isReady) {
      final firstNeeding = open.firstWhere((o) => o.workerIds.isEmpty, orElse: () => open.first);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _orderId == null) _chooseOrder(firstNeeding);
      });
    }
    final order = _currentOrder(open);
    final date = _date ?? order?.deliveryAt ?? AppClock.today();
    final workers = workforce.workers;

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Assign task', backFallback: Routes.tasks),
      bottomBar: ActionBar(children: [
        Expanded(child: AppButton(label: 'Cancel', kind: ButtonKind.outline, onPressed: () => goBack(context, fallback: Routes.tasks))),
        Expanded(
          flex: 2,
          child: AppButton(
            label: _saving ? 'Assigning...' : 'Assign task',
            onPressed: _saving
                ? null
                : () {
                    if (order == null) {
                      setState(() => _orderError = 'Choose an order');
                      return;
                    }
                    _assign(order);
                  },
          ),
        ),
      ]),
      children: [
        if (orders.isLoading || workforce.isLoading)
          const SkeletonRows(count: 3)
        else ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LabeledField(
                  label: 'For order',
                  error: _orderError,
                  helper: order == null ? null : 'Delivery ${AppDates.dowDayMonth(order.deliveryAt)}, ${AppDates.time(order.deliveryAt)} · ${order.itemsSummary}',
                  child: PickerField(
                    icon: AppIcons.search,
                    trailing: AppIcons.down,
                    text: order == null ? 'Choose order' : '#${order.id} · ${order.customerName}',
                    onTap: () => _pickOrder(open),
                  ),
                ),
                const SizedBox(height: 14),
                const FieldLabel('Task type'),
                const SizedBox(height: 6),
                ChoiceChips<TaskType>(values: TaskType.values, labelOf: (t) => t.label, selected: _type, onChanged: (t) => setState(() => _type = t)),
                const SizedBox(height: 14),
                const FieldLabel('Priority'),
                const SizedBox(height: 6),
                SegmentedTabs<TaskPriority>(values: TaskPriority.values, labelOf: (p) => p.label, selected: _priority, onChanged: (p) => setState(() => _priority = p)),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: LabeledField(
                        label: 'Date',
                        child: PickerField(
                          emphasised: false,
                          text: AppDates.dowDayMonth(date),
                          onTap: () async {
                            final today = AppClock.today();
                            final picked = await showDatePicker(
                                context: context, initialDate: date.isBefore(today) ? today : date, firstDate: today, lastDate: today.add(const Duration(days: 365)));
                            if (picked != null) setState(() => _date = picked);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: LabeledField(
                        label: 'Time',
                        child: PickerField(
                          emphasised: false,
                          text: AppDates.time(DateTime(2026, 1, 1, _time.hour, _time.minute)),
                          onTap: () async {
                            final picked = await showTimePicker(context: context, initialTime: _time);
                            if (picked != null) setState(() => _time = picked);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [const CapsLabel('Choose workers'), Text('${_selected.length} selected', style: AppText.caption.copyWith(fontWeight: FontWeight.w400))],
                ),
                for (final w in workers) _WorkerPickRow(
                  worker: w,
                  availability: workforce.availability(w),
                  tasksToday: workforce.tasksTodayFor(w),
                  selected: _selected.contains(w.id),
                  onTap: w.onDuty ? () => setState(() {
                        _workersError = null;
                        _selected.contains(w.id) ? _selected.remove(w.id) : _selected.add(w.id);
                      }) : null,
                ),
                if (_workersError != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorText(_workersError!)),
              ],
            ),
          ),
          AppCard(child: AppTextField(label: 'Instructions (optional)', controller: _notes, maxLines: 3, hint: 'e.g. Start loading by 4 AM, tempo at Gate 3')),
        ],
      ],
    );
  }
}

class _WorkerPickRow extends StatelessWidget {
  const _WorkerPickRow({required this.worker, required this.availability, required this.tasksToday, required this.selected, required this.onTap});

  final Worker worker;
  final WorkerAvailability availability;
  final int tasksToday;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final sub = switch (availability) {
      WorkerAvailability.onLeave => '${worker.role.label} · on leave',
      WorkerAvailability.busy => '${worker.role.label} · busy, $tasksToday task${tasksToday == 1 ? '' : 's'} today',
      WorkerAvailability.available => '${worker.role.label} · free',
    };
    return Semantics(
      button: true,
      checked: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Opacity(
            opacity: onTap == null ? .5 : 1,
            child: Row(children: [
              Avatar(Avatar.initialsOf(worker.name), size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(worker.name, style: AppText.bodyBold),
                  Text(sub, style: AppText.caption),
                ]),
              ),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: selected ? AppColors.emerald : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: selected ? AppColors.emerald : AppColors.dashed, width: 2),
                ),
                alignment: Alignment.center,
                child: selected ? const AppIcon(AppIcons.check, size: 16, color: Colors.white) : null,
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
