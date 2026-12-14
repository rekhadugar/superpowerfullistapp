import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/appearance.dart';
import '../engine/list_picker_transition.dart';

enum AppFontSize { small, medium, large }

class ThemeProvider extends ChangeNotifier {
  double _textScaleMultiplier = 1.0;
  AppearanceChoice _appearance = AppearanceChoice.matchPhone;
  ListPickerTransition _listPickerTransition = ListPickerTransition.slide;
  bool _hapticsEnabled = true;
  bool _isInitialized = false;

  double get textScaleMultiplier => _textScaleMultiplier;
  AppearanceChoice get appearance => _appearance;
  ListPickerTransition get listPickerTransition => _listPickerTransition;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get isInitialized => _isInitialized;

  ThemeMode get themeMode {
    switch (_appearance) {
      case AppearanceChoice.light:
        return ThemeMode.light;
      case AppearanceChoice.dark:
        return ThemeMode.dark;
      case AppearanceChoice.matchPhone:
        return ThemeMode.system;
    }
  }

  ThemeProvider() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    // FIXED: Enforce the strict 0.5 to 1.5 clamp immediately on load
    // to sanitize any legacy data from SharedPreferences.
    _textScaleMultiplier = (prefs.getDouble('fluid_text_scale') ?? 1.0).clamp(0.5, 1.5);
    _appearance = appearanceFromStored(prefs.getString('appearance'));
    _listPickerTransition = listPickerTransitionFromStored(prefs.getString('list_picker_transition'));
    _hapticsEnabled = prefs.getBool('haptics_enabled') ?? true;

    _isInitialized = true;
    notifyListeners();
  }

  Future<void> setAppearance(AppearanceChoice choice) async {
    if (_appearance == choice) return;
    _appearance = choice;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('appearance', appearanceStorageValue(choice));
  }

  Future<void> setListPickerTransition(ListPickerTransition choice) async {
    if (_listPickerTransition == choice) return;
    _listPickerTransition = choice;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('list_picker_transition', listPickerTransitionStorageValue(choice));
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    if (_hapticsEnabled == enabled) return;
    _hapticsEnabled = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('haptics_enabled', enabled);
  }

  Future<void> setFluidScale(double scale) async {
    if (_textScaleMultiplier != scale) {
      // FIXED: Clamped to 1.5 max as requested
      _textScaleMultiplier = scale.clamp(0.5, 1.5);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('fluid_text_scale', _textScaleMultiplier);
      notifyListeners();
    }
  }
}