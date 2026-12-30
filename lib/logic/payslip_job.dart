/// Ce qu'un bulletin de paie dit du poste : l'employeur, l'emploi, le statut, la position, le
/// coefficient, la convention collective et la date d'entrée. Ni matricule, ni numéro de sécurité
/// sociale, ni adresse n'est gardé.
library;

import 'item.dart';
import 'tax_notice.dart';

class JobFacts {
  const JobFacts({
    required this.asOf,
    this.employer,
    this.title,
    this.status,
    this.position,
    this.coefficient,
    this.convention,
    this.enteredOn,
  });

  factory JobFacts.fromJson(Map<String, Object?> pJson) => JobFacts(
    asOf: dateFromJson(pJson['asOf']) ?? DateTime(2000),
    employer: pJson['employer'] as String?,
    title: pJson['title'] as String?,
    status: pJson['status'] as String?,
    position: pJson['position'] as String?,
    coefficient: pJson['coefficient'] as String?,
    convention: pJson['convention'] as String?,
    enteredOn: dateFromJson(pJson['enteredOn']),
  );

  /// Mois du bulletin d'où viennent ces informations ; le plus récent l'emporte.
  final DateTime asOf;
  final String? employer;
  final String? title;
  final String? status;
  final String? position;
  final String? coefficient;
  final String? convention;
  final DateTime? enteredOn;

  bool get isEmpty =>
      employer == null &&
      title == null &&
      status == null &&
      position == null &&
      coefficient == null &&
      convention == null &&
      enteredOn == null;

  Map<String, Object?> toJson() => {
    'asOf': dateToJson(asOf),
    'employer': ?employer,
    'title': ?title,
    'status': ?status,
    'position': ?position,
    'coefficient': ?coefficient,
    'convention': ?convention,
    if (enteredOn != null) 'enteredOn': dateToJson(enteredOn!),
  };

  /// Ancienneté en mois pleins au jour [pNow] ; null sans date d'entrée.
  int? seniorityMonths(DateTime pNow) {
    final vEnter = enteredOn;
    if (vEnter == null || vEnter.isAfter(pNow)) {
      return null;
    }

    return (pNow.year - vEnter.year) * 12 +
        pNow.month -
        vEnter.month -
        (pNow.day < vEnter.day ? 1 : 0);
  }

  /// Ce qui a changé entre [pOld] (un bulletin plus ancien) et ce poste : statut, position,
  /// coefficient, emploi, employeur ou convention.
  List<JobChange> changesFrom(JobFacts pOld) => [
    if (_differs(pOld.employer, employer)) JobChange.employer,
    if (_differs(pOld.title, title)) JobChange.title,
    if (_differs(pOld.status, status)) JobChange.status,
    if (_differs(pOld.position, position)) JobChange.position,
    if (_differs(pOld.coefficient, coefficient)) JobChange.coefficient,
    if (_differs(pOld.convention, convention)) JobChange.convention,
  ];

  static bool _differs(String? pOld, String? pNew) => pOld != null && pNew != null && pOld != pNew;
}

enum JobChange { employer, title, status, position, coefficient, convention }

final _legalForm = RegExp(
  r'^(sasu|sas|sarl|eurl|sa|sci|snc|association)\s+\S',
  caseSensitive: false,
);
final _gap = RegExp(r'\s{2,}');

/// La valeur écrite après « [pLabel] : » sur la ligne, coupée au premier grand blanc (la colonne
/// d'à côté, où figure l'adresse du salarié, n'en fait pas partie).
String? _after(List<String> pOriginal, List<String> pFolded, String pLabel) {
  for (var vAt = 0; vAt < pFolded.length && vAt < pOriginal.length; vAt++) {
    final vMatch = RegExp('(?:^|\\s)$pLabel\\s*:\\s*').firstMatch(pFolded[vAt]);
    if (vMatch == null || vMatch.end >= pOriginal[vAt].length) {
      continue;
    }
    final vValue = pOriginal[vAt].substring(vMatch.end).split(_gap).first.trim();
    if (vValue.isNotEmpty) {
      return vValue;
    }
  }

  return null;
}

final _cell = RegExp(r'\S+(?:\s\S+)*');

/// La valeur d'un tableau d'en-tête : l'étiquette [pLabel] seule dans sa colonne, et sous elle,
/// sur la ligne suivante, la case la plus proche de cette colonne (à 14 caractères près).
String? _below(List<String> pOriginal, List<String> pFolded, String pLabel) {
  for (var vAt = 0; vAt + 1 < pFolded.length && vAt + 1 < pOriginal.length; vAt++) {
    final vHeads = _cell.allMatches(pFolded[vAt]).where((pOne) => pOne.group(0) == pLabel);
    if (vHeads.isEmpty) {
      continue;
    }
    final vHead = vHeads.first;
    final vMiddle = (vHead.start + vHead.end) / 2;
    RegExpMatch? vBest;
    var vDistance = double.infinity;
    for (final vValue in _cell.allMatches(pOriginal[vAt + 1])) {
      final vGap = ((vValue.start + vValue.end) / 2 - vMiddle).abs();
      if (vGap < vDistance) {
        vDistance = vGap;
        vBest = vValue;
      }
    }
    if (vBest != null && vDistance <= 14) {
      return vBest.group(0)!.trim();
    }
  }

  return null;
}

