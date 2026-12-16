import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/widgets.dart';
import '../../orders/providers/orders_provider.dart';
import '../../workers/providers/workforce_provider.dart';
import '../services/report_export.dart';
import '../services/report_service.dart';
import '../services/xlsx_writer.dart';

/// Daily or monthly view.
enum _Tab {
  daily('Daily'),
  monthly('Monthly');

  const _Tab(this.label);
  final String label;
}

/// Packing figures on screen, with Excel downloads for the day and the month.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  _Tab _tab = _Tab.daily;
  bool _exporting = false;

  /// Builds the Excel file and opens the share sheet.
  Future<void> _export(ReportFile file) async {
    setState(() => _exporting = true);
    try {
      await context.read<ShareFile>()(file.name, XlsxWriter.build(file.sheets));
    } catch (_) {
      if (mounted) AppToast.error(context, 'Could not create the file. Please try again.');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final workforce = context.watch<WorkforceProvider>();
    final ready = orders.isReady && workforce.isReady;
    final monthly = _tab == _Tab.monthly;

    final tasks = orders.todayTasks;
    final days = ReportService.days(orders.dayTotals, orders.today);
    final month = ReportService.month(workforce.onDuty, orders.workerTotals, tasks);
    final stats = [...monthly ? month : ReportService.today(workforce.onDuty, tasks)]..sort((a, b) => b.pct - a.pct);
    final done = monthly ? month.fold(0, (s, w) => s + w.done) : tasks.where((t) => t.item.packed).length;
    final given = monthly ? month.fold(0, (s, w) => s + w.given) : tasks.length;
    final orderCount = monthly ? days.fold(0, (s, d) => s + d.orders) : orders.today.length;

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Reports', showBack: false, large: true),
      bottomBar: ActionBar(children: [
        Expanded(
          child: AppButton(
            label: 'Day Excel',
            icon: AppIcons.download,
            kind: ButtonKind.outline,
            onPressed: ready && !_exporting
                ? () => _export(ReportExport.day(workforce.onDuty, tasks, workforce.nameOf))
                : null,
          ),
        ),
        Expanded(
          child: AppButton(
            label: 'Month Excel',
            icon: AppIcons.download,
            onPressed: ready && !_exporting ? () => _export(ReportExport.month(month, days)) : null,
          ),
        ),
      ]),
      children: [
        SegmentedTabs<_Tab>(
          values: _Tab.values,
          labelOf: (t) => t.label,
          selected: _tab,
          onChanged: (t) => setState(() => _tab = t),
        ),
        Text(monthly ? ReportService.monthPeriod(AppClock.today()) : AppDates.full(AppClock.now()),
            style: AppText.caption.copyWith(fontWeight: FontWeight.w700)),
        if (orders.hasError || workforce.hasError)
          ErrorState(onRetry: () {
            orders.load();
            workforce.load();
          })
        else if (!ready)
          const SkeletonRows()
        else ...[
          Row(
            children: [
              Expanded(child: KpiCard(label: 'Orders', value: Money.format(orderCount), centered: true)),
              const SizedBox(width: 10),
              Expanded(
                child: KpiCard(label: 'Done', value: '${percent(done, given)}%', valueColor: AppColors.green, centered: true),
              ),
              const SizedBox(width: 10),
              Expanded(child: KpiCard(label: 'Tasks', value: '$done/$given', centered: true)),
            ],
          ),
          const SectionHeader('Who packed'),
          for (final s in stats)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: gapped([
                  Row(children: [
                    Expanded(child: Text(s.worker.name, style: AppText.bodyBold)),
                    Text('${s.pct}%', style: AppText.num.copyWith(fontWeight: FontWeight.w700)),
                  ]),
                  AppProgressBar(fraction: s.pct / 100),
                  Text('${s.done} of ${s.given} tasks done · ${Money.format(s.kg)} kg', style: AppText.caption),
                  if (!monthly)
                    for (final t in s.tasks)
                      Row(children: [
                        Expanded(child: Text('${t.item.shortText} · ${t.order.storeName}', style: AppText.small)),
                        const SizedBox(width: 8),
                        t.item.packed
                            ? const StatusBadge('Packed', BadgeTone.done)
                            : const StatusBadge('To pack', BadgeTone.pending),
                      ]),
                ], gap: 8),
              ),
            ),
          if (monthly) ...[
            const SectionHeader('Day by day'),
            ListCard(children: [
              for (final d in days.reversed)
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Row(children: [
                    Expanded(child: Text(AppDates.dayMonth(d.date), style: AppText.bodyBold)),
                    Text('${d.orders} orders', style: AppText.caption),
                    SizedBox(
                      width: 80,
                      child: Text('${Money.format(d.kg)} kg',
                          textAlign: TextAlign.right, style: AppText.num.copyWith(fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ),
            ]),
          ],
        ],
      ],
    );
  }
}
