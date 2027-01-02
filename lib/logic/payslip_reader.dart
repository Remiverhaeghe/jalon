/// Lecture d'un bulletin de paie sur son texte (mise en page conservée) : salaire de base, taux
/// horaire, primes et congés, pour remplir le contrôle des bulletins sans rien saisir.
library;

import 'payslip_codec.dart';
import 'payslips.dart';
import 'tax_notice.dart';

/// Un nombre de la ligne : sa position dans la ligne et sa valeur écrite.
typedef _Spot = ({int at, String text});

final _number = RegExp(r'\d+[.,]\d+');

List<_Spot> _numbers(String pLine) => [
  for (final vMatch in _number.allMatches(pLine)) (at: vMatch.start, text: vMatch.group(0)!),
];

/// Le montant écrit en fin de ligne, avec ses milliers en espace (« 1 872.34 »).
int? _lastAmount(String pLine) {
  final vMatch = RegExp(r'((?:\d{1,3}(?: \d{3})+|\d+)[.,]\d{2})\s*$').firstMatch(pLine);

  return vMatch == null ? null : parseCenti(vMatch.group(1)!.replaceAll(' ', ''));
}

/// Ce qu'un bulletin de [pPeriod] dit : null quand le texte n'a pas de ligne « salaire de base ».
/// Chaque valeur absente reste nulle ; les congés se rangent par colonne (N-1 puis N).
PayslipFacts? readPayslip(String pText, DateTime pPeriod, {String pOwnerId = ''}) {
  final vLines = foldKeepingLayout(pText).split('\n');
  final vBaseLine = vLines.indexWhere((pLine) => RegExp(r'salaire de base').hasMatch(pLine));
  if (vBaseLine < 0) {
    return null;
  }
  final vBase = vLines[vBaseLine];
  final vRate = RegExp(r'\d+[.,]\d{4}\b').firstMatch(vBase)?.group(0);
  var vBonus = 0;
  for (final vLine in vLines) {
    if (RegExp(r'^\s*prime\b').hasMatch(vLine)) {
      vBonus += _lastAmount(vLine) ?? 0;
    }
  }
  final vProfitShare = _profitShare(vLines);
  final vLeave = _readLeave(vLines);
  final vMonth = _totals(vLines, 'mensuel');
  final vYear = _totals(vLines, r'(?:annuel|cumule)');

  return PayslipFacts(
    period: DateTime(pPeriod.year, pPeriod.month),
    baseCents: _lastAmount(vBase),
    rateTenThousandths: vRate == null ? null : parseTenThousandths(vRate),
    bonusCents: vBonus,
    profitShareCents: vProfitShare,
    leavePrevAcquired: vLeave.prevAcquired,
    leavePrevTaken: vLeave.prevTaken,
    leavePrevBalance: vLeave.prevBalance,
    leaveCurAcquired: vLeave.curAcquired,
    leaveCurTaken: vLeave.curTaken,
    leaveCurBalance: vLeave.curBalance,
    netCents: _netPaid(vLines),
    ownerId: pOwnerId,
    grossCents: vMonth?.gross,
    taxableCents: vMonth?.taxable,
    employerCostCents: vMonth?.cost,
    netBeforeTaxCents: _netBeforeTax(vLines),
    activityPercent: _activityPercent(vLines),
    withholdingPermille: _withholdingPermille(vLines),
    smicPercent: _smicPercent(vLines),
    yearGrossCents: vYear?.gross,
    yearTaxableCents: vYear?.taxable,
  );
}

final _profitShareLine = RegExp(r'^\s*(?:interessement|participation)\b');
final _notProfitShare = RegExp(
  r'employeur|mutuelle|transport|frais|repas|navigo|patronal|salarial|cotisation|csg|crds|forfait',
);

/// Intéressement et participation du mois : les lignes qui commencent par ces mots, sans ce qui
/// parle d'employeur, de mutuelle, de transport, de frais ou de cotisation ; 0 sinon.
int _profitShare(List<String> pLines) {
  var vTotal = 0;
  for (final vLine in pLines) {
    if (_profitShareLine.hasMatch(vLine) && !_notProfitShare.hasMatch(vLine)) {
      vTotal += _lastAmount(vLine) ?? 0;
    }
  }

  return vTotal;
}

/// Le « net payé » : la somme qui arrive sur le compte, après l'impôt prélevé à la source.
int? _netPaid(List<String> pLines) {
  for (final vLine in pLines) {
    if (RegExp(r'^\s*net paye\b').hasMatch(vLine)) {
      return _lastAmount(vLine);
    }
  }
  // Autre mise en page : « 6000 Net à payer 591.79 », sans le « net à payer avant impôt »
  for (final vLine in pLines) {
    if (RegExp(r'^\s*(?:\d{4}\s+)?net a payer\b(?!\s+(?:avant|\())').hasMatch(vLine)) {
      final vAmount = _lastAmount(vLine);
      if (vAmount != null) {
        return vAmount;
      }
    }
  }

  return null;
}

