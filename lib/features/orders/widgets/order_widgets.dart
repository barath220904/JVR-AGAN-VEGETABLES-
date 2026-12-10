import 'package:material_ui/material_ui.dart';

import '../../../core/data/app_exception.dart';
import '../../../core/widgets/widgets.dart';
import '../../workers/models/worker.dart';

/// Runs a save and shows the reason when it fails. Returns true on success.
Future<bool> runGuarded(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } on AppException catch (e) {
    if (context.mounted) AppToast.error(context, e.message);
    return false;
  }
}

/// "Who packs it?" chips. Tapping the selected worker again clears the choice.
class WorkerChips extends StatelessWidget {
  const WorkerChips({super.key, required this.workers, required this.selected, required this.onChanged});

  final List<Worker> workers;
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final w in workers)
          AppChip(label: w.name, selected: w.id == selected, onTap: () => onChanged(w.id == selected ? null : w.id)),
      ],
    );
  }
}
