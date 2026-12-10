import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/dev_tools.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_scaffold.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController(text: '98765 43210');
  final _password = TextEditingController(text: 'mandi1234');

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(phone: _phone.text, password: _password.text);
    if (ok && mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return AuthScaffold(
      children: [
        AppCard(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: gapped([
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Welcome back', style: AppText.title),
                    SizedBox(height: 2),
                    Text('Sign in with your mobile number.', style: TextStyle(color: AppColors.muted)),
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
                  onChanged: (_) => auth.clearError(),
                ),
                PasswordField(label: 'Password', controller: _password, onSubmitted: _submit),
                if (auth.error != null)
                  StatBanner.simple(
                      tone: BannerTone.error, icon: AppIcons.alert, bold: 'Could not sign in.', message: auth.error!),
                AppButton(label: auth.isBusy ? 'Signing in...' : 'Login', onPressed: auth.isBusy ? null : _submit),
                Center(
                  child: InkWell(
                    onTap: () => AppToast.show(context, 'Ask the owner to reset your password.'),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Text('Forgot password?',
                          style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.emerald)),
                    ),
                  ),
                ),
              ], gap: 16),
            ),
          ),
        ),
        AppButton(
          label: 'New here? Create account',
          kind: ButtonKind.ghost,
          onPressed: () {
            auth.clearError();
            context.push(Routes.register);
          },
        ),
        GestureDetector(
          onLongPress: () {
            final dev = context.read<DevTools>();
            dev.toggleOffline();
            AppToast.show(context, dev.simulateOffline ? 'Developer: network errors ON' : 'Developer: network errors OFF');
          },
          child: const Text('Version 1.0 · Data is backed up daily',
              textAlign: TextAlign.center, style: AppText.caption),
        ),
      ],
    );
  }
}
