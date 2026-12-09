import 'package:material_ui/material_ui.dart';

/// Development switches (long-press the version text on the login screen).
/// Lets testers see the offline/error states without turning Wi-Fi off.
class DevTools extends ChangeNotifier {
  DevTools({required bool Function() getOffline, required void Function(bool) setOffline})
      : _get = getOffline,
        _set = setOffline;

  final bool Function() _get;
  final void Function(bool) _set;

  bool get simulateOffline => _get();

  void toggleOffline() {
    _set(!_get());
    notifyListeners();
  }
}
