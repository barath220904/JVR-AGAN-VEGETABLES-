import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/app_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../finance/models/party.dart';
import '../../finance/providers/finance_provider.dart';
import '../models/order.dart';
import '../providers/orders_provider.dart';

const _vegetables = [
  'Tomato (Naatu)', 'Tomato', 'Onion', 'Potato', 'Carrot', 'Beans', 'Cabbage', 'Cauliflower', 'Brinjal',
  'Ladies finger', 'Drumstick', 'Coriander', 'Green chilli', 'Beetroot', 'Cucumber', 'Pumpkin',
];
const _units = ['kg', 'bag', 'crate', 'piece'];

/// Editable state for one vegetable line on the form.
class _ItemDraft {
  _ItemDraft();
  String vegetable = '';
  String unit = 'kg';
  final qty = TextEditingController();
  final rate = TextEditingController();

  double get quantity => double.tryParse(qty.text.trim()) ?? 0;
  int get price => Money.parse(rate.text);
  int get amount => (quantity * price).round();

  void dispose() {
    qty.dispose();
    rate.dispose();
  }
}

class CreateOrderScreen extends StatefulWidget {
  const CreateOrderScreen({super.key});

  @override
  State<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends State<CreateOrderScreen> {
  final _form = GlobalKey<FormState>();
  final _customerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _customerFocus = FocusNode();
  final List<_ItemDraft> _items = [_ItemDraft()];

  Customer? _customer;
  bool _newCustomer = false;
  bool _showSuggestions = false;
  String? _customerError;
  String? _itemsError;
  bool _saving = false;
  late DateTime _deliveryAt = DateTime(AppClock.today().year, AppClock.today().month, AppClock.today().day, 6);

  @override
  void initState() {
    super.initState();
    _customerFocus.addListener(() {
      if (_customerFocus.hasFocus) setState(() => _showSuggestions = true);
    });
  }

  @override
  void dispose() {
    _customerCtrl.dispose();
    _phoneCtrl.dispose();
    _locationCtrl.dispose();
    _notesCtrl.dispose();
    _customerFocus.dispose();
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  int get _total => _items.fold(0, (s, i) => s + i.amount);

  void _selectCustomer(Customer c) {
    setState(() {
      _customer = c;
      _newCustomer = false;
      _customerCtrl.text = c.name;
      _phoneCtrl.text = c.phone;
      _locationCtrl.text = c.address;
      _customerError = null;
      _showSuggestions = false;
    });
    _customerFocus.unfocus();
  }

  Future<void> _pickVegetable(_ItemDraft item) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      barrierColor: AppColors.scrim,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Align(alignment: Alignment.centerLeft, child: Text('Choose vegetable', style: AppText.barTitle)),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final v in _vegetables)
                      ListTile(
                        minTileHeight: 48,
                        leading: const AppIcon(AppIcons.leaf, size: 18, color: AppColors.emerald),
                        title: Text(v, style: TextStyle(fontWeight: v == item.vegetable ? FontWeight.w700 : FontWeight.w400)),
                        selected: v == item.vegetable,
                        selectedTileColor: AppColors.emerald50,
                        onTap: () => Navigator.of(ctx).pop(v),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) setState(() => item.vegetable = picked);
  }

