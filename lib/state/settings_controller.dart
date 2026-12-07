import 'dart:developer' as developer;

import 'package:flutter/material.dart';

import '../storage/settings_store.dart';

/// Réglages de l'appli : le thème, qui suit le téléphone tant qu'on n'a rien choisi.
class SettingsController extends ChangeNotifier {
  SettingsController(this._store);

  final SettingsStore _store;

  var _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    final vSaved = (await _store.load())['theme'];
    _themeMode = ThemeMode.values.firstWhere(
      (pMode) => pMode.name == vSaved,
      orElse: () => ThemeMode.system,
    );
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode pMode) async {
    _themeMode = pMode;
    notifyListeners();
    try {
      await _store.save({'theme': pMode.name});
    } on Object catch (pError) {
      // Le choix reste valable jusqu'à la fermeture de l'appli
      developer.log('Réglages non rangés : $pError', name: 'jalon.reglages');
    }
  }
}
