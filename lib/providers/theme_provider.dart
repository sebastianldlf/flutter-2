import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:light_sensor/light_sensor.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  static const double _darkLuxThreshold = 40;
  static const double _lightLuxThreshold = 120;

  ThemeMode _themeMode = ThemeMode.system;
  StreamSubscription<int>? _lightSubscription;
  double? _lastLux;
  bool _sensorAvailable = false;

  ThemeMode get themeMode => _themeMode;
  double? get currentLux => _lastLux;
  bool get isAutoBrightnessActive => _sensorAvailable;

  ThemeProvider() {
    _loadTheme();
    _initAmbientLightListener();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final themeModeString = prefs.getString('theme_mode') ?? 'system';
    
    switch (themeModeString) {
      case 'light':
        _themeMode = ThemeMode.light;
        break;
      case 'dark':
        _themeMode = ThemeMode.dark;
        break;
      default:
        _themeMode = ThemeMode.system;
    }
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', mode.toString().split('.').last);
    notifyListeners();
  }

  void toggleTheme() {
    if (_themeMode == ThemeMode.light) {
      setThemeMode(ThemeMode.dark);
    } else {
      setThemeMode(ThemeMode.light);
    }
  }

  Future<void> _initAmbientLightListener() async {
    if (kIsWeb) return;
    if (!_isMobilePlatform()) return;

    try {
      _sensorAvailable = await LightSensor.hasSensor();
      if (!_sensorAvailable) return;

      _lightSubscription = LightSensor.luxStream().listen(
        (lux) => _handleLuxChange(lux.toDouble()),
        onError: (error) {
          debugPrint('Ambient light sensor error: $error');
        },
      );
    } catch (e) {
      debugPrint('Ambient light sensor unavailable: $e');
    }
  }

  void _handleLuxChange(double lux) {
    _lastLux = lux;

    if (lux <= _darkLuxThreshold && _themeMode != ThemeMode.dark) {
      _applyAutoTheme(ThemeMode.dark);
    } else if (lux >= _lightLuxThreshold && _themeMode != ThemeMode.light) {
      _applyAutoTheme(ThemeMode.light);
    }
  }

  void _applyAutoTheme(ThemeMode mode) {
    if (_themeMode == mode) return;
    unawaited(setThemeMode(mode));
  }

  bool _isMobilePlatform() {
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  void dispose() {
    _lightSubscription?.cancel();
    super.dispose();
  }
}

