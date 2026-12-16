import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../theme/app_theme.dart';
import 'app_icons.dart';

/// Labelled text input (`.fld` + `.in`): 50 px, 12 px radius, emerald focus ring.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.label,
    this.controller,
    this.hint,
    this.prefixIcon,
    this.prefixText,
    this.suffix,
    this.keyboardType,
    this.validator,
    this.maxLines = 1,
    this.readOnly = false,
    this.obscureText = false,
    this.onTap,
    this.onChanged,
    this.inputFormatters,
    this.textStyle,
    this.helper,
    this.initialValue,
    this.autovalidate = false,
    this.errorText,
    this.focusNode,
    this.textInputAction,
    this.onSubmitted,
  });

  final String? label;
  final TextEditingController? controller;
  final String? hint;
  final String? prefixIcon;
  final String? prefixText;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;
  final bool readOnly;
  final bool obscureText;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? textStyle;
  final String? helper;
  final String? initialValue;
  final bool autovalidate;
  final String? errorText;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  /// Called when the keyboard's done key is pressed.
  final ValueChanged<String>? onSubmitted;

  /// Border in the given colour, used for the normal, focused and error states.
  OutlineInputBorder _border(Color c, [double w = 1.5]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusInput),
        borderSide: BorderSide(color: c, width: w),
      );

  @override
  Widget build(BuildContext context) {
    final multiline = maxLines > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label!, style: AppText.fieldLabel),
          const SizedBox(height: 6),
        ],
        TextFormField(
          controller: controller,
          initialValue: controller == null ? initialValue : null,
          focusNode: focusNode,
          keyboardType: keyboardType,
          validator: validator,
          maxLines: maxLines,
          minLines: multiline ? 3 : 1,
          readOnly: readOnly,
          obscureText: obscureText,
          onTap: onTap,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          textInputAction: textInputAction,
          inputFormatters: inputFormatters,
          autovalidateMode: autovalidate ? AutovalidateMode.always : AutovalidateMode.onUserInteraction,
          style: textStyle ?? const TextStyle(fontSize: 15, color: AppColors.ink),
          decoration: InputDecoration(
            isDense: false,
            filled: true,
            fillColor: Colors.white,
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.placeholder, fontSize: 15),
            errorText: errorText,
            errorStyle: const TextStyle(color: AppColors.red, fontSize: 12, fontWeight: FontWeight.w600),
            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: multiline ? 12 : 14),
            constraints: multiline ? null : const BoxConstraints(minHeight: 50),
            prefixIcon: (prefixIcon != null || prefixText != null)
                ? Padding(
                    padding: const EdgeInsets.only(left: 14, right: 8),
                    child: prefixIcon != null
                        ? Center(widthFactor: 1, child: AppIcon(prefixIcon!, size: 18, color: AppColors.muted))
                        : Center(
                            widthFactor: 1,
                            child: Text(prefixText!,
                                style: TextStyle(
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.w700,
                                    fontSize: textStyle?.fontSize != null && textStyle!.fontSize! > 18 ? 20 : 15)),
                          ),
                  )
                : null,
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            suffixIcon: suffix != null ? Padding(padding: const EdgeInsets.only(right: 10), child: suffix) : null,
            suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            enabledBorder: _border(AppColors.inputBorder),
            focusedBorder: _border(AppColors.emerald),
            errorBorder: _border(AppColors.red),
            focusedErrorBorder: _border(AppColors.red),
            errorMaxLines: 2,
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 6),
          Text(helper!, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
        ],
      ],
    );
  }
}

/// Search box that matches the design's `.in` with a search icon.
class AppSearchField extends StatelessWidget {
  const AppSearchField({super.key, required this.hint, required this.onChanged, this.controller});

  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: controller,
      hint: hint,
      prefixIcon: AppIcons.search,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
    );
  }
}

/// Field label used above custom controls (`.fld > .lb`).
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: AppText.fieldLabel);
}

/// Labelled wrapper for non-text controls.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child, this.error, this.helper});

  final String label;
  final Widget child;
  final String? error;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        const SizedBox(height: 6),
        child,
        if (error != null) ...[
          const SizedBox(height: 6),
          ErrorText(error!),
        ] else if (helper != null) ...[
          const SizedBox(height: 6),
          Text(helper!, style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
        ],
      ],
    );
  }
}

