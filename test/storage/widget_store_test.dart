import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/storage/widget_store.dart';

void main() {
  test('FileWidgetStore écrit widget.json sans laisser de fichier temporaire', () async {
    final vFolder = await Directory.systemTemp.createTemp('jalon_widget');
    addTearDown(() => vFolder.delete(recursive: true));
    final vFile = File('${vFolder.path}/widget.json');
    final vStore = FileWidgetStore(vFile);

    await vStore.write({'v': 1, 'echeances': <Object?>[]});
    await vStore.write({
      'v': 1,
      'echeances': <Object?>[
        {'nom': 'A'},
      ],
    });

    expect(jsonDecode(await vFile.readAsString()), {
      'v': 1,
      'echeances': [
        {'nom': 'A'},
      ],
    });
    expect(File('${vFile.path}.tmp').existsSync(), isFalse);
  });
}
