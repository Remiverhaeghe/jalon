import 'dart:convert';

import 'item.dart';

/// Texte de sauvegarde de tous les éléments : du JSON lisible, qu'on peut coller dans une note.
String exportBackup(List<JalonItem> pItems, DateTime pNow) =>
    const JsonEncoder.withIndent('  ').convert({
      'app': 'jalon',
      'v': 1,
      'savedAt': dateToJson(pNow),
      'items': [for (final vItem in pItems) vItem.toJson()],
    });

/// Relit une sauvegarde. Null quand le texte n'est pas une sauvegarde de Jalon : mieux vaut
/// refuser que remplacer les données par du vide.
List<JalonItem>? importBackup(String pText) {
  final Object? vJson;
  try {
    vJson = jsonDecode(pText);
  } on FormatException {
    return null;
  }
  if (vJson is! Map<String, Object?> || vJson['app'] != 'jalon') {
    return null;
  }
  final vItems = vJson['items'];
  if (vItems is! List) {
    return null;
  }

  return vItems.map(JalonItem.fromJson).whereType<JalonItem>().toList();
}