/// Inline validation message (`.err`).
class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const AppIcon(AppIcons.alert, size: 14, color: AppColors.red),
        const SizedBox(width: 4),
        Flexible(
          child: Text(message,
              style: const TextStyle(fontSize: 12, color: AppColors.red, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

/// Segmented control (`.seg`). Items are 44 px high.
///
/// [values] are the choices, [labelOf] gives each its text, and [onChanged]
/// reports a tap.
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.values,
    required this.labelOf,
    required this.selected,
    required this.onChanged,
    this.onHero = false,
    this.fontSize = 13,
  });

  final List<T> values;
  final String Function(T) labelOf;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool onHero;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: onHero ? const Color(0x24FFFFFF) : AppColors.track,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < values.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(child: _item(values[i])),
          ],
        ],
      ),
    );
  }

  Widget _item(T v) {
    final on = v == selected;
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(v),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: on ? const [BoxShadow(color: Color(0x1F10281C), blurRadius: 3, offset: Offset(0, 1))] : null,
          ),
          child: Text(
            labelOf(v),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: on ? AppColors.forest : (onHero ? Colors.white : AppColors.muted),
            ),
          ),
        ),
      ),
    );
  }
}

/// A single filter chip (`.chip`): 44 px high, 22 px radius.
class AppChip extends StatelessWidget {
  const AppChip({super.key, required this.label, required this.selected, required this.onTap, this.count, this.height = 44});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: selected ? AppColors.forest : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? AppColors.forest : AppColors.border, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.muted)),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Opacity(
                  opacity: .8,
                  child: Text('$count',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.muted)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontally scrolling row of chips used as a filter bar.
///
/// Used to filter lists, with an optional count on each chip.
class FilterChips<T> extends StatelessWidget {
  const FilterChips({
    super.key,
    required this.values,
    required this.labelOf,
    required this.selected,
    required this.onChanged,
    this.countOf,
  });

  final List<T> values;
  final String Function(T) labelOf;
  final T selected;
  final ValueChanged<T> onChanged;
  final int Function(T)? countOf;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: 1),
        itemCount: values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final v = values[i];
          return AppChip(
            label: labelOf(v),
            selected: v == selected,
            count: countOf?.call(v),
            onTap: () => onChanged(v),
          );
        },
      ),
    );
  }
}

/// Wrapping group of chips for single choice (category, role, task type).
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({super.key, required this.values, required this.labelOf, required this.selected, required this.onChanged});

  final List<T> values;
  final String Function(T) labelOf;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final v in values) AppChip(label: labelOf(v), selected: v == selected, onTap: () => onChanged(v)),
      ],
    );
  }
}

/// Toggle switch (`.sw`): 52x32 track.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged, required this.semanticLabel});

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: SizedBox(
          width: 52,
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 52,
              height: 32,
              padding: const EdgeInsets.all(4),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: value ? AppColors.emerald : AppColors.switchOff,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Row with title/subtitle on the left and a switch on the right.
class SwitchRow extends StatelessWidget {
  const SwitchRow({super.key, required this.title, this.subtitle, required this.value, required this.onChanged});

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.bodyBold),
                if (subtitle != null) Text(subtitle!, style: AppText.caption),
              ],
            ),
          ),
          AppSwitch(value: value, onChanged: onChanged, semanticLabel: title),
        ],
      ),
    );
  }
}

/// Tappable field that shows a value and opens a picker (date, dropdown).
class PickerField extends StatelessWidget {
  const PickerField({super.key, required this.text, this.icon, this.onTap, this.trailing, this.emphasised = true});

  final String text;
  final String? icon;
  final VoidCallback? onTap;
  final String? trailing;
  final bool emphasised;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.radiusInput),
      onTap: onTap,
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusInput),
          border: Border.all(color: AppColors.inputBorder, width: 1.5),
        ),
        child: Row(
          children: [
            if (icon != null) ...[AppIcon(icon!, size: 18, color: AppColors.muted), const SizedBox(width: 8)],
            Expanded(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, fontWeight: emphasised ? FontWeight.w700 : FontWeight.w400)),
            ),
            if (trailing != null) AppIcon(trailing!, size: 18, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

/// Formatter that keeps digits only (amount fields).
final digitsOnly = <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly];