/// Le « net à payer avant impôt sur le revenu » ; null quand la ligne manque.
int? _netBeforeTax(List<String> pLines) {
  for (final vLine in pLines) {
    if (RegExp(r'^\s*(?:\d{4}\s+)?net a payer avant impot').hasMatch(vLine)) {
      final vAmount = _lastAmount(vLine);
      if (vAmount != null) {
        return vAmount;
      }
    }
  }

  return null;
}

final _activityWords = RegExp(
  r'(?:temps partiel|taux d activite|taux d occupation|quotite(?: de travail)?|temps de travail)'
  r'[^\n%\d]{0,30}(\d{2,3})(?:[.,]\d+)?\s*%',
);

final _smicBefore = RegExp(r'(\d{2,3}(?:[.,]\d{1,2})?)\s*%\s*(?:du\s+)?smic\b');
final _smicAfter = RegExp(r'%\s*(?:du\s+)?smic\b\D{0,15}?(\d{2,3}(?:[.,]\d{1,2})?)');

/// La part du SMIC écrite sur le bulletin (« 124,50 % SMIC »), de 10 à 400 ; null sinon.
int? _smicPercent(List<String> pLines) {
  for (final vLine in pLines) {
    final vMatch = _smicBefore.firstMatch(vLine) ?? _smicAfter.firstMatch(vLine);
    final vValue = vMatch == null ? null : double.tryParse(vMatch.group(1)!.replaceAll(',', '.'));
    if (vValue != null && vValue >= 10 && vValue <= 400) {
      return vValue.round();
    }
  }

  return null;
}

final _contractHours = RegExp(
  r'horaire (?:mensuel )?(?:du )?(?:contrat|contractuel)[^\d\n]{0,30}(\d{2,3}(?:[.,]\d{1,2})?)',
);

/// Le taux d'activité écrit sur le bulletin (« temps partiel 80 % »), de 10 à 100 ; à défaut,
/// l'horaire mensuel du contrat rapporté aux 151,67 heures d'un temps plein ; null sinon.
int? _activityPercent(List<String> pLines) {
  for (final vLine in pLines) {
    final vMatch = _activityWords.firstMatch(vLine);
    final vPercent = vMatch == null ? null : int.tryParse(vMatch.group(1)!);
    if (vPercent != null && vPercent >= 10 && vPercent <= 100) {
      return vPercent;
    }
  }
  for (final vLine in pLines) {
    final vMatch = _contractHours.firstMatch(vLine);
    final vHours = vMatch == null ? null : double.tryParse(vMatch.group(1)!.replaceAll(',', '.'));
    final vPercent = vHours == null ? null : (vHours * 100 / 151.67).round();
    if (vPercent != null && vPercent >= 10 && vPercent <= 100) {
      return vPercent;
    }
  }

  return null;
}

final _withholdingWords = RegExp(
  r'(?:taux (?:personnalise|neutre|non personnalise|de prelevement|d imposition)|'
  r'prelevement a la source|impot sur le revenu)[^\n%\d]{0,40}(\d{1,2}(?:[.,]\d{1,3})?)\s*%',
);

/// Le taux de prélèvement à la source écrit sur le bulletin, en pour mille ; null sinon.
int? _withholdingPermille(List<String> pLines) {
  for (final vLine in pLines) {
    final vMatch = _withholdingWords.firstMatch(vLine);
    final vRate = vMatch == null ? null : double.tryParse(vMatch.group(1)!.replaceAll(',', '.'));
    if (vRate != null && vRate >= 0 && vRate <= 60) {
      return (vRate * 10).round();
    }
  }

  return null;
}

typedef _Leave = ({
  int? prevAcquired,
  int? prevTaken,
  int? prevBalance,
  int? curAcquired,
  int? curTaken,
  int? curBalance,
});

const _noLeave = (
  prevAcquired: null,
  prevTaken: null,
  prevBalance: null,
  curAcquired: null,
  curTaken: null,
  curBalance: null,
);

