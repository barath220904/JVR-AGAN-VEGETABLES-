import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';

/// Green brand header with a rounded sheet below, used by the sign-in screen.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.children, this.compact = false});

  final List<Widget> children;

  /// The smaller header of the Create account screen.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final logo = compact ? 60.0 : 84.0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.forest,
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(24, top + (compact ? 12 : 32), 24, compact ? 16 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: logo,
                    height: logo,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    alignment: Alignment.center,
                    child: Image.asset('assets/images/logo.jpg',
                        width: logo - 8, height: logo - 8, fit: BoxFit.contain, semanticLabel: 'JVR Agan Vegetables logo'),
                  ),
                  const SizedBox(height: 16),
                  const Text('JVR Agan\nVegetables',
                      style: TextStyle(
                          fontSize: 28, height: 1.15, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: Colors.white)),
                  const SizedBox(height: 8),
                  const Text('Commission Mandi Management', style: TextStyle(fontSize: 14, color: Color(0xE0FFFFFF))),
                ],
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: ColoredBox(
                  color: AppColors.background,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    children: gapped(children),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Password field with a show/hide eye.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.onSubmitted,
    this.validator = Validators.password,
    this.keyboardType,
    this.action = TextInputAction.done,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback? onSubmitted;
  final String? Function(String?) validator;
  final TextInputType? keyboardType;
  final TextInputAction action;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

/// Keeps whether the text is hidden.
class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      label: widget.label,
      controller: widget.controller,
      prefixIcon: AppIcons.lock,
      obscureText: _hidden,
      validator: widget.validator,
      keyboardType: widget.keyboardType,
      textInputAction: widget.action,
      onSubmitted: (_) => widget.onSubmitted?.call(),
      suffix: IconButton(
        tooltip: _hidden ? 'Show' : 'Hide',
        visualDensity: VisualDensity.compact,
        onPressed: () => setState(() => _hidden = !_hidden),
        icon: AppIcon(AppIcons.eye, size: 20, color: _hidden ? AppColors.muted : AppColors.emerald),
      ),
    );
  }
}
