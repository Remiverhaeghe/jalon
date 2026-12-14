import 'dart:convert';

import 'due.dart';
import 'item.dart';

/// Nom du format d'échange avec Home et Atelier (voir `docs/echange-jalon.md`).
const exchangeFormat = 'jalon-echeances';

/// Fichier d'échange : l'entretien et les garanties, ce que Home et Atelier peuvent montrer sans
/// connaître le reste. Les identifiants sont préfixés par `jalon:` pour que l'autre appli les
/// reconnaisse d'un envoi à l'autre.
String exportExchange(List<JalonItem> pItems, DateTime pNow) =>
    const JsonEncoder.withIndent('  ').convert({
      'format': exchangeFormat,
      'version': 1,
      'source': 'jalon',
      'exportedAt': dateToJson(pNow),
      'items': [
        for (final vItem in pItems)
          if (!vItem.stopped && vItem.family == DueFamily.upkeep && vItem.everyMonths != null)
            {
              'id': 'jalon:${vItem.id}',
              'family': 'upkeep',
              'name': vItem.name,
              'everyMonths': vItem.everyMonths,
              if (vItem.group.isNotEmpty) 'group': vItem.group,
              if (vItem.lastDone != null) 'last': dateToJson(vItem.lastDone!),
            }
          else if (!vItem.stopped &&
              vItem.family == DueFamily.warranty &&
              vItem.purchased != null &&
              vItem.warrantyMonths != null)
            {
              'id': 'jalon:${vItem.id}',
              'family': 'warranty',
              'name': vItem.name,
              'purchased': dateToJson(vItem.purchased!),
              'warrantyMonths': vItem.warrantyMonths,
              if (vItem.group.isNotEmpty) 'group': vItem.group,
            },
      ],
    });

/// Éléments d'un fichier d'échange d'une autre appli. Null quand le texte n'est pas au format
/// attendu ou vient de Jalon lui-même ; une ligne inutilisable est laissée de côté, le reste est
/// gardé.
List<JalonItem>? importExchange(String pText) {
  final Object? vJson;
  try {
    vJson = jsonDecode(pText);
  } on FormatException {
    return null;
  }
  if (vJson is! Map<String, Object?> ||
      vJson['format'] != exchangeFormat ||
      vJson['version'] != 1 ||
      vJson['source'] == 'jalon') {
    return null;
  }
  final vItems = vJson['items'];
  if (vItems is! List) {
    return null;
  }

  return [
    for (final vRaw in vItems)
      if (_itemFromExchange(vRaw) case final JalonItem vItem) vItem,
  ];
}

JalonItem? _itemFromExchange(Object? pRaw) {
  if (pRaw is! Map<String, Object?>) {
    return null;
  }
  final vId = pRaw['id'];
  final vName = pRaw['name'];
  if (vId is! String || vId.isEmpty || vName is! String || vName.trim().isEmpty) {
    return null;
  }
  final vGroup = pRaw['group'] is String ? (pRaw['group']! as String) : '';
  if (pRaw['family'] == 'upkeep') {
    final vEvery = pRaw['everyMonths'];
    if (vEvery is! int || vEvery <= 0) {
      return null;
    }
    final vLast = dateFromJson(pRaw['last']);

    return JalonItem(
      id: vId,
      family: DueFamily.upkeep,
      name: vName.trim(),
      group: vGroup,
      everyMonths: vEvery,
      history: vLast == null ? const [] : [DoneEntry(date: vLast)],
    );
  }
  if (pRaw['family'] == 'warranty') {
    final vPurchased = dateFromJson(pRaw['purchased']);
    final vMonths = pRaw['warrantyMonths'];
    if (vPurchased == null || vMonths is! int || vMonths <= 0) {
      return null;
    }

    return JalonItem(
      id: vId,
      family: DueFamily.warranty,
      name: vName.trim(),
      group: vGroup,
      purchased: vPurchased,
      warrantyMonths: vMonths,
      remindDays: JalonItem.warrantyRemindDays,
    );
  }

  return null;
}

/// Éléments importés qui ne sont pas encore là : un envoi répété ne double rien et ne touche pas
/// à ce que Jalon a déjà (historique, note, rappels).
List<JalonItem> newFromExchange(List<JalonItem> pExisting, List<JalonItem> pImported) {
  final vKnown = {for (final vItem in pExisting) vItem.id};

  return [
    for (final vItem in pImported)
      if (vKnown.add(vItem.id)) vItem,
  ];
}
