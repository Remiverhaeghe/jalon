/// Compteurs de la maison : eau, électricité et gaz relevés à la main, consommation par jour et par
/// mois, et une consommation qui s'emballe signalée (fuite d'eau probable, appareil resté en
/// marche). Les chiffres viennent des seuls relevés saisis.
library;

import 'item.dart';

enum MeterKind {
  water(unit: 'm³', jump: 0.1),
  electricity(unit: 'kWh', jump: 3),
  gas(unit: 'm³', jump: 1);

  const MeterKind({required this.unit, required this.jump});

  final String unit;

  /// Hausse par jour sous laquelle un écart n'est pas signalé, quelle que soit sa proportion.
  final double jump;

  static MeterKind? fromName(Object? pName) {
    for (final vKind in values) {
      if (vKind.name == pName) {
        return vKind;
      }
    }

    return null;
  }
}

class MeterReading {
  const MeterReading({required this.date, required this.value});

  final DateTime date;
  final double value;

  Map<String, Object?> toJson() => {'date': dateToJson(date), 'value': value};

  static MeterReading? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vDate = dateFromJson(pJson['date']);
    final vValue = pJson['value'];

    return vDate != null && vValue is num
        ? MeterReading(date: vDate, value: vValue.toDouble())
        : null;
  }
}

class Meter {
  const Meter({required this.id, required this.kind, this.label = '', this.readings = const []});

  final String id;
  final MeterKind kind;

  /// Précision libre (« compteur du jardin ») ; vide pour le compteur principal.
  final String label;

  /// Relevés, du plus ancien au plus récent.
  final List<MeterReading> readings;

  MeterReading? get last => readings.isEmpty ? null : readings.last;

  /// Ajoute un relevé à sa place dans le temps ; un relevé du même jour remplace l'ancien.
  Meter withReading(MeterReading pReading) => Meter(
    id: id,
    kind: kind,
    label: label,
    readings: [
      for (final vReading in readings)
        if (!_sameDay(vReading.date, pReading.date)) vReading,
      pReading,
    ]..sort((pA, pB) => pA.date.compareTo(pB.date)),
  );

  Meter withoutReading(DateTime pDate) => Meter(
    id: id,
    kind: kind,
    label: label,
    readings: [
      for (final vReading in readings)
        if (!_sameDay(vReading.date, pDate)) vReading,
    ],
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    if (label.isNotEmpty) 'label': label,
    'readings': [for (final vReading in readings) vReading.toJson()],
  };

  static Meter? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vKind = MeterKind.fromName(pJson['kind']);
    final vLabel = pJson['label'];
    final vRaw = pJson['readings'];
    if (vId is! String || vKind == null) {
      return null;
    }

    return Meter(
      id: vId,
      kind: vKind,
      label: vLabel is String ? vLabel : '',
      readings: [
        if (vRaw is List<Object?>)
          for (final vItem in vRaw) ?MeterReading.fromJson(vItem),
      ]..sort((pA, pB) => pA.date.compareTo(pB.date)),
    );
  }
}

bool _sameDay(DateTime pA, DateTime pB) =>
    pA.year == pB.year && pA.month == pB.month && pA.day == pB.day;

List<Meter> metersFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vItem in pJson) ?Meter.fromJson(vItem),
];

Object metersToJson(List<Meter> pMeters) => [for (final vMeter in pMeters) vMeter.toJson()];

/// Consommation entre deux relevés.
class MeterPeriod {
  const MeterPeriod({required this.from, required this.to, required this.used});

  final DateTime from;
  final DateTime to;

  /// Négatif quand l'index a baissé : compteur changé ou relevé mal saisi.
  final double used;

  int get days => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  double get perDay => days <= 0 ? 0 : used / days;

  bool get backwards => used < 0;
}

/// Périodes entre relevés successifs, du plus ancien au plus récent.
List<MeterPeriod> meterPeriods(Meter pMeter) => [
  for (var vIndex = 1; vIndex < pMeter.readings.length; vIndex++)
    MeterPeriod(
      from: pMeter.readings[vIndex - 1].date,
      to: pMeter.readings[vIndex].date,
      used: pMeter.readings[vIndex].value - pMeter.readings[vIndex - 1].value,
    ),
];

/// Consommation moyenne par jour sur les relevés des [pDays] derniers jours avant [pNow] (au moins
/// la dernière période) ; null sans deux relevés.
double? usePerDay(Meter pMeter, DateTime pNow, {int pDays = 30}) {
  final vPeriods = [
    for (final vPeriod in meterPeriods(pMeter))
      if (!vPeriod.backwards && vPeriod.days > 0) vPeriod,
  ];
  if (vPeriods.isEmpty) {
    return null;
  }
  final vSince = pNow.subtract(Duration(days: pDays));
  final vRecent = [
    for (final vPeriod in vPeriods)
      if (vPeriod.to.isAfter(vSince)) vPeriod,
  ];
  final vUsed = vRecent.isEmpty ? [vPeriods.last] : vRecent;
  final vDays = vUsed.fold<int>(0, (pSum, pPeriod) => pSum + pPeriod.days);

  return vUsed.fold<double>(0, (pSum, pPeriod) => pSum + pPeriod.used) / vDays;
}

