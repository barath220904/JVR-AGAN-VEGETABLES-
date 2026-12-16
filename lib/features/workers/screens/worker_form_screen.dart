import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../orders/providers/orders_provider.dart';
import '../../orders/widgets/order_widgets.dart';
import '../models/worker.dart';
import '../providers/workforce_provider.dart';

/// Add or edit a team member, change their role, reset their PIN or remove them.
class WorkerFormScreen extends StatefulWidget {
  const WorkerFormScreen({super.key, this.workerId});

  /// Null when adding a new worker.
  final String? workerId;

  @override
  State<WorkerFormScreen> createState() => _WorkerFormScreenState();
}

class _WorkerFormScreenState extends State<WorkerFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  /// The values being edited.
  Worker _draft = const Worker(id: '', name: '', phone: '');
  bool _filled = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  /// Validates and saves.
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final workforce = context.read<WorkforceProvider>();
    final ok = await runGuarded(
        context, () => workforce.save(_draft.copyWith(name: _name.text.trim(), phone: _phone.text.trim())));
    if (!mounted) return;
    if (!ok) return setState(() => _saving = false);
    AppToast.show(context, 'Worker saved');
    goBack(context, fallback: Routes.workers);
  }

  /// Switches between worker and manager after confirming. Someone with unfinished
  /// tasks cannot become a manager.
  Future<void> _changeRole(Worker w) async {
    final toManager = !w.isManager;
    final ok = await showConfirmSheet(
      context,
      title: toManager ? 'Make ${w.name} a manager?' : 'Change ${w.name} back to worker?',
      message: toManager
          ? '${w.name} will be able to create orders, assign workers and see reports. Finance stays with you.'
          : '${w.name} will see only their own tasks.',
      confirmLabel: toManager ? 'Yes, make manager' : 'Yes, change to worker',
      cancelLabel: 'Not now',
    );
    if (!ok || !mounted) return;
    if (toManager) {
      // A manager cannot open the packing screens, so their open tasks would be stuck.
      final open = context.read<OrdersProvider>().tasksOf(w.id).where((t) => !t.item.packed).length;
      if (open > 0) {
        AppToast.show(context, '${w.name} still has $open unpacked ${open == 1 ? 'item' : 'items'}. Give them to another worker first.');
        return;
      }
    }
    final workforce = context.read<WorkforceProvider>();
    final saved = await runGuarded(context, () => workforce.save(w.copyWith(isManager: toManager)));
    if (saved && mounted) setState(() => _draft = _draft.copyWith(isManager: toManager));
  }

  /// Clears the PIN after confirming.
  Future<void> _resetPin(Worker w) async {
    final ok = await showConfirmSheet(
      context,
      title: 'Reset ${w.name}\'s PIN?',
      message: '${w.name} will choose a new PIN the next time they sign in.',
      confirmLabel: 'Yes, reset PIN',
      cancelLabel: 'Not now',
    );
    if (!ok || !mounted) return;
    final workforce = context.read<WorkforceProvider>();
    if (await runGuarded(context, () => workforce.resetPin(w.id)) && mounted) {
      AppToast.show(context, 'PIN cleared. ${w.name} can choose a new one.');
    }
  }

  /// Removes the person after confirming.
  Future<void> _remove(Worker w) async {
    final ok = await showConfirmSheet(
      context,
      title: 'Remove ${w.name}?',
      message: 'Orders still to be packed must be given to another worker first.',
      confirmLabel: 'Yes, remove worker',
      cancelLabel: 'Keep worker',
      destructive: true,
      icon: AppIcons.alert,
    );
    if (!ok || !mounted) return;
    final workforce = context.read<WorkforceProvider>();
    if (await runGuarded(context, () => workforce.remove(w.id)) && mounted) {
      goBack(context, fallback: Routes.workers);
    }
  }

  @override
  Widget build(BuildContext context) {
    final workforce = context.watch<WorkforceProvider>();
    final existing = widget.workerId == null ? null : workforce.byId(widget.workerId);
    final isEdit = widget.workerId != null;
    if (!_filled && existing != null) {
      _draft = existing;
      _name.text = existing.name;
      _phone.text = existing.phone;
      _filled = true;
    }
    final waiting = isEdit && !_filled;

    return Form(
      key: _form,
      child: AppScaffold(
        appBar: WhiteAppBar(title: isEdit ? 'Edit worker' : 'Add worker', backFallback: Routes.workers),
        bottomBar: ActionBar(children: [
          Expanded(
            child: AppButton(
                label: 'Cancel', kind: ButtonKind.outline, onPressed: () => goBack(context, fallback: Routes.workers)),
          ),
          Expanded(
            flex: 2,
            child: AppButton(label: _saving ? 'Saving...' : 'Save worker', onPressed: _saving || waiting ? null : _save),
          ),
        ]),
        children: [
          if (waiting)
            const SkeletonRows(count: 3)
          else ...[
            if (existing != null)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: gapped([
                    Row(children: [
                      const Expanded(child: FieldLabel('App role')),
                      existing.isManager
                          ? const StatusBadge('Manager', BadgeTone.done)
                          : const StatusBadge('Worker', BadgeTone.pending),
                    ]),
                    Text(
                      existing.isManager
                          ? 'Can create orders, assign workers and see reports. Cannot see Finance.'
                          : 'Sees only the tasks given to them.',
                      style: AppText.caption,
                    ),
                    AppButton(
                      label: existing.isManager ? 'Change back to worker' : 'Make manager',
                      kind: ButtonKind.secondary,
                      onPressed: () => _changeRole(existing),
                    ),
                  ], gap: 10),
                ),
              ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: gapped([
                  AppTextField(
                    label: 'Full name',
                    controller: _name,
                    prefixIcon: AppIcons.user,
                    hint: 'Worker name',
                    validator: (v) => Validators.required(v, 'Please enter the name'),
                  ),
                  AppTextField(
                    label: 'Mobile number',
                    controller: _phone,
                    prefixText: '+91',
                    hint: '10 digit number',
                    keyboardType: TextInputType.phone,
                    validator: Validators.phone,
                  ),
                  LabeledField(
                    label: 'Work role',
                    child: ChoiceChips<WorkRole>(
                      values: WorkRole.values,
                      labelOf: (r) => r.label,
                      selected: _draft.role,
                      onChanged: (r) => setState(() => _draft = _draft.copyWith(role: r)),
                    ),
                  ),
                  SwitchRow(
                    title: 'Can log in to the app',
                    subtitle: 'Worker sees only assigned tasks',
                    value: _draft.canLogin,
                    onChanged: (v) => setState(() => _draft = _draft.copyWith(canLogin: v)),
                  ),
                  SwitchRow(
                    title: 'On duty',
                    subtitle: 'Turn off when on leave',
                    value: _draft.onDuty,
                    onChanged: (v) => setState(() => _draft = _draft.copyWith(onDuty: v)),
                  ),
                ]),
              ),
            ),
            if (existing != null && existing.canLogin)
              AppButton(
                label: 'Reset PIN',
                kind: ButtonKind.secondary,
                onPressed: () => _resetPin(existing),
              ),
            if (existing != null)
              AppButton(
                label: 'Remove worker',
                icon: AppIcons.trash,
                kind: ButtonKind.dangerOutline,
                onPressed: () => _remove(existing),
              ),
          ],
        ],
      ),
    );
  }
}
