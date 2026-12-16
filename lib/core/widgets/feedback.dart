import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../utils/load_status.dart';
import 'app_icons.dart';
import 'buttons.dart';
import 'cards.dart';

/// Inline banner (`.stat`): error, success, info or warning.
enum BannerTone {
  error(AppColors.red50, Color(0xFF7A1C14)),
  success(AppColors.doneBg, AppColors.doneText),
  info(AppColors.blue50, Color(0xFF1E3A8A)),
  warning(AppColors.amber50, Color(0xFF7C2D12));

  const BannerTone(this.bg, this.fg);
  final Color bg;
  final Color fg;
}

/// [text] may mix bold and normal parts; use [StatBanner.simple] for the usual case.
class StatBanner extends StatelessWidget {
  const StatBanner({super.key, required this.tone, required this.icon, required this.text});

  /// Bold lead sentence followed by normal text.
  StatBanner.simple({super.key, required this.tone, required this.icon, String? bold, required String message})
      : text = TextSpan(children: [
          if (bold != null) TextSpan(text: bold, style: const TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(text: bold != null ? ' $message' : message),
        ]);

  final BannerTone tone;
  final String icon;
  final InlineSpan text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(icon, size: 20, color: tone.fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(text, style: TextStyle(fontSize: 12, height: 1.4, color: tone.fg)),
          ),
        ],
      ),
    );
  }
}

/// Dashed empty state (`.sc`).
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.actionLabel, this.onAction});

  final String icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      dashed: true,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          IconBox(icon, tone: IconTone.grey, size: 56, iconSize: 28),
          const SizedBox(height: 10),
          Text(title, textAlign: TextAlign.center, style: AppText.heading),
          if (message != null) ...[
            const SizedBox(height: 10),
            Text(message!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: 10),
            AppButton(label: actionLabel!, onPressed: onAction, small: true, fill: false, kind: ButtonKind.secondary),
          ],
        ],
      ),
    );
  }
}

/// Shimmering placeholder block (`.skel`).
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 12, this.radius = 8, this.circle = false});

  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

/// Slides a lighter band across the block, over and over.
class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = _c.value * 2 - 1; // -1 .. 1
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: widget.circle ? null : BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1 + t, 0),
              end: Alignment(1 + t, 0),
              colors: const [AppColors.track, Color(0xFFF1F4F2), AppColors.track],
              stops: const [0.25, 0.5, 0.75],
            ),
          ),
        );
      },
    );
  }
}

/// Skeleton list rows that keep the layout steady while data loads.
class SkeletonRows extends StatelessWidget {
  const SkeletonRows({super.key, this.count = 4});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: AppCard(
        child: Column(
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              Row(
                children: [
                  const Skeleton(width: 44, height: 44, circle: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FractionallySizedBox(widthFactor: .7 - (i % 3) * .05, child: const Skeleton(height: 12)),
                        const SizedBox(height: 8),
                        FractionallySizedBox(widthFactor: .45, child: const Skeleton(height: 10)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Skeleton(width: 60, height: 14),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Error state with a retry action.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.onRetry,
    this.title = 'Could not load.',
    this.message = 'No internet. Your data is safe. Try again when connected.',
    this.retryLabel = 'Try again',
  });

  final VoidCallback onRetry;
  final String title;
  final String message;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StatBanner.simple(tone: BannerTone.error, icon: AppIcons.alert, bold: title, message: message),
        const SizedBox(height: 12),
        AppButton(label: retryLabel, onPressed: onRetry, kind: ButtonKind.outline, small: true, fill: false),
      ],
    );
  }
}

/// Switches between skeleton, error and content based on [status].
class AsyncSection extends StatelessWidget {
  const AsyncSection({super.key, required this.status, required this.onRetry, required this.builder, this.skeletonRows = 4, this.error});

  final LoadStatus status;
  final VoidCallback onRetry;
  final WidgetBuilder builder;
  final int skeletonRows;

  /// Replaces the default [ErrorState].
  final Widget? error;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case LoadStatus.loading:
        return SkeletonRows(count: skeletonRows);
      case LoadStatus.error:
        return error ?? ErrorState(onRetry: onRetry);
      case LoadStatus.ready:
        return builder(context);
    }
  }
}

/// Dark floating toast (`.toast.ok`) shown through the ScaffoldMessenger.
abstract final class AppToast {
  /// Replaces any visible toast with a new one, optionally with an action button.
  static void show(BuildContext context, String message, {String? actionLabel, VoidCallback? onAction, bool success = true}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 2800),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        backgroundColor: AppColors.ink,
        content: Row(
          children: [
            AppIcon(success ? AppIcons.check : AppIcons.alert, size: 20, color: success ? AppColors.mint : const Color(0xFFFCA5A5)),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
            if (actionLabel != null)
              TextButton(
                onPressed: () {
                  messenger.hideCurrentSnackBar();
                  onAction?.call();
                },
                style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: AppColors.mint),
                child: Text(actionLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
          ],
        ),
      ),
    );
  }

  /// A toast marked with the warning icon.
  static void error(BuildContext context, String message) => show(context, message, success: false);
}

/// Bottom-sheet confirmation dialog (cancel order, save payment, logout...).
/// Resolves to `true` only when the primary action is chosen.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
  String? icon,
  ButtonKind? confirmKind,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    barrierColor: AppColors.scrim,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              IconBox(icon, tone: IconTone.red, size: 52, iconSize: 26, circle: true),
              const SizedBox(height: 12),
            ],
            Text(title, style: AppText.barTitle),
            const SizedBox(height: 12),
            Text(message, style: const TextStyle(color: AppColors.muted, fontSize: 14, height: 1.4)),
            const SizedBox(height: 12),
            AppButton(
              label: confirmLabel,
              kind: confirmKind ?? (destructive ? ButtonKind.danger : ButtonKind.primary),
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
            const SizedBox(height: 12),
            AppButton(label: cancelLabel, kind: ButtonKind.ghost, onPressed: () => Navigator.of(ctx).pop(false)),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

/// Centered success dialog with one primary and optional secondary action.
///
/// Cannot be dismissed by tapping outside, so the user has to choose a button.
Future<void> showSuccessDialog(
  BuildContext context, {
  required String title,
  required InlineSpan message,
  required String primaryLabel,
  required VoidCallback onPrimary,
  String? secondaryLabel,
  VoidCallback? onSecondary,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: AppColors.scrim,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(color: AppColors.doneBg, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const AppIcon(AppIcons.check, size: 32, color: AppColors.forest),
            ),
            const SizedBox(height: 10),
            Text(title, style: AppText.barTitle, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text.rich(message,
                textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 14, height: 1.4)),
            const SizedBox(height: 12),
            AppButton(
              label: primaryLabel,
              onPressed: () {
                Navigator.of(ctx).pop();
                onPrimary();
              },
            ),
            if (secondaryLabel != null) ...[
              const SizedBox(height: 8),
              AppButton(
                label: secondaryLabel,
                kind: ButtonKind.ghost,
                onPressed: () {
                  Navigator.of(ctx).pop();
                  onSecondary?.call();
                },
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Convenience for bold spans inside dialog/banner copy.
TextSpan boldSpan(String text) => TextSpan(text: text, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink));
