import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/providers/orders_provider.dart';
import 'worker_task_cards.dart';

/// The three lists, with their English and Tamil labels.
enum _Tab {
  todo('To do', 'செய்ய'),
  completed('Completed', 'முடிந்தவை'),
  upcoming('Upcoming', 'வருபவை');

  const _Tab(this.label, this.tamil);
  final String label;
  final String tamil;
}

/// The worker's tasks: to do, completed and upcoming.
class MyTasksScreen extends StatefulWidget {
  const MyTasksScreen({super.key});

  @override
  State<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends State<MyTasksScreen> {
  _Tab _tab = _Tab.todo;

  @override
  Widget build(BuildContext context) {
    final tr = Tr.of(context);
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
      appBar: WhiteAppBar(title: tr('My tasks', 'என் வேலைகள்'), showBack: false, large: true),
      onRefresh: orders.refresh,
      children: [
        SegmentedTabs<_Tab>(
          values: _Tab.values,
          labelOf: (t) => tr(t.label, t.tamil),
          selected: _tab,
          onChanged: (t) => setState(() => _tab = t),
        ),
        AsyncSection(
          status: orders.status,
          onRetry: orders.load,
          error: tr.error(orders.load),
          builder: (context) => list.isEmpty
              ? EmptyState(
                  icon: AppIcons.tasks,
                  title: tr('Nothing here', 'எதுவும் இல்லை'),
                  message: tr('New tasks will show up here.', 'புதிய வேலைகள் இங்கே காட்டப்படும்.'))
              : _tab == _Tab.todo
                  ? Column(children: gapped([for (final t in list) OpenTaskCard(t)]))
                  : TaskListCard(tasks: list, later: _tab == _Tab.upcoming),
        ),
      ],
    );
  }
}
