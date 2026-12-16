import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which workers turned on Tamil on this phone. English is the default.
class LanguageProvider extends ChangeNotifier {
  /// Storage key holding the list of phone numbers that use Tamil.
  static const _key = 'tamil_users';

  Set<String> _tamilUsers = {};

  /// Whether this user chose Tamil.
  bool isTamil(String phone) => _tamilUsers.contains(phone);

  /// Reads the saved choices at startup. A failure just leaves everyone in English.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _tamilUsers = {...?prefs.getStringList(_key)};
      notifyListeners();
    } catch (e) {
      debugPrint('Could not read the language choice: $e');
    }
  }

  /// Updates the screen straight away, then saves the choice.
  Future<void> setTamil(String phone, bool on) async {
    on ? _tamilUsers.add(phone) : _tamilUsers.remove(phone);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, _tamilUsers.toList());
    } catch (e) {
      debugPrint('Could not save the language choice: $e');
    }
  }
}
