import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_scaffold.dart';

/// One screen for all roles: the owner's number also asks for the warehouse name.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _warehouse = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _phone, _warehouse, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit(bool owner) async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      name: _name.text.trim(),
      phone: _phone.text,
      password: _password.text,
      warehouse: owner ? _warehouse.text.trim() : null,
    );
    if (ok && mounted) context.go(Routes.home);
  }

  void _back() {
    context.read<AuthProvider>().clearError();
    goBack(context, fallback: Routes.login);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final owner = auth.isOwnerPhone(_phone.text);

    return AuthScaffold(
      compact: true,
      children: [
        AppCard(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: gapped([
                const Text('Create account', style: AppText.title),
                AppTextField(
                  label: 'Your name',
                  controller: _name,
                  prefixIcon: AppIcons.user,
                  hint: 'Your name',
                  validator: (v) => Validators.required(v, 'Please enter your name'),
                  textInputAction: TextInputAction.next,
                ),
                AppTextField(
                  label: 'Mobile number',
                  controller: _phone,
                  prefixText: '+91',
                  hint: '10 digit number',
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    auth.clearError();
                    setState(() {});
                  },
                ),
                if (owner)
                  AppTextField(
                    label: 'Warehouse name',
                    controller: _warehouse,
                    prefixIcon: AppIcons.store,
                    hint: 'e.g. JVR Agan Vegetables',
                    validator: (v) => Validators.required(v, 'Please enter the warehouse name'),
                    textInputAction: TextInputAction.next,
                  ),
                PasswordField(label: 'Set a password', controller: _password, onSubmitted: () => _submit(owner)),
                StatBanner.simple(
                  tone: BannerTone.info,
                  icon: AppIcons.shield,
                  message: owner
                      ? 'This account will be the owner account.'
                      : 'New accounts start as Worker. The owner can make you a Manager.',
                ),
                if (auth.error != null)
                  StatBanner.simple(tone: BannerTone.error, icon: AppIcons.alert, message: auth.error!),
                AppButton(
                  label: auth.isBusy ? 'Creating...' : 'Create account',
                  onPressed: auth.isBusy ? null : () => _submit(owner),
                ),
              ], gap: 12),
            ),
          ),
        ),
        AppButton(label: 'I already have an account', kind: ButtonKind.ghost, onPressed: _back),
      ],
    );
  }
}
