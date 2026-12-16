import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/demo.dart';
import '../../../core/data/dev_tools.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../data/auth_repository.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_scaffold.dart';

/// Sign in. The mobile number is entered first and the server's answer decides what
/// is asked next: owner password, PIN, a new PIN, or joining the team.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

/// What the server told us to ask for after the mobile number.
enum _Step { phone, ownerLogin, memberLogin, setPin, join }

/// Holds the form fields and the current step.
class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  _Step _step = _Step.phone;

  @override
  void dispose() {
    for (final c in [_phone, _name, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Moves to another step with the secret fields emptied.
  void _goTo(_Step step) {
    _password.clear();
    _confirm.clear();
    setState(() => _step = step);
  }

  /// Validates the form and does the action for the current step, then goes Home on success.
  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    bool ok;
    switch (_step) {
      case _Step.phone:
        final status = await auth.checkPhone(_phone.text);
        if (status == null || !mounted) return;
        switch (status) {
          case PhoneStatus.ownerLogin:
            _goTo(_Step.ownerLogin);
          case PhoneStatus.member:
            _goTo(_Step.memberLogin);
          case PhoneStatus.setPin:
            _goTo(_Step.setPin);
          case PhoneStatus.disabled:
            auth.fail('Login is turned off for this number. Ask the owner.');
          case PhoneStatus.unknown:
            _goTo(_Step.join);
        }
        return;
      case _Step.ownerLogin:
      case _Step.memberLogin:
        ok = await auth.login(phone: _phone.text, password: _password.text);
      case _Step.setPin:
        ok = await auth.setPin(phone: _phone.text, pin: _password.text);
      case _Step.join:
        ok = await auth.join(name: _name.text.trim(), phone: _phone.text, pin: _password.text);
    }
    if (ok && mounted) context.go(Routes.home);
  }

  /// Editing the number starts over, because the step belonged to the old number.
  void _phoneChanged() {
    context.read<AuthProvider>().clearError();
    if (_step != _Step.phone) setState(() => _step = _Step.phone);
  }

  @override
  /// Chooses the title, hint and button text for the step.
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final (title, hint, button) = switch (_step) {
      _Step.phone => ('Vanakkam', 'Enter your mobile number to continue.', 'Continue'),
      _Step.ownerLogin => ('Welcome back', 'Enter your password.', 'Login'),
      _Step.memberLogin => ('Welcome back', 'Enter your PIN.', 'Login'),
      _Step.setPin => ('Choose your PIN', 'The owner added you. Choose a 4 to 6 digit PIN.', 'Save PIN and login'),
      _Step.join => ('Join the team', 'New number. Tell us your name and choose a 4 to 6 digit PIN.', 'Join'),
    };
    return AuthScaffold(
      children: [
        AppCard(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: gapped([
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.title),
                    const SizedBox(height: 2),
                    Text(hint, style: const TextStyle(color: AppColors.muted)),
                  ],
                ),
                AppTextField(
                  label: 'Mobile number',
                  controller: _phone,
                  prefixText: '+91',
                  hint: '10 digit number',
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _phoneChanged(),
                ),
                if (_step == _Step.join)
                  AppTextField(
                    label: 'Your name',
                    controller: _name,
                    prefixIcon: AppIcons.user,
                    hint: 'Your name',
                    validator: (v) => Validators.required(v, 'Please enter your name'),
                    textInputAction: TextInputAction.next,
                  ),
                if (_step == _Step.ownerLogin)
                  PasswordField(label: 'Password', controller: _password, onSubmitted: _submit),
                if (_step == _Step.memberLogin || _step == _Step.setPin || _step == _Step.join)
                  PasswordField(
                    label: _step == _Step.memberLogin ? 'PIN' : 'Choose a PIN',
                    controller: _password,
                    validator: Validators.pin,
                    keyboardType: TextInputType.number,
                    action: _step == _Step.memberLogin ? TextInputAction.done : TextInputAction.next,
                    onSubmitted: _step == _Step.memberLogin ? _submit : null,
                  ),
                if (_step == _Step.setPin || _step == _Step.join)
                  PasswordField(
                    label: 'Type the PIN again',
                    controller: _confirm,
                    validator: (v) => v == _password.text ? null : 'The two PINs do not match',
                    keyboardType: TextInputType.number,
                    onSubmitted: _submit,
                  ),
                if (_step == _Step.memberLogin)
                  const Text('Forgot your PIN? Ask the owner to reset it.', style: AppText.caption),
                if (_step == _Step.join)
                  StatBanner.simple(
                    tone: BannerTone.info,
                    icon: AppIcons.shield,
                    message: 'You join as a Worker. The owner can make you a Manager.',
                  ),
                if (auth.error != null)
                  StatBanner.simple(
                      tone: BannerTone.error, icon: AppIcons.alert, bold: 'Could not sign in.', message: auth.error!),
                AppButton(label: auth.isBusy ? 'Please wait...' : button, onPressed: auth.isBusy ? null : _submit),
              ], gap: 16),
            ),
          ),
        ),
        if (kDemo)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: gapped([
                const Text('Demo: sample data, no server', style: AppText.heading),
                const Text('Tap a role to see the app as that person.', style: TextStyle(color: AppColors.muted)),
                Row(children: [
                  for (final d in demoLogins) ...[
                    Expanded(
                      child: AppButton(
                        label: d.role,
                        kind: ButtonKind.secondary,
                        onPressed: auth.isBusy
                            ? null
                            : () async {
                                final ok = await auth.login(phone: d.phone, password: d.secret);
                                if (ok && context.mounted) context.go(Routes.home);
                              },
                      ),
                    ),
                    if (d != demoLogins.last) const SizedBox(width: 8),
                  ],
                ]),
              ], gap: 10),
            ),
          ),
        GestureDetector(
          onLongPress: () {
            final dev = context.read<DevTools>();
            dev.toggleOffline();
            AppToast.show(context, dev.simulateOffline ? 'Developer: network errors ON' : 'Developer: network errors OFF');
          },
          child: const Text('Version 1.0',
              textAlign: TextAlign.center, style: AppText.caption),
        ),
      ],
    );
  }
}
