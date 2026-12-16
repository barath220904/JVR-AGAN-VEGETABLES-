import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../theme/app_theme.dart';
import 'app_icons.dart';

/// The soft double shadow shared by all cards.
const _cardShadow = [
  BoxShadow(color: Color(0x0F10281C), blurRadius: 2, offset: Offset(0, 1)),
  BoxShadow(color: Color(0x0D10281C), blurRadius: 16, offset: Offset(0, 6)),
];

/// White rounded card (`.card`). Pass [onTap] to make the whole card tappable.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.outlined = false,
    this.dashed = false,
    this.opacity = 1,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool outlined;
  final bool dashed;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppTheme.radiusCard);
    final deco = BoxDecoration(
      color: Colors.white,
      borderRadius: radius,
      boxShadow: outlined || dashed ? null : _cardShadow,
      border: outlined ? Border.all(color: AppColors.border) : null,
    );
    Widget content = Container(
      width: double.infinity,
      padding: padding,
      decoration: deco,
      child: child,
    );
    if (dashed) {
      content = CustomPaint(
        foregroundPainter: _DashedBorder(radius: AppTheme.radiusCard),
        child: content,
      );
    }
    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        child: InkWell(borderRadius: radius, onTap: onTap, child: content),
      );
    }
    return opacity < 1 ? Opacity(opacity: opacity, child: content) : content;
  }
}

/// Paints the dashed outline used by empty states.
class _DashedBorder extends CustomPainter {
  _DashedBorder({required this.radius});
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.dashed
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    for (final m in path.computeMetrics()) {
      double d = 0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Card that holds [ListRow]s separated by hairlines (`.card.t`).
class ListCard extends StatelessWidget {
  const ListCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      items.add(children[i]);
      if (i != children.length - 1) items.add(const Divider(height: 1));
    }
    return AppCard(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), child: Column(children: items));
  }
}

/// One row of a [ListCard] (`.li`): leading, title/subtitle, trailing.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.tint,
    this.titleWidget,
    this.subtitleWidget,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final CrossAxisAlignment crossAxisAlignment;
  final Color? tint;
  final Widget? titleWidget;
  final Widget? subtitleWidget;

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: crossAxisAlignment,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  titleWidget ??
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.bodyBold),
                  ?subtitleWidget,
                  if (subtitle != null) Text(subtitle!, style: AppText.caption),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
    final decorated = tint == null ? row : ColoredBox(color: tint!, child: row);
    if (onTap == null) return decorated;
    return InkWell(onTap: onTap, child: decorated);
  }
}

/// Green hero panel (`.hero`).
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child, this.color = AppColors.forest, this.padding = const EdgeInsets.all(18)});

  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x401E5A3C), blurRadius: 20, offset: Offset(0, 8))],
      ),
      child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white), child: child),
    );
  }
}

/// Tinted square icon holder (`.ic`).
///
/// Background and icon colour pairs for [IconBox].
enum IconTone {
  green(AppColors.emerald50, AppColors.forest),
  blue(AppColors.blue50, AppColors.blueText),
  amber(AppColors.amber50, AppColors.amberText),
  red(AppColors.red50, AppColors.redText),
  purple(AppColors.purple50, AppColors.purpleText),
  grey(AppColors.track, AppColors.greyText);

  const IconTone(this.bg, this.fg);
  final Color bg;
  final Color fg;
}

/// A rounded square, or circle, holding one icon.
class IconBox extends StatelessWidget {
  const IconBox(this.icon, {super.key, this.tone = IconTone.green, this.size = 40, this.iconSize = 20, this.circle = false});

  final String icon;
  final IconTone tone;
  final double size;
  final double iconSize;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tone.bg,
        borderRadius: circle ? null : BorderRadius.circular(size >= 52 ? 16 : 12),
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
      ),
      alignment: Alignment.center,
      child: AppIcon(icon, size: iconSize, color: tone.fg),
    );
  }
}

/// Initials avatar (`.av`).
class Avatar extends StatelessWidget {
  const Avatar(this.initials, {super.key, this.size = 44, this.background = AppColors.emerald100, this.foreground = AppColors.forest});

  final String initials;
  final double size;
  final Color background;
  final Color foreground;

  const Avatar.purple(this.initials, {super.key, this.size = 44})
      : background = AppColors.purple50,
        foreground = AppColors.purpleText;
  const Avatar.grey(this.initials, {super.key, this.size = 44})
      : background = AppColors.track,
        foreground = AppColors.greyText;

  /// Up to two initials for a name, shown inside the avatar.
  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(color: foreground, fontWeight: FontWeight.w700, fontSize: size >= 70 ? 26 : size >= 56 ? 22 : size >= 40 ? 14 : 12),
      ),
    );
  }
}

/// Section header (`.sec`): heading with an optional text action.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(title, style: AppText.heading)),
          if (actionLabel != null)
            InkWell(
              onTap: onAction,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Align(
                  alignment: Alignment.centerRight,
                  widthFactor: 1,
                  child: Text(actionLabel!,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.emerald)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small uppercase label (`.lbl`).
class CapsLabel extends StatelessWidget {
  const CapsLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(), style: AppText.label);
}

/// KPI tile (`.card.kpi`): optional icon + tag on top, label, value.
class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.tone = IconTone.green,
    this.tag,
    this.valueColor,
    this.onTap,
    this.outlined = false,
    this.centered = false,
  });

  final String label;
  final String value;
  final String? icon;
  final IconTone tone;
  final Widget? tag;
  final Color? valueColor;
  final VoidCallback? onTap;
  final bool outlined;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      outlined: outlined,
      padding: EdgeInsets.all(centered ? 12 : 16),
      child: Column(
        crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null)
            Row(children: [
              IconBox(icon!, tone: tone),
              if (tag != null) ...[const SizedBox(width: 10), Flexible(child: tag!)],
            ]),
          if (icon != null) const SizedBox(height: 10),
          Text(label,
              textAlign: centered ? TextAlign.center : TextAlign.start,
              style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: centered ? Alignment.center : Alignment.centerLeft,
            child: Text(value, style: AppText.kpiValue.copyWith(color: valueColor)),
          ),
        ],
      ),
    );
  }
}

/// Thin progress bar (`.pb`).
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({super.key, required this.fraction, this.height = 8, this.onDark = false});

  final double fraction;
  final double height;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Container(
        height: height,
        color: onDark ? const Color(0x40FFFFFF) : AppColors.border,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: fraction.clamp(0.0, 1.0),
          child: Container(
            decoration: BoxDecoration(
              color: onDark ? AppColors.mint : AppColors.emerald,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two-line "label … value" row used in summaries.
class SummaryRow extends StatelessWidget {
  const SummaryRow(this.label, this.value, {super.key, this.valueColor, this.bold = false, this.labelStyle});

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: Text(label, style: labelStyle ?? const TextStyle(color: AppColors.muted))),
        const SizedBox(width: 8),
        Text(value,
            style: AppText.num.copyWith(
                color: valueColor, fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
      ],
    );
  }
}