/// Les trois lignes « acquis », « pris » et « solde » sous l'en-tête « congés N-1 … congés N ». Un
/// nombre se range dans la colonne de l'en-tête la plus proche : une colonne vide ne décale rien.
_Leave _readLeave(List<String> pLines) {
  final vHeader = pLines.indexWhere((pLine) => RegExp(r'conges n-\d.*conges n\b').hasMatch(pLine));
  if (vHeader < 0) {
    return _noLeave;
  }
  final vHead = pLines[vHeader];
  final vPrevStart = vHead.indexOf(RegExp(r'conges n-'));
  final vCurStart = vHead.indexOf(RegExp(r'conges n\b'), vPrevStart + 1);
  // Centre de chaque colonne : l'en-tête lui-même fait une dizaine de caractères
  final vPrevCentre = vPrevStart + 8;
  final vCurCentre = vCurStart + 6;

  ({int? prev, int? cur}) column(String pLabel) {
    for (var vIndex = vHeader + 1; vIndex < pLines.length && vIndex <= vHeader + 8; vIndex++) {
      final vLine = pLines[vIndex];
      if (!RegExp('^\\s*$pLabel\\b').hasMatch(vLine)) {
        continue;
      }
      int? prev;
      int? cur;
      for (final vSpot in _numbers(vLine)) {
        final vValue = parseCenti(vSpot.text);
        final vCentre = vSpot.at + vSpot.text.length / 2;
        if ((vCentre - vPrevCentre).abs() <= (vCentre - vCurCentre).abs()) {
          prev ??= vValue;
        } else {
          cur ??= vValue;
        }
      }

      return (prev: prev, cur: cur);
    }

    return (prev: null, cur: null);
  }

  final vAcquired = column('acquis');
  final vTaken = column('pris');
  final vBalance = column('solde');

  return (
    prevAcquired: vAcquired.prev,
    prevTaken: vTaken.prev,
    prevBalance: vBalance.prev,
    curAcquired: vAcquired.cur,
    curTaken: vTaken.cur,
    curBalance: vBalance.cur,
  );
}

typedef _Totals = ({int? gross, int? taxable, int? cost});

final _money = RegExp(r'(?:\d{1,3}(?: \d{3})+|\d+)[.,]\d{2}');

/// Les totaux du mois ou de l'année : la mise en page à deux tableaux d'abord, sinon la ligne unique.
_Totals? _totals(List<String> pLines, String pLabel) =>
    _twoTables(pLines, pLabel) ?? _totalsRow(pLines, pLabel);

/// Les montants d'une ligne (« Mensuel … ») dans les lignes qui suivent l'en-tête [pHeader].
List<int>? _rowAfter(List<String> pLines, RegExp pHeader, String pLabel) {
  final vHeader = pLines.indexWhere(pHeader.hasMatch);
  if (vHeader < 0) {
    return null;
  }
  for (var vAt = vHeader + 1; vAt < pLines.length && vAt <= vHeader + 6; vAt++) {
    if (!RegExp('^\\s*$pLabel\\b').hasMatch(pLines[vAt])) {
      continue;
    }
    final vValues = [
      for (final vMatch in _money.allMatches(pLines[vAt]))
        parseCenti(vMatch.group(0)!.replaceAll(' ', '')),
    ];

    return vValues.contains(null) || vValues.isEmpty ? null : [for (final vOne in vValues) vOne!];
  }

  return null;
}

/// Mise en page à deux tableaux : « Bases de calcul » (le brut en première colonne) puis « Montants
/// à déclarer » (le net imposable en première colonne, le total versé par l'employeur en dernière).
/// Null quand ces deux tableaux n'y sont pas.
_Totals? _twoTables(List<String> pLines, String pLabel) {
  final vBases = _rowAfter(pLines, RegExp(r'bases de calcul'), pLabel);
  final vDeclare = _rowAfter(pLines, RegExp(r'montants a declarer'), pLabel);
  if (vBases == null || vDeclare == null || vDeclare.length >= 5) {
    return null;
  }

  return (
    gross: vBases.first,
    taxable: vDeclare.first,
    cost: vDeclare.length > 1 ? vDeclare.last : null,
  );
}

/// La ligne « mensuel » ou « annuel » du tableau des totaux : en comptant depuis la fin, le coût
/// global, les charges patronales, le net imposable, le plafond puis le brut (les heures du début,
/// et les heures supplémentaires quand il y en a, ne comptent pas).
_Totals? _totalsRow(List<String> pLines, String pLabel) {
  for (final vLine in pLines) {
    if (!RegExp('^\\s*$pLabel\\b').hasMatch(vLine)) {
      continue;
    }
    final vValues = [
      for (final vMatch in _money.allMatches(vLine))
        parseCenti(vMatch.group(0)!.replaceAll(' ', '')),
    ];
    if (vValues.length < 5 || vValues.contains(null)) {
      continue;
    }
    final vCount = vValues.length;

    return (gross: vValues[vCount - 5]!, taxable: vValues[vCount - 3]!, cost: vValues[vCount - 1]!);
  }

  return null;
}
