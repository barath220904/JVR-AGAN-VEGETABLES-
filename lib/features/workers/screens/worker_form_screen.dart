import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/app_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../models/worker.dart';
import '../providers/workforce_provider.dart';

/// Add a worker, or edit an existing one when [workerId] is given.
class WorkerFormScreen extends StatefulWidget {
  const WorkerFormScreen({super.key, this.workerId});
  final String? workerId;

  @override
  State<WorkerFormScreen> createState() => _WorkerFormScreenState();
}

class _WorkerFormScreenState extends State<WorkerFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  WorkRole _role = WorkRole.loader;
  bool _canLogin = true;
  bool _onDuty = true;
  bool _loaded = false;
  bool _saving = false;
  Worker? _existing;

  bool get _isEdit => widget.workerId != null;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _loadFrom(Worker w) {
    _existing = w;
    _name.text = w.name;
    _phone.text = w.phone;
    _role = w.role;
    _canLogin = w.canLogin;
    _onDuty = w.onDuty;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final base = _existing;
      final worker = Worker(
        id: base?.id ?? '',
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        role: _role,
        canLogin: _canLogin,
        onDuty: _onDuty,
        backOn: base?.backOn,
        managerName: base?.managerName ?? 'Suresh Kumar',
      );
      await context.read<WorkforceProvider>().saveWorker(worker);
      if (!mounted) return;
      AppToast.show(context, 'Worker saved');
      goBack(context, fallback: Routes.workers);
    } on AppException catch (e) {
      if (mounted) AppToast.error(context, e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _remove() async {
    final w = _existing!;
    final provider = context.read<WorkforceProvider>();
    final yes = await showConfirmSheet(
      context,
      icon: AppIcons.alert,
      title: 'Remove ${w.name}?',
      message: 'They will lose app access. Any open tasks today must be given to another worker first.',
      confirmLabel: 'Yes, remove worker',
      cancelLabel: 'Keep worker',
      destructive: true,
    );
    if (!yes || !mounted) return;
    try {
      await provider.removeWorker(w.id);
      if (!mounted) return;
      AppToast.show(context, '${w.name} removed');
      goBack(context, fallback: Routes.workers);
    } on AppException catch (e) {
      if (mounted) AppToast.error(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WorkforceProvider>();
    if (_isEdit && !_loaded && provider.isReady) {
      final w = provider.workerById(widget.workerId);
      if (w != null) _loadFrom(w);
      _loaded = true;
    }
    final missing = _isEdit && provider.isReady && _existing == null;

    return Form(
      key: _form,
      child: AppScaffold(
        appBar: WhiteAppBar(title: _isEdit ? 'Edit worker' : 'Add worker', backFallback: Routes.workers),
        bottomBar: missing
            ? null
            : ActionBar(children: [
                Expanded(child: AppButton(label: 'Cancel', kind: ButtonKind.outline, onPressed: () => goBack(context, fallback: Routes.workers))),
                Expanded(flex: 2, child: AppButton(label: _saving ? 'Saving...' : 'Save worker', onPressed: _saving ? null : _save)),
              ]),
        children: [
          if (_isEdit && provider.isLoading)
            const SkeletonRows(count: 3)
          else if (missing)
            EmptyState(icon: AppIcons.users, title: 'Worker not found', actionLabel: 'Back to workers', onAction: () => goBack(context, fallback: Routes.workers))
          else ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTextField(
                    label: 'Full name',
                    controller: _name,
                    prefixIcon: AppIcons.user,
                    hint: 'Worker name',
                    validator: (v) => Validators.required(v, 'Please enter the worker name'),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Mobile number',
                    controller: _phone,
                    prefixText: '+91',
                    hint: '10 digit number',
                    keyboardType: TextInputType.phone,
                    validator: Validators.phone,
                  ),
                  const SizedBox(height: 14),
                  const FieldLabel('Work role'),
                  const SizedBox(height: 6),
                  ChoiceChips<WorkRole>(values: WorkRole.values, labelOf: (r) => r.label, selected: _role, onChanged: (r) => setState(() => _role = r)),
                  const SizedBox(height: 14),
                  SwitchRow(title: 'Can log in to the app', subtitle: 'Worker sees only assigned tasks', value: _canLogin, onChanged: (v) => setState(() => _canLogin = v)),
                  SwitchRow(title: 'On duty', subtitle: 'Turn off when on leave', value: _onDuty, onChanged: (v) => setState(() => _onDuty = v)),
                ],
              ),
            ),
            if (_isEdit) AppButton(label: 'Remove worker', icon: AppIcons.trash, kind: ButtonKind.dangerOutline, onPressed: _remove),
          ],
        ],
      ),
    );
  }
}
