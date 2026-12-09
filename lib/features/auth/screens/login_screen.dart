import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/dev_tools.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../models/app_user.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController(text: '98765 43210');
  final _password = TextEditingController(text: 'mandi1234');
  UserRole _role = UserRole.owner;
  bool _hidePassword = true;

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
    final ok = await auth.login(phone: _phone.text, password: _password.text, role: _role);
    if (ok && mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: AppColors.forest,
      body: Column(
        children: [
          _Header(),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  children: gapped([
                    AppCard(
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Welcome back', style: AppText.title),
                            const SizedBox(height: 2),
                            const Text("Sign in to manage today's orders and accounts.",
                                style: TextStyle(color: AppColors.muted)),
                            const SizedBox(height: 16),
                            const FieldLabel('I am a'),
                            const SizedBox(height: 6),
                            SegmentedTabs<UserRole>(
                              values: UserRole.values,
                              labelOf: (r) => r.label,
                              selected: _role,
                              onChanged: (r) {
                                auth.clearError();
                                setState(() => _role = r);
                              },
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'Mobile number',
                              controller: _phone,
                              prefixText: '+91',
                              keyboardType: TextInputType.phone,
                              validator: Validators.phone,
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'Password',
                              controller: _password,
                              prefixIcon: AppIcons.lock,
                              obscureText: _hidePassword,
                              validator: Validators.password,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _submit(),
                              suffix: IconButton(
                                tooltip: _hidePassword ? 'Show password' : 'Hide password',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                                icon: AppIcon(AppIcons.eye, size: 20, color: _hidePassword ? AppColors.muted : AppColors.emerald),
                              ),
                            ),
                            if (auth.error != null) ...[
                              const SizedBox(height: 16),
                              StatBanner.simple(tone: BannerTone.error, icon: AppIcons.alert, bold: 'Could not sign in.', message: auth.error!),
                            ],
                            const SizedBox(height: 16),
                            AppButton(
                              label: auth.isBusy ? 'Signing in...' : 'Login as ${_role.label}',
                              onPressed: auth.isBusy ? null : _submit,
                            ),
                            const SizedBox(height: 16),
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
                          ],
                        ),
                      ),
                    ),
                    StatBanner(
                      tone: BannerTone.info,
                      icon: AppIcons.shield,
                      text: TextSpan(children: [
                        const TextSpan(text: 'New user? Ask the owner to add you under '),
                        const TextSpan(text: 'More › User management', style: TextStyle(fontWeight: FontWeight.w700)),
                        const TextSpan(text: '. Each role sees only what it needs.'),
                      ]),
                    ),
                    GestureDetector(
                      onLongPress: () {
                        final dev = context.read<DevTools>();
                        dev.toggleOffline();
                        AppToast.show(context, dev.simulateOffline ? 'Developer: network errors ON' : 'Developer: network errors OFF');
                      },
                      child: const Text('Version 1.0 · Data is backed up daily',
                          textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.muted)),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      color: AppColors.forest,
      padding: EdgeInsets.fromLTRB(24, top + 32, 24, 44),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: Image.asset('assets/images/logo.jpg', width: 76, height: 76, fit: BoxFit.contain, semanticLabel: 'JVR Agan Vegetables logo'),
          ),
          const SizedBox(height: 16),
          const Text('JVR Agan\nVegetables',
              style: TextStyle(fontSize: 28, height: 1.15, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: Colors.white)),
          const SizedBox(height: 8),
          const Text('Commission Mandi Management', style: TextStyle(fontSize: 14, color: Color(0xE0FFFFFF))),
        ],
      ),
    );
  }
}
