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

/// Compact single-row worker picker. Choosing the selected worker again clears it.
class WorkerDropdown extends StatelessWidget {
  const WorkerDropdown({super.key, required this.workers, required this.selected, required this.onChanged});

  final List<Worker> workers;
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    String? name;
    for (final w in workers) {
      if (w.id == selected) name = w.name;
    }
    return PopupMenuButton<String>(
      tooltip: 'Choose worker',
      position: PopupMenuPosition.under,
      onSelected: (id) => onChanged(id == selected ? null : id),
      itemBuilder: (_) => [
        for (final w in workers)
          CheckedPopupMenuItem<String>(value: w.id, checked: w.id == selected, child: Text(w.name)),
      ],
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFC9D6CE), width: 1.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                name ?? 'Worker',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w600, color: name == null ? Colors.grey : Colors.black87),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded),
          ],
        ),
      ),
    );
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
