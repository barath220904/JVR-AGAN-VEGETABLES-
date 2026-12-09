import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Colour pairs for status pills (`.bd` classes in the design).
enum BadgeTone {
  pending(AppColors.amber50, AppColors.amberText),
  progress(AppColors.blue50, AppColors.blueText),
  done(AppColors.doneBg, AppColors.doneText),
  cancelled(AppColors.red50, AppColors.redText),
  purple(AppColors.purple50, AppColors.purpleText),
  grey(AppColors.track, AppColors.greyText);

  const BadgeTone(this.bg, this.fg);
  final Color bg;
  final Color fg;
}

/// Rounded status pill. Status is always shown with a label, never colour alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, this.tone, {super.key, this.small = false, this.background, this.foreground});

  final String label;
  final BadgeTone tone;
  final bool small;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: small ? 20 : 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background ?? tone.bg,
        borderRadius: BorderRadius.circular(small ? 10 : 12),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          fontSize: small ? 11 : 12,
          fontWeight: FontWeight.w600,
          color: foreground ?? tone.fg,
        ),
      ),
    );
  }
}

/// Money-type tags (Sale, Collection, Receivable, Payable, Supplier payment, Expense).
enum MoneyTagKind {
  sale(AppColors.blue50, AppColors.blueText),
  collection(AppColors.doneBg, AppColors.doneText),
  receivable(AppColors.amber50, AppColors.amberText),
  payable(AppColors.purple50, AppColors.purpleText),
  expense(AppColors.red50, AppColors.redText),
  supplierPayment(AppColors.teal50, AppColors.tealText);

  const MoneyTagKind(this.bg, this.fg);
  final Color bg;
  final Color fg;
}

class MoneyTag extends StatelessWidget {
  const MoneyTag(this.label, this.kind, {super.key});

  final String label;
  final MoneyTagKind kind;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: kind.bg, borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: kind.fg)),
    );
  }
}
