import 'dart:convert';

import '../logic/item.dart';

/// Texte JSON rangé pour tous les éléments : le même sur le téléphone (fichier) et sur le web
/// (stockage du navigateur).
String encodeItems(List<JalonItem> pItems) => jsonEncode({
  'v': 1,
  'items': [for (final vItem in pItems) vItem.toJson()],
});

/// Relit le texte de [encodeItems] ; les entrées inutilisables sont ignorées. Lève une
/// [FormatException] quand ce n'est pas du JSON, pour que l'appelant mette le contenu de côté.
List<JalonItem> decodeItems(String pText) {
  final vJson = jsonDecode(pText);
  final vItems = vJson is Map<String, Object?> ? vJson['items'] : null;
  if (vItems is! List) {
    return const [];
  }

  return vItems.map(JalonItem.fromJson).whereType<JalonItem>().toList();
}
