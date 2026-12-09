import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/app_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../models/settings_models.dart';
import '../providers/settings_provider.dart';

class BusinessProfileScreen extends StatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  State<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _owner = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _gstin = TextEditingController();
  AppLanguage _language = AppLanguage.english;
  bool _filled = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _owner, _phone, _address, _gstin]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(BusinessProfile p) {
    _name.text = p.name;
    _owner.text = p.ownerName;
    _phone.text = p.phone;
    _address.text = p.address;
    _gstin.text = p.gstin;
    _language = p.language;
    _filled = true;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await context.read<SettingsProvider>().saveProfile(BusinessProfile(
            name: _name.text.trim(),
            ownerName: _owner.text.trim(),
            phone: _phone.text.trim(),
            address: _address.text.trim(),
            gstin: _gstin.text.trim().toUpperCase(),
            language: _language,
          ));
      if (mounted) AppToast.show(context, 'Business profile updated');
    } on AppException catch (e) {
      if (mounted) AppToast.error(context, e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    if (!_filled && settings.isReady) _fill(settings.profile);

    return Form(
      key: _form,
      child: AppScaffold(
        appBar: const WhiteAppBar(title: 'Business profile', backFallback: Routes.more),
        bottomBar: ActionBar(children: [
          Expanded(child: AppButton(label: 'Cancel', kind: ButtonKind.outline, onPressed: () => goBack(context, fallback: Routes.more))),
          Expanded(flex: 2, child: AppButton(label: _saving ? 'Saving...' : 'Save changes', onPressed: (_saving || !_filled) ? null : _save)),
        ]),
        children: [
          if (settings.hasError)
            ErrorState(onRetry: settings.load)
          else if (!_filled)
            const SkeletonRows(count: 4)
          else ...[
            AppCard(
              child: Column(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border),
                    ),
                    alignment: Alignment.center,
                    child: Image.asset('assets/images/logo.jpg', width: 84, height: 84, fit: BoxFit.contain, semanticLabel: 'JVR Agan Vegetables logo'),
                  ),
                  const SizedBox(height: 8),
                  Text(_name.text.isEmpty ? settings.profile.name : _name.text, style: AppText.barTitle),
                  const SizedBox(height: 8),
                  AppButton(
                    label: 'Change logo',
                    kind: ButtonKind.secondary,
                    small: true,
                    fill: false,
                    onPressed: () => AppToast.show(context, 'Logo upload will be available once the server is connected.'),
                  ),
                ],
              ),
            ),
            AppCard(
              child: Column(
                children: [
                  AppTextField(label: 'Business name', controller: _name, validator: (v) => Validators.required(v, 'Please enter the business name'), onChanged: (_) => setState(() {})),
                  const SizedBox(height: 14),
                  AppTextField(label: 'Owner name', controller: _owner, validator: (v) => Validators.required(v, 'Please enter the owner name')),
                  const SizedBox(height: 14),
                  AppTextField(label: 'Business phone', controller: _phone, prefixText: '+91', hint: 'Phone number', keyboardType: TextInputType.phone, validator: Validators.optionalPhone),
                  const SizedBox(height: 14),
                  AppTextField(label: 'Market address', controller: _address, maxLines: 3, hint: 'Shop number, market, city'),
                  const SizedBox(height: 14),
                  AppTextField(label: 'GSTIN (optional)', controller: _gstin, hint: '15 character GST number', validator: Validators.gstin),
                ],
              ),
            ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FieldLabel('App language'),
                  const SizedBox(height: 6),
                  SegmentedTabs<AppLanguage>(values: AppLanguage.values, labelOf: (l) => l.label, selected: _language, onChanged: (l) => setState(() => _language = l)),
                  const SizedBox(height: 14),
                  const SummaryRow('Currency', 'Indian Rupee (₹)', bold: true),
                  const SizedBox(height: 14),
                  const SummaryRow('Financial year', 'Apr to Mar', bold: true),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
