import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/auth/models/app_user.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../utils/date_format.dart';
import '../widgets/widgets.dart';
import 'language_provider.dart';

/// Picks English or Tamil text. Tamil is used only for a worker who turned it on.
class Tr {
  const Tr(this.tamil);

  /// For `build` methods: rebuilds when the choice changes.
  factory Tr.of(BuildContext context) => Tr._from(context.watch<AuthProvider>(), context.watch<LanguageProvider>());

  /// For callbacks such as dialogs.
  factory Tr.read(BuildContext context) => Tr._from(context.read<AuthProvider>(), context.read<LanguageProvider>());

  factory Tr._from(AuthProvider auth, LanguageProvider language) {
    final user = auth.user;
    return Tr(user != null && user.role == UserRole.worker && language.isTamil(user.phone));
  }

  /// True when Tamil should be shown.
  final bool tamil;

  /// Lets an instance be used like a function: tr('Home', 'முகப்பு').
  String call(String english, String inTamil) => tamil ? inTamil : english;

  /// Vegetables offered on the new order screen. Any other name is shown as typed.
  static const _vegetables = {
    'Tomato': 'தக்காளி',
    'Onion': 'வெங்காயம்',
    'Potato': 'உருளைக்கிழங்கு',
    'Carrot': 'கேரட்',
    'Beans': 'பீன்ஸ்',
    'Cabbage': 'முட்டைக்கோஸ்',
    'Brinjal': 'கத்தரிக்காய்',
    'Ladies finger': 'வெண்டைக்காய்',
  };

  static const _dow = ['திங்கள்', 'செவ்வாய்', 'புதன்', 'வியாழன்', 'வெள்ளி', 'சனி', 'ஞாயிறு'];
  static const _mon = ['ஜன', 'பிப்', 'மார்', 'ஏப்', 'மே', 'ஜூன்', 'ஜூலை', 'ஆக', 'செப்', 'அக்', 'நவ', 'டிச'];

  /// The unit of weight.
  String get kg => call('kg', 'கிலோ');

  /// Translated vegetable name.
  String vegetable(String name) => tamil ? _vegetables[name] ?? name : name;

  /// `Tomato 100 kg`
  String item(String name, String quantity) => '${vegetable(name)} $quantity $kg';

  /// `8 Dec` or `8 டிச`.
  String dayMonth(DateTime d) => tamil ? '${d.day} ${_mon[d.month - 1]}' : AppDates.dayMonth(d);

  /// Weekday, day and month.
  String dowDayMonth(DateTime d) => tamil ? '${_dow[d.weekday - 1]}, ${dayMonth(d)}' : AppDates.dowDayMonth(d);

  /// Weekday, day, month and year.
  String full(DateTime d) => '${dowDayMonth(d)} ${d.year}';

  /// Day and time, saying "today" when it is today.
  String dayTime(DateTime d) => tamil
      ? '${AppDates.daysFromToday(d) == 0 ? 'இன்று' : dayMonth(d)}, ${AppDates.time(d)}'
      : AppDates.dayTime(d);

  /// The "could not load" message with a retry button.
  Widget error(VoidCallback onRetry) => tamil
      ? ErrorState(
          onRetry: onRetry,
          title: 'ஏற்ற முடியவில்லை.',
          message: 'இணையம் இல்லை. உங்கள் தகவல் பாதுகாப்பாக உள்ளது. இணைப்பு வந்ததும் மீண்டும் முயற்சிக்கவும்.',
          retryLabel: 'மீண்டும் முயற்சி',
        )
      : ErrorState(onRetry: onRetry);
}
