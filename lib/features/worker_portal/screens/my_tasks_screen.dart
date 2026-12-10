import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/providers/orders_provider.dart';
import 'worker_task_cards.dart';

enum _Tab {
  todo('To do'),
  completed('Completed'),
  upcoming('Upcoming');

  const _Tab(this.label);
  final String label;
}

class MyTasksScreen extends StatefulWidget {
  const MyTasksScreen({super.key});

  @override
  State<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends State<MyTasksScreen> {
  _Tab _tab = _Tab.todo;

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final mine = orders.tasksOf(context.watch<AuthProvider>().user?.workerId);
    final list = mine
        .where((t) => switch (_tab) {
              _Tab.todo => t.order.daysAhead <= 0 && !t.item.packed,
              _Tab.completed => t.item.packed,
              _Tab.upcoming => t.order.daysAhead > 0 && !t.item.packed,
            })
        .toList();

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'My tasks', showBack: false, large: true),
      onRefresh: orders.refresh,
      children: [
        SegmentedTabs<_Tab>(
          values: _Tab.values,
          labelOf: (t) => t.label,
          selected: _tab,
          onChanged: (t) => setState(() => _tab = t),
        ),
        AsyncSection(
          status: orders.status,
          onRetry: orders.load,
          builder: (context) => list.isEmpty
              ? const EmptyState(icon: AppIcons.tasks, title: 'Nothing here', message: 'New tasks will show up here.')
              : _tab == _Tab.todo
                  ? Column(children: gapped([for (final t in list) OpenTaskCard(t)]))
                  : TaskListCard(tasks: list, later: _tab == _Tab.upcoming),
        ),
      ],
    );
  }
}
