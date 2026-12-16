import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/router/routes.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../../orders/providers/orders_provider.dart';
import '../../reports/services/report_service.dart';
import '../../workers/providers/workforce_provider.dart';

/// One of the three white tiles in the home header.
class HomeStat {
  const HomeStat({required this.value, required this.label, required this.sub, required this.route});
  final String value;
  final String label;
  final String sub;
  final String route;
}

/// Circular progress with the percentage in the middle (`.donut`).
class Donut extends StatelessWidget {
  const Donut({super.key, required this.pct, required this.size, required this.fontSize});

  final int pct;
  final double size;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _DonutPainter(pct / 100),
        child: Center(
          child: Text('$pct%',
              style: AppText.num.copyWith(fontSize: fontSize, fontWeight: FontWeight.w800, color: AppColors.forest)),
        ),
      ),
    );
  }
}

/// Draws the background ring and the finished part of it.
class _DonutPainter extends CustomPainter {
  _DonutPainter(this.fraction);
  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    // The design draws a 3.8 stroke on a 36 unit circle of radius 15.9155.
    final stroke = size.width * 3.8 / 36;
    final rect = Offset.zero & size;
    final arc = rect.deflate(size.width * (18 - 15.9155) / 36);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = const Color(0xFFDDEDE4);
    canvas.drawOval(arc, paint);
    if (fraction <= 0) return;
    canvas.drawArc(
      arc,
      -math.pi / 2,
      math.pi * 2 * fraction.clamp(0, 1),
      false,
      paint
        ..strokeCap = StrokeCap.round
        ..color = AppColors.emerald,
    );
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.fraction != fraction;
}

/// Green header shared by the three home screens: greeting, bell and three tiles.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.bellLabel,
    required this.onBell,
    required this.showDot,
    required this.left,
    required this.right,
    required this.pct,
    required this.pctRoute,
    this.doneLabel = 'Done',
  });

  final String title;
  final String subtitle;
  final String bellLabel;
  final VoidCallback onBell;
  final bool showDot;
  final HomeStat left;
  final HomeStat right;
  final int pct;
  final String pctRoute;
  final String doneLabel;

  /// Goes to the screen behind a tile.
  void _open(BuildContext context, String route) => context.go(route);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        color: AppColors.forest,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.barTitle.copyWith(color: Colors.white)),
                          Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xD9FFFFFF))),
                        ],
                      ),
                    ),
                    IconBtn(icon: AppIcons.bell, semanticLabel: bellLabel, onGreen: true, showDot: showDot, onPressed: onBell),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _tile(context, left)),
                    const SizedBox(width: 10),
                    _tileBox(
                      width: 140,
                      height: 150,
                      onTap: () => _open(context, pctRoute),
                      children: [
                        Donut(pct: pct, size: 108, fontSize: 26),
                        const SizedBox(height: 4),
                        Text(doneLabel, style: _label),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: _tile(context, right)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const _label = TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted);

  /// A tile with a number and two labels.
  Widget _tile(BuildContext context, HomeStat s) => _tileBox(
        height: 106,
        onTap: () => _open(context, s.route),
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(s.value,
                style: AppText.num.copyWith(fontSize: 28, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
          ),
          Text(s.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: _label),
          Text(s.sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.emerald)),
        ],
      );

  /// The white tappable box behind each tile.
  Widget _tileBox({double? width, required double height, required VoidCallback onTap, required List<Widget> children}) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          width: width,
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
  }
}

/// Header, scrolling body and the optional pinned "New order" button.
class HomeScaffold extends StatelessWidget {
  const HomeScaffold({super.key, required this.header, required this.children, this.bottomBar, this.error});

  final Widget header;
  final List<Widget> children;
  final Widget? bottomBar;

  /// Replaces the default [ErrorState].
  final Widget? error;

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final workforce = context.watch<WorkforceProvider>();
    final failed = orders.hasError || workforce.hasError;
    final loading = orders.isLoading || workforce.isLoading;

    return Scaffold(
      body: Column(
        children: [
          header,
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: gapped([
                if (failed)
                  error ??
                  ErrorState(onRetry: () {
                    orders.load();
                    workforce.load();
                  })
                else if (loading)
                  const SkeletonRows(count: 4)
                else
                  ...children,
              ], gap: 12),
            ),
          ),
        ],
      ),
      bottomNavigationBar: bottomBar,
    );
  }
}

/// Large kilogram figure that starts a task row (`.kg`).
class KgFigure extends StatelessWidget {
  const KgFigure(this.kg, {super.key, this.unit = 'kg'});
  final String kg;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 66,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(kg,
                style: AppText.num.copyWith(fontSize: 22, height: 1, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
          ),
          const SizedBox(height: 2),
          Text(unit, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted)),
        ],
      ),
    );
  }
}

/// Kilograms, vegetable and a detail line, with an optional trailing widget.
class TaskRow extends StatelessWidget {
  const TaskRow({super.key, required this.kg, required this.title, required this.subtitle, this.trailing, this.onTap, this.unit = 'kg'});

  final String kg;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          KgFigure(kg, unit: unit),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.bodyBold),
                Text(subtitle, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

/// "Workers today": one donut per worker, those with the most left first.
class WorkerProgressCard extends StatelessWidget {
  const WorkerProgressCard({super.key, required this.stats, this.extraNote});

  final List<WorkerStat> stats;

  /// Extra text after "x of y tasks done" for a worker id.
  final String? Function(String workerId)? extraNote;

  @override
  Widget build(BuildContext context) {
    final sorted = [...stats]..sort((a, b) {
        final byLeft = b.left.compareTo(a.left);
        return byLeft != 0 ? byLeft : b.given.compareTo(a.given);
      });
    return ListCard(
      children: [
        for (final s in sorted)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Donut(pct: s.pct, size: 50, fontSize: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.worker.name, style: AppText.bodyBold),
                      Text(
                        [
                          '${s.done} of ${s.given} ${s.given == 1 ? 'task' : 'tasks'} done',
                          ?extraNote?.call(s.worker.id),
                        ].join(' · '),
                        style: AppText.caption.copyWith(fontWeight: FontWeight.w400),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (s.given == 0)
                  const StatusBadge('No tasks', BadgeTone.grey)
                else if (s.left == 0)
                  const StatusBadge('Finished', BadgeTone.done)
                else
                  StatusBadge('${s.left} left', BadgeTone.pending),
              ],
            ),
          ),
      ],
    );
  }
}

/// Unpacked items from earlier days, for the owner and manager. Tap one to open its order.
class OverdueTaskList extends StatelessWidget {
  const OverdueTaskList({super.key, required this.tasks});
  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final workforce = context.watch<WorkforceProvider>();
    return ListCard(children: [
      for (final t in tasks)
        TaskRow(
          kg: t.item.kgText,
          title: t.item.vegetable,
          subtitle: '${workforce.nameOf(t.item.workerId) ?? 'No worker'} · ${t.order.storeName}'
              ' · was due ${AppDates.dowDayMonth(t.order.packDate)}',
          trailing: const AppIcon(AppIcons.right, size: 18),
          onTap: () => context.push(Routes.order(t.order.id)),
        ),
    ]);
  }
}
