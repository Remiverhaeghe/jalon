import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/storage/settings_store.dart';

void main() {
  late Directory vFolder;
  late File vFile;

  setUp(() async {
    vFolder = await Directory.systemTemp.createTemp('jalon_settings');
    vFile = File('${vFolder.path}/settings.json');
  });

  tearDown(() => vFolder.delete(recursive: true));

  test('sans fichier, les réglages sont vides', () async {
    expect(await FileSettingsStore(vFile).load(), isEmpty);
  });

  test('les réglages écrits sont relus, sans fichier temporaire', () async {
    final vStore = FileSettingsStore(vFile);

    await vStore.save({'theme': 'light'});

    expect(await vStore.load(), {'theme': 'light'});
    expect(File('${vFile.path}.tmp').existsSync(), isFalse);
  });

  test('un fichier abîmé redonne des réglages vides', () async {
    await vFile.writeAsString('{pas du json');

    expect(await FileSettingsStore(vFile).load(), isEmpty);
  });
}
