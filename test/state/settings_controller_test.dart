import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';

void main() {
  test('sans réglage rangé, le thème suit le téléphone', () async {
    final vSettings = SettingsController(MemorySettingsStore());

    await vSettings.load();

    expect(vSettings.themeMode, ThemeMode.system);
  });

  test('le thème choisi est rangé puis retrouvé', () async {
    final vStore = MemorySettingsStore();
    final vSettings = SettingsController(vStore);

    await vSettings.setThemeMode(ThemeMode.dark);
    final vAgain = SettingsController(vStore);
    await vAgain.load();

    expect(vStore.saved, {'theme': 'dark'});
    expect(vAgain.themeMode, ThemeMode.dark);
  });

  test('un thème inconnu dans le fichier redonne celui du téléphone', () async {
    final vSettings = SettingsController(MemorySettingsStore({'theme': 'violet'}));

    await vSettings.load();

    expect(vSettings.themeMode, ThemeMode.system);
  });

  test('un rangement qui échoue garde le choix pour la session', () async {
    final vSettings = SettingsController(_BrokenSettingsStore());

    await vSettings.setThemeMode(ThemeMode.light);

    expect(vSettings.themeMode, ThemeMode.light);
  });
}

class _BrokenSettingsStore implements SettingsStore {
  @override
  Future<Map<String, Object?>> load() async => {};

  @override
  Future<void> save(Map<String, Object?> pSettings) async => throw StateError('disque plein');
}