  Future<void> _pickDateTime() async {
    final today = AppClock.today();
    final date = await showDatePicker(
      context: context,
      initialDate: _deliveryAt.isBefore(today) ? today : _deliveryAt,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_deliveryAt));
    if (!mounted) return;
    setState(() => _deliveryAt = DateTime(
        date.year, date.month, date.day, time?.hour ?? _deliveryAt.hour, time?.minute ?? _deliveryAt.minute));
  }

  List<OrderItem>? _validItems() {
    final out = <OrderItem>[];
    for (final i in _items) {
      if (i.vegetable.isEmpty || i.quantity <= 0 || i.price <= 0) return null;
      out.add(OrderItem(vegetable: i.vegetable, quantity: i.quantity, unit: i.unit, rate: i.price));
    }
    return out;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final formOk = _form.currentState!.validate();
    String? customerError;
    if (_customer == null && !_newCustomer) customerError = 'Choose a customer or add a new one';
    if (_newCustomer && _customerCtrl.text.trim().isEmpty) customerError = 'Enter the customer name';
    final items = _validItems();
    setState(() {
      _customerError = customerError;
      _itemsError = items == null ? 'Add the vegetable, quantity and price for every item' : null;
    });
    if (!formOk || customerError != null || items == null) return;

    final auth = context.read<AuthProvider>();
    setState(() => _saving = true);
    try {
      final order = await context.read<OrdersProvider>().createOrder(NewOrderInput(
            customerId: _newCustomer ? null : _customer!.id,
            customerName: _customerCtrl.text.trim(),
            customerPhone: _phoneCtrl.text.trim(),
            items: items,
            deliveryAt: _deliveryAt,
            location: _locationCtrl.text.trim(),
            notes: _notesCtrl.text.trim(),
            placedBy: auth.user?.name ?? 'Staff',
            isNewCustomer: _newCustomer,
          ));
      if (!mounted) return;
      await showSuccessDialog(
        context,
        title: 'Order created',
        message: TextSpan(children: [
          TextSpan(text: 'Order #${order.id} for ${order.customerName} is saved for '),
          boldSpan(AppDates.full(order.deliveryAt)),
          const TextSpan(text: '. Managers have been notified.'),
        ]),
        primaryLabel: 'View order',
        onPrimary: () => context.pushReplacement(Routes.order(order.id)),
        secondaryLabel: 'Back to orders',
        onSecondary: () => goBack(context, fallback: Routes.orders),
      );
    } on AppException catch (e) {
      if (mounted) AppToast.error(context, e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customers = context.watch<FinanceProvider>().customers;
    final q = _customerCtrl.text.trim().toLowerCase();
    final matches = customers.where((c) => q.isEmpty || c.name.toLowerCase().contains(q)).take(4).toList();
    final today = AppClock.today();
    final quickDates = [for (final d in [0, 1, 4, 5]) today.add(Duration(days: d))];

    return Form(
      key: _form,
      child: AppScaffold(
        appBar: const WhiteAppBar(title: 'New order', backFallback: Routes.orders),
        bottomBar: ActionBar(children: [
          Expanded(
              child: AppButton(
                  label: 'Cancel', kind: ButtonKind.outline, onPressed: () => goBack(context, fallback: Routes.orders))),
          Expanded(flex: 2, child: AppButton(label: _saving ? 'Saving...' : 'Create order', onPressed: _saving ? null : _save)),
        ]),
        children: [
          _customerCard(matches),
          for (var n = 0; n < _items.length; n++) _itemCard(n),
          AppCard(
            dashed: true,
            onTap: () => setState(() => _items.add(_ItemDraft())),
            child: const Row(children: [
              IconBox(AppIcons.plus),
              SizedBox(width: 12),
              Flexible(child: Text('Add another vegetable', overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.emerald, fontWeight: FontWeight.w700))),
            ]),
          ),
          if (_itemsError != null) ErrorText(_itemsError!),
          _summaryCard(),
          _deliveryCard(quickDates),
        ],
      ),
    );
  }

  Widget _customerCard(List<Customer> matches) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CapsLabel('Customer'),
          const SizedBox(height: 14),
          AppTextField(
            label: 'Customer name',
            controller: _customerCtrl,
            focusNode: _customerFocus,
            hint: 'Search customer',
            prefixIcon: AppIcons.search,
            errorText: _customerError,
            suffix: const AppIcon(AppIcons.down, size: 18, color: AppColors.muted),
            onChanged: (_) => setState(() {
              if (!_newCustomer) _customer = null;
              _showSuggestions = true;
              _customerError = null;
            }),
          ),
          if (_showSuggestions) ...[
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.emerald, width: 1.5),
                boxShadow: const [BoxShadow(color: Color(0x1F10281C), blurRadius: 20, offset: Offset(0, 8))],
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final c in matches)
                    InkWell(
                      onTap: () => _selectCustomer(c),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        color: _customer?.id == c.id ? AppColors.emerald50 : null,
                        child: Row(children: [
                          Avatar(Avatar.initialsOf(c.name), size: 32),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text.rich(TextSpan(children: [
                              TextSpan(text: c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                              TextSpan(text: ' · ${c.area}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                            ])),
                          ),
                        ]),
                      ),
                    ),
                  InkWell(
                    onTap: () {
                      setState(() {
                        _newCustomer = true;
                        _customer = null;
                        _showSuggestions = false;
                        _phoneCtrl.clear();
                        _customerError = null;
                      });
                      _customerFocus.unfocus();
                    },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: const Row(children: [
                        AppIcon(AppIcons.userPlus, size: 18, color: AppColors.emerald),
                        SizedBox(width: 10),
                        Text('Add new customer', style: TextStyle(color: AppColors.emerald, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_newCustomer) ...[
            const SizedBox(height: 8),
            const Align(alignment: Alignment.centerLeft, child: StatusBadge('New customer will be created', BadgeTone.progress)),
          ],
          const SizedBox(height: 14),
          AppTextField(
            label: 'Phone number',
            controller: _phoneCtrl,
            prefixIcon: AppIcons.phone,
            keyboardType: TextInputType.phone,
            validator: Validators.phone,
          ),
        ],
      ),
    );
  }

  Widget _summaryCard() {
    final filled = _items.where((i) => i.vegetable.isNotEmpty && i.amount > 0).toList();
    return AppCard(
      child: Column(
        children: [
          for (final i in filled) ...[
            SummaryRow('${i.vegetable} ${Money.qty(i.quantity)} ${i.unit} × ${Money.rupees(i.price)}', Money.rupees(i.amount)),
            const SizedBox(height: 12),
          ],
          if (filled.isEmpty)
            const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text('Add quantity and price to see the bill.', style: TextStyle(color: AppColors.muted))),
          const Divider(),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total amount', style: AppText.heading),
              Text(Money.rupees(_total), style: AppText.xl.copyWith(color: AppColors.forest)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _deliveryCard(List<DateTime> quickDates) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CapsLabel('Delivery'),
          const SizedBox(height: 14),
          const FieldLabel('Delivery date'),
          const SizedBox(height: 6),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: quickDates.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final d = quickDates[i];
                final label = i == 0 ? 'Today' : i == 1 ? 'Tomorrow' : '${AppDates.dow(d)} ${AppDates.dayMonth(d)}';
                return AppChip(
                  label: label,
                  selected: AppDates.sameDay(d, _deliveryAt),
                  onTap: () => setState(
                      () => _deliveryAt = DateTime(d.year, d.month, d.day, _deliveryAt.hour, _deliveryAt.minute)),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          PickerField(
            icon: AppIcons.calendar,
            text: '${AppDates.full(_deliveryAt)} · ${AppDates.time(_deliveryAt)}',
            onTap: _pickDateTime,
          ),
          const SizedBox(height: 6),
          Text('Future orders are saved and shown under Upcoming orders.',
              style: AppText.caption.copyWith(fontWeight: FontWeight.w400)),
          const SizedBox(height: 14),
          AppTextField(
            label: 'Delivery location',
            controller: _locationCtrl,
            prefixIcon: AppIcons.pin,
            validator: (v) => Validators.required(v, 'Enter the delivery location'),
          ),
          const SizedBox(height: 14),
          AppTextField(
              label: 'Notes (optional)',
              controller: _notesCtrl,
              maxLines: 3,
              hint: 'e.g. Deliver before 6 AM, wash tomatoes'),
        ],
      ),
    );
  }

  Widget _itemCard(int n) {
    final item = _items[n];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CapsLabel('Item ${n + 1}'),
              Row(children: [
                Text(item.amount > 0 ? Money.rupees(item.amount) : '',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                if (_items.length > 1)
                  IconButton(
                    tooltip: 'Remove item',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _items.removeAt(n).dispose()),
                    icon: const AppIcon(AppIcons.trash, size: 18, color: AppColors.red),
                  ),
              ]),
            ],
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: 'Vegetable',
            child: PickerField(
              icon: AppIcons.leaf,
              trailing: AppIcons.down,
              emphasised: item.vegetable.isNotEmpty,
              text: item.vegetable.isEmpty ? 'Choose vegetable' : item.vegetable,
              onTap: () => _pickVegetable(item),
            ),
          ),
          const SizedBox(height: 14),
          const FieldLabel('Unit'),
          const SizedBox(height: 6),
          SegmentedTabs<String>(
              values: _units, labelOf: (u) => u, selected: item.unit, onChanged: (u) => setState(() => item.unit = u)),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextField(
                  label: 'Quantity',
                  controller: item.qty,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  suffix: Text(item.unit, style: const TextStyle(color: AppColors.muted)),
                  validator: (v) => Validators.positiveNumber(v, 'Enter quantity'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  label: 'Price per ${item.unit}',
                  controller: item.rate,
                  prefixText: '₹',
                  keyboardType: TextInputType.number,
                  inputFormatters: digitsOnly,
                  validator: (v) => Validators.positiveNumber(v, 'Enter price'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