DateTime? _day(String? pText) {
  final vMatch = pText == null ? null : RegExp(r'(\d{2})/(\d{2})/(\d{4})').firstMatch(pText);
  if (vMatch == null) {
    return null;
  }
  final vDate = DateTime(
    int.parse(vMatch.group(3)!),
    int.parse(vMatch.group(2)!),
    int.parse(vMatch.group(1)!),
  );

  return vDate.year >= 1950 ? vDate : null;
}

/// Le poste lu sur le texte d'un bulletin du mois [pPeriod] ; null quand rien n'y est lu.
JobFacts? readPayslipJob(String pText, DateTime pPeriod) {
  final vOriginal = pText.split('\n');
  final vFolded = foldKeepingLayout(pText).split('\n');
  String? vEmployer;
  for (final vLine in vOriginal.take(12)) {
    final vText = vLine.trim();
    if (_legalForm.hasMatch(vText)) {
      vEmployer = vText.split(_gap).first.trim();
      break;
    }
  }
  final vJob = JobFacts(
    asOf: DateTime(pPeriod.year, pPeriod.month),
    employer: vEmployer,
    title: _after(vOriginal, vFolded, 'emploi') ?? _below(vOriginal, vFolded, 'emploi'),
    status:
        _after(vOriginal, vFolded, 'statut professionnel') ??
        _below(vOriginal, vFolded, 'statut professionnel') ??
        _below(vOriginal, vFolded, 'statut'),
    position: _after(vOriginal, vFolded, 'position'),
    coefficient: _after(vOriginal, vFolded, 'coefficient'),
    convention: _after(vOriginal, vFolded, 'convention collective'),
    enteredOn: _day(_after(vOriginal, vFolded, 'entree') ?? _below(vOriginal, vFolded, 'entree')),
  );

  return vJob.isEmpty ? null : vJob;
}

final _contractTitle = RegExp(
  r'(?:en qualite de|fonctions? de|poste de)\s+([^\n.;,]{3,60}?)'
  r'(?=\s+(?:a compter|depuis|dans|au sein|pour|avec|sous)\b|[\n.;,]|$)',
  caseSensitive: false,
);
final _contractConvention = RegExp(
  r'convention collective\s+(?:nationale\s+)?(?:de\s+(?:la\s+)?|des\s+|du\s+)?([^\n.;,(]{3,60})',
  caseSensitive: false,
);
final _contractCoefficient = RegExp(r'coefficient\s*:?\s*(\d{2,3})\b', caseSensitive: false);
final _contractGroup = RegExp(r'\bgroupe\s*:?\s*([A-I])\b', caseSensitive: false);
final _contractStart = RegExp(
  r"(?:a compter du|prendra effet le|debutera le|date d'entree[^\d\n]{0,20})\s*(\d{2}/\d{2}/\d{4})",
  caseSensitive: false,
);

/// Le poste lu sur le texte d'un contrat de travail : employeur, emploi, convention, coefficient
/// ou groupe, date d'entrée. Le mois annoncé est celui de l'entrée ; sans date il est très ancien,
/// si bien qu'un bulletin plus récent le remplace toujours. Null quand rien n'y est lu.
JobFacts? readContractJob(String pText) {
  final vOriginal = pText.split('\n');
  final vFolded = foldKeepingLayout(pText);
  String? vEmployer;
  for (final vLine in vOriginal.take(40)) {
    final vText = vLine.trim();
    if (_legalForm.hasMatch(vText)) {
      vEmployer = vText.split(_gap).first.trim();
      break;
    }
  }
  String? find(RegExp pPattern, String pFoldedText, String pOriginalText) {
    final vMatch = pPattern.firstMatch(pFoldedText);
    if (vMatch == null || vMatch.end > pOriginalText.length) {
      return null;
    }
    // Le groupe lu est toujours la fin de la correspondance
    final vValue = pOriginalText.substring(vMatch.end - vMatch.group(1)!.length, vMatch.end).trim();

    return vValue.isEmpty ? null : vValue;
  }

  final vCoefficient = find(_contractCoefficient, vFolded, pText);
  final vGroup = find(_contractGroup, vFolded, pText);
  final vStart = _contractStart.firstMatch(vFolded);
  final vEntered = vStart == null ? null : _day(vStart.group(1));
  final vJob = JobFacts(
    asOf: vEntered ?? DateTime(2000),
    employer: vEmployer,
    title: find(_contractTitle, vFolded, pText),
    coefficient: vCoefficient ?? (vGroup == null ? null : 'Groupe ${vGroup.toUpperCase()}'),
    convention: find(_contractConvention, vFolded, pText),
    enteredOn: vEntered,
  );

  return vJob.isEmpty ? null : vJob;
}

String _plainCoefficient(String pText) => pText.toLowerCase().replaceAll(RegExp(r'[\s.\-]'), '');

/// Vrai quand le coefficient [pNow] lu sur un bulletin diffère de celui déjà connu [pBefore] (espaces,
/// majuscules et tirets mis à part) ; faux quand l'un des deux manque.
bool coefficientDiffers(String? pBefore, String? pNow) {
  if (pBefore == null || pNow == null || pBefore.trim().isEmpty || pNow.trim().isEmpty) {
    return false;
  }

  return _plainCoefficient(pBefore) != _plainCoefficient(pNow);
}
