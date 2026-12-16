import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_icons.dart';

/// Visual styles: filled for main actions, outline and ghost for secondary ones,
/// danger for actions that cannot be undone.
enum ButtonKind { primary, emerald, secondary, outline, danger, dangerOutline, ghost }

/// The design's `.btn` family. 52 px high (44 px when [small]), 14 px radius.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = ButtonKind.primary,
    this.icon,
    this.small = false,
    this.fill = true,
    this.background,
    this.foreground,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final String? icon;
  final bool small;

  /// Whether the button takes all available width (`.btn.full`).
  final bool fill;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    Color bg;
    Color fg;
    BorderSide side = BorderSide.none;
    switch (kind) {
      case ButtonKind.primary:
        bg = AppColors.forest;
        fg = Colors.white;
      case ButtonKind.emerald:
        bg = AppColors.emerald;
        fg = Colors.white;
      case ButtonKind.secondary:
        bg = AppColors.emerald50;
        fg = AppColors.forest;
      case ButtonKind.outline:
        bg = Colors.white;
        fg = AppColors.forest;
        side = const BorderSide(color: AppColors.forest, width: 1.5);
      case ButtonKind.danger:
        bg = AppColors.red;
        fg = Colors.white;
      case ButtonKind.dangerOutline:
        bg = Colors.white;
        fg = AppColors.red;
        side = const BorderSide(color: AppColors.red, width: 1.5);
      case ButtonKind.ghost:
        bg = Colors.transparent;
        fg = AppColors.muted;
    }
    bg = background ?? bg;
    fg = foreground ?? fg;
    if (disabled) {
      bg = AppColors.track;
      fg = AppColors.placeholder;
      side = BorderSide.none;
    }
    final radius = BorderRadius.circular(small ? 12 : AppTheme.radiusButton);
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[AppIcon(icon!, size: 20, color: fg), const SizedBox(width: 8)],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: small ? 13 : 15, fontWeight: FontWeight.w700, color: fg),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      enabled: !disabled,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(borderRadius: radius, side: side),
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: Container(
            height: small ? 44 : 52,
            width: fill ? double.infinity : null,
            padding: EdgeInsets.symmetric(horizontal: small ? 14 : 20),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// 44x44 rounded icon button used inside app bars (`.ib`).
class IconBtn extends StatelessWidget {
  const IconBtn({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.onGreen = false,
    this.showDot = false,
    this.background,
    this.color,
    this.size = 22,
  });

  final String icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final bool onGreen;
  final bool showDot;
  final Color? background;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bg = background ?? (onGreen ? const Color(0x24FFFFFF) : AppColors.background);
    final fg = color ?? (onGreen ? Colors.white : AppColors.ink);
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AppIcon(icon, size: size, color: fg),
                if (showDot)
                  Positioned(
                    top: 9,
                    right: 10,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B),
                        shape: BoxShape.circle,
                        border: Border.all(color: onGreen ? AppColors.forest : Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Extended floating action button (`.fab`): 56 px pill in emerald.
class AppFab extends StatelessWidget {
  const AppFab({super.key, required this.label, required this.icon, required this.onPressed});

  final String label;
  final String icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.emerald,
      elevation: 6,
      shadowColor: const Color(0x59047857),
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onPressed,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(icon, size: 22, color: Colors.white),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
            ],
          ),
        ),
      ),
    );
  }
}
