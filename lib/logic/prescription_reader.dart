/// Lecture d'une ordonnance à partir du texte d'une photo : les traitements, la durée, le nombre
/// de renouvellements permis et la date. Tout se lit sur le téléphone ; rien de lu n'est écrit
/// dans un journal.
library;

import 'child_prescriptions.dart';

/// Ce que dit une ordonnance ; un champ reste null ou vide quand rien n'est lu.
class PrescriptionReading {
  const PrescriptionReading({this.treatments = const [], this.months, this.renewals, this.date});

  /// Noms des traitements, trois au plus.
  final List<String> treatments;

  /// Durée d'une période de traitement, en mois, ramenée à l'une des durées proposées.
  final int? months;

  /// Nombre de fois où l'ordonnance peut être renouvelée.
  final int? renewals;

  /// Jour où l'ordonnance a été établie.
  final DateTime? date;

  bool get isEmpty => treatments.isEmpty && months == null && renewals == null && date == null;
}

const _words = {'une': 1, 'un': 1, 'deux': 2, 'trois': 3, 'quatre': 4, 'cinq': 5, 'six': 6};

const _monthNames = [
  'janvier',
  'fevrier',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'aout',
  'septembre',
  'octobre',
  'novembre',
  'decembre',
];

String _plain(String pText) {
  const vFrom = 'àâäéèêëîïôöùûüç';
  const vTo = 'aaaeeeeiioouuuc';
  final vBuffer = StringBuffer();
  for (final vChar in pText.toLowerCase().split('')) {
    final vAt = vFrom.indexOf(vChar);
    vBuffer.write(vAt >= 0 ? vTo[vAt] : vChar);
  }

  return vBuffer.toString();
}

int _snapMonths(int pMonths) {
  var vBest = prescriptionMonths.first;
  for (final vOption in prescriptionMonths) {
    if ((vOption - pMonths).abs() < (vBest - pMonths).abs()) {
      vBest = vOption;
    }
  }

  return vBest;
}

/// Durée d'une période, en mois : « pendant 3 mois », « 30 jours », « 8 semaines », « 1 an ».
int? readPrescriptionMonths(String pText) {
  final vPlain = _plain(pText);
  final vMonths = RegExp(r'(\d{1,2})\s*mois').firstMatch(vPlain);
  if (vMonths != null) {
    return _snapMonths(int.parse(vMonths.group(1)!).clamp(1, 12));
  }
  final vDays = RegExp(r'(\d{1,3})\s*jours?').firstMatch(vPlain);
  if (vDays != null) {
    return _snapMonths((int.parse(vDays.group(1)!) / 30).round().clamp(1, 12));
  }
  final vWeeks = RegExp(r'(\d{1,2})\s*semaines?').firstMatch(vPlain);
  if (vWeeks != null) {
    return _snapMonths((int.parse(vWeeks.group(1)!) / 4.345).round().clamp(1, 12));
  }
  if (RegExp(r'\b(?:1|un)\s*an\b').hasMatch(vPlain)) {
    return 12;
  }

  return null;
}

/// Nombre de renouvellements permis : « à renouveler 2 fois », « renouvelable trois fois ».
int? readPrescriptionRenewals(String pText) {
  final vPlain = _plain(pText);
  final vAfter = RegExp(
    r'renouvel\w*\s*(?:(\d{1,2})|(une|un|deux|trois|quatre|cinq|six))\s*fois',
  ).firstMatch(vPlain);
  if (vAfter != null) {
    return vAfter.group(1) != null ? int.parse(vAfter.group(1)!) : _words[vAfter.group(2)];
  }
  final vBefore = RegExp(r'(\d{1,2})\s*renouvellements?').firstMatch(vPlain);

  return vBefore == null ? null : int.parse(vBefore.group(1)!);
}

/// Jour d'établissement : la première date qui n'est pas une naissance et pas dans le futur.
DateTime? readPrescriptionDate(String pText, DateTime pNow) {
  for (final vLine in _plain(pText).split(RegExp(r'\r?\n'))) {
    if (vLine.contains('ne le') || vLine.contains('naissance') || vLine.contains('ne(e)')) {
      continue;
    }
    final vNumeric = RegExp(r'(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{4}|\d{2})\b').firstMatch(vLine);
    DateTime? vDate;
    if (vNumeric != null) {
      var vYear = int.parse(vNumeric.group(3)!);
      vYear = vYear < 100 ? 2000 + vYear : vYear;
      vDate = _valid(vYear, int.parse(vNumeric.group(2)!), int.parse(vNumeric.group(1)!));
    } else {
      final vNamed = RegExp(r'(\d{1,2})\s+([a-z]+)\s+(\d{4})').firstMatch(vLine);
      final vMonth = vNamed == null ? -1 : _monthNames.indexOf(vNamed.group(2)!);
      if (vNamed != null && vMonth >= 0) {
        vDate = _valid(int.parse(vNamed.group(3)!), vMonth + 1, int.parse(vNamed.group(1)!));
      }
    }
    if (vDate != null && !vDate.isAfter(DateTime(pNow.year, pNow.month, pNow.day + 1))) {
      return vDate;
    }
  }

  return null;
}

DateTime? _valid(int pYear, int pMonth, int pDay) {
  if (pMonth < 1 || pMonth > 12 || pDay < 1 || pDay > 31 || pYear < 2000) {
    return null;
  }
  final vDate = DateTime(pYear, pMonth, pDay);

  return vDate.month == pMonth ? vDate : null;
}

const _notTreatment = [
  'docteur',
  'dr ',
  'rpps',
  'adeli',
  'tel',
  'patient',
  'ordonnance',
  'pharmacie',
  'rue',
  'avenue',
  'ne le',
  'duree',
  'renouvel',
];

final _dose = RegExp(
  r'(\d+[.,]?\d*)\s*(?:mg|µg|mcg|g|ml|ui|%|comprimes?|cp|gelules?|sachets?|ampoules?|gouttes?|doses?|'
  r'bouffees?)\b',
);

/// Noms de traitements : le début d'une ligne qui porte une dose (« Doliprane 500 mg »).
List<String> readPrescriptionTreatments(String pText) {
  final vFound = <String>[];
  for (final vLine in pText.split(RegExp(r'\r?\n'))) {
    final vPlain = _plain(vLine);
    if (_notTreatment.any(vPlain.contains) || !_dose.hasMatch(vPlain)) {
      continue;
    }
    final vName = RegExp(
      r"^\s*(?:[-•*]|\d+[.)])?\s*([A-ZÀ-Ýa-zà-ÿ][A-Za-zÀ-ÿ'’-]{2,}(?:\s+[A-Za-zÀ-ÿ'’-]{3,})?)",
    ).firstMatch(vLine)?.group(1);
    if (vName == null) {
      continue;
    }
    final vShown = vName == vName.toUpperCase()
        ? '${vName[0]}${vName.substring(1).toLowerCase()}'
        : vName;
    if (!vFound.any((pOther) => pOther.toLowerCase() == vShown.toLowerCase())) {
      vFound.add(vShown);
    }
    if (vFound.length == 3) {
      break;
    }
  }

  return vFound;
}

/// Tout ce que le texte [pText] dit de l'ordonnance, à la date [pNow].
PrescriptionReading readPrescription(String pText, DateTime pNow) => PrescriptionReading(
  treatments: readPrescriptionTreatments(pText),
  months: readPrescriptionMonths(pText),
  renewals: readPrescriptionRenewals(pText),
  date: readPrescriptionDate(pText, pNow),
);