/// Consommation de chaque mois de [pYear] (1 à 12), chaque période répartie au prorata de ses
/// jours ; un mois sans relevé autour vaut null.
List<double?> monthlyUse(Meter pMeter, int pYear) {
  final rMonths = List<double?>.filled(12, null);
  for (final vPeriod in meterPeriods(pMeter)) {
    if (vPeriod.backwards || vPeriod.days <= 0) {
      continue;
    }
    var vDay = DateTime.utc(vPeriod.from.year, vPeriod.from.month, vPeriod.from.day);
    final vEnd = DateTime.utc(vPeriod.to.year, vPeriod.to.month, vPeriod.to.day);
    while (vDay.isBefore(vEnd)) {
      if (vDay.year == pYear) {
        rMonths[vDay.month - 1] = (rMonths[vDay.month - 1] ?? 0) + vPeriod.perDay;
      }
      vDay = vDay.add(const Duration(days: 1));
    }
  }

  return rMonths;
}

enum MeterAlertKind { surge, backwards, stale }

/// Ce qui mérite un coup d'œil sur un compteur.
class MeterAlert {
  const MeterAlert({required this.kind, this.perDay, this.usual, this.days});

  final MeterAlertKind kind;

  /// Consommation par jour de la dernière période et habituelle, pour une hausse.
  final double? perDay;
  final double? usual;

  /// Jours depuis le dernier relevé, pour un relevé à faire.
  final int? days;
}

/// Jours sans relevé après lesquels un nouveau relevé est demandé.
const meterStaleDays = 35;

/// Alerte du compteur : index qui baisse, dernière période qui consomme une fois et demie
/// l'habitude (médiane des périodes d'avant, trois au moins) et plus que [MeterKind.jump] par jour
/// en plus (fuite d'eau probable sur l'eau), ou relevé à faire. Null quand tout va bien.
MeterAlert? meterAlert(Meter pMeter, DateTime pNow) {
  final vPeriods = meterPeriods(pMeter);
  if (vPeriods.isNotEmpty && vPeriods.last.backwards) {
    return const MeterAlert(kind: MeterAlertKind.backwards);
  }
  final vPast = [
    for (final vPeriod in vPeriods.take(vPeriods.length - (vPeriods.isEmpty ? 0 : 1)))
      if (!vPeriod.backwards && vPeriod.days > 0) vPeriod.perDay,
  ]..sort();
  if (vPast.length >= 3 && vPeriods.last.days > 0) {
    final vUsual = vPast.length.isOdd
        ? vPast[vPast.length ~/ 2]
        : (vPast[vPast.length ~/ 2 - 1] + vPast[vPast.length ~/ 2]) / 2;
    final vNow = vPeriods.last.perDay;
    if (vNow > vUsual * 1.5 && vNow - vUsual >= pMeter.kind.jump) {
      return MeterAlert(kind: MeterAlertKind.surge, perDay: vNow, usual: vUsual);
    }
  }
  final vLast = pMeter.last;
  if (vLast != null) {
    final vDays = DateTime.utc(
      pNow.year,
      pNow.month,
      pNow.day,
    ).difference(DateTime.utc(vLast.date.year, vLast.date.month, vLast.date.day)).inDays;
    if (vDays >= meterStaleDays) {
      return MeterAlert(kind: MeterAlertKind.stale, days: vDays);
    }
  }

  return null;
}

/// Index lu sur la photo d'un compteur : parmi les nombres du texte reconnu, celui d'au moins trois
/// chiffres qui suit le mieux le dernier relevé [pLast] (le plus proche au-dessus), ou le plus long
/// sans relevé. Les chiffres d'un compteur sont souvent séparés par des espaces ; une virgule ou un
/// point marque les décimales. Null quand rien ne ressemble à un index.
double? meterIndexFromText(String pText, {double? pLast}) {
  final vCandidates = <double>[];
  for (final vMatch in RegExp(r'\d[\d .,]*\d|\d').allMatches(pText)) {
    final vRaw = vMatch.group(0)!.trim();
    final vSeparator = vRaw.lastIndexOf(RegExp('[.,]'));
    final vWhole = (vSeparator < 0 ? vRaw : vRaw.substring(0, vSeparator)).replaceAll(
      RegExp('[^0-9]'),
      '',
    );
    final vDecimals = vSeparator < 0
        ? ''
        : vRaw.substring(vSeparator + 1).replaceAll(RegExp('[^0-9]'), '');
    if (vWhole.length < 3) {
      continue;
    }
    final vValue = double.tryParse(vDecimals.isEmpty ? vWhole : '$vWhole.$vDecimals');
    if (vValue != null) {
      vCandidates.add(vValue);
    }
  }
  if (vCandidates.isEmpty) {
    return null;
  }
  if (pLast != null) {
    final vAbove = [
      for (final vValue in vCandidates)
        if (vValue >= pLast) vValue,
    ]..sort();
    if (vAbove.isNotEmpty) {
      return vAbove.first;
    }
  }
  vCandidates.sort(
    (pA, pB) => pB.truncate().toString().length.compareTo(pA.truncate().toString().length),
  );

  return vCandidates.first;
}
