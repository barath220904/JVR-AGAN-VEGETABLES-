import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/widgets/widgets.dart';
import '../../orders/providers/orders_provider.dart';
import '../../orders/widgets/order_widgets.dart';

/// Asks before marking a task completed, then saves it.
Future<void> confirmCompleted(BuildContext context, Task task) async {
  final tr = Tr.read(context);
  final name = tr.item(task.item.vegetable, task.item.kgText);
  final ok = await showConfirmSheet(
    context,
    title: tr('$name completed?', '$name முடிந்ததா?'),
    message: tr('The owner and manager will see this task as completed.',
        'இந்த வேலை முடிந்ததாக உரிமையாளருக்கும் மேலாளருக்கும் தெரியும்.'),
    confirmLabel: tr('Yes, it is done', 'ஆம், முடிந்தது'),
    cancelLabel: tr('Not yet', 'இன்னும் இல்லை'),
  );
  if (!ok || !context.mounted) return;
  final orders = context.read<OrdersProvider>();
  await runGuarded(context, () => orders.markPacked(task.item.id));
}
