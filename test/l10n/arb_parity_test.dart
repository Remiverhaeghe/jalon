import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _load(String pPath) =>
    jsonDecode(File(pPath).readAsStringSync()) as Map<String, Object?>;

/// Paramètres déclarés d'un texte français (`@clé`), ceux qu'il faut retrouver en anglais.
Set<String> _declared(Map<String, Object?> pFr, String pKey) {
  final vMeta = pFr['@$pKey'];
  if (vMeta is! Map<String, Object?>) {
    return {};
  }
  final vParams = vMeta['placeholders'];

  return vParams is Map<String, Object?> ? vParams.keys.toSet() : {};
}

void main() {
  final vFr = _load('lib/l10n/app_fr.arb');
  final vEn = _load('lib/l10n/app_en.arb');
  final vFrKeys = vFr.keys.where((pKey) => !pKey.startsWith('@')).toSet();
  final vEnKeys = vEn.keys.where((pKey) => !pKey.startsWith('@')).toSet();

  test('chaque texte existe en français et en anglais', () {
    expect(vFrKeys.difference(vEnKeys), isEmpty);
    expect(vEnKeys.difference(vFrKeys), isEmpty);
  });

  test('un texte anglais emploie chaque paramètre déclaré en français', () {
    final vMissing = [
      for (final vKey in vFrKeys.intersection(vEnKeys))
        for (final vParam in _declared(vFr, vKey))
          if (!(vEn[vKey]! as String).contains('{$vParam}') &&
              !(vEn[vKey]! as String).contains('{$vParam,'))
            '$vKey:$vParam',
    ];

    expect(vMissing, isEmpty);
  });
}
