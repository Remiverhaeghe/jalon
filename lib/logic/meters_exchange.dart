import 'dart:convert';

import 'due.dart';
import 'item.dart' show dateToJson;
import 'meters.dart';

/// Nom du format d'échange des compteurs avec Home (voir `docs/echange-jalon.md`).
const metersExchangeFormat = 'jalon-compteurs';

/// Fichier d'échange des compteurs : les relevés d'index de chaque compteur, que Home lit pour
/// donner la consommation d'électricité réelle à côté de son estimation. Rien d'autre ne part.
String exportMetersExchange(List<Meter> pMeters, DateTime pNow) =>
    const JsonEncoder.withIndent('  ').convert({
      'format': metersExchangeFormat,
      'version': 1,
      'source': 'jalon',
      'exportedAt': dateToJson(pNow),
      'meters': metersToJson(pMeters),
    });
