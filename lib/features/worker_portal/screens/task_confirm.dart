import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/widgets.dart';
import '../../orders/providers/orders_provider.dart';
import '../../orders/widgets/order_widgets.dart';

/// Asks before marking a task completed, then saves it.
Future<void> confirmCompleted(BuildContext context, Task task) async {
  final ok = await showConfirmSheet(
    context,
    title: '${task.item.shortText} completed?',
    message: 'The owner and manager will see this task as completed.',
    confirmLabel: 'Yes, it is done',
    cancelLabel: 'Not yet',
  );
  if (!ok || !context.mounted) return;
  final orders = context.read<OrdersProvider>();
  await runGuarded(context, () => orders.markPacked(task.item.id));
}
