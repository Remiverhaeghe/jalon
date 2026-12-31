/// Ce que dit un contrat de travail au-delà du poste : le type (CDI ou CDD), la période d'essai, le
/// préavis, le salaire mensuel brut, la durée hebdomadaire et la fin d'un CDD. Des propositions lues
/// sur le texte, jamais d'identité ni de numéro : seuls des nombres et des dates sont gardés.
library;

import 'item.dart';
import 'paper_reader.dart' show plainText;

enum ContractType { cdi, cdd }

class WorkContract {
  const WorkContract({
    this.type,
    this.trialMonths,
    this.noticeMonths,
    this.monthlyGrossCents,
    this.weeklyHours,
    this.endsOn,
  });

  factory WorkContract.fromJson(Map<String, Object?> pJson) => WorkContract(
    type: ContractType.values.where((pOne) => pOne.name == pJson['type']).firstOrNull,
    trialMonths: pJson['trialMonths'] as int?,
    noticeMonths: pJson['noticeMonths'] as int?,
    monthlyGrossCents: pJson['monthlyGross'] as int?,
    weeklyHours: pJson['weeklyHours'] as int?,
    endsOn: dateFromJson(pJson['endsOn']),
  );

  final ContractType? type;
  final int? trialMonths;
  final int? noticeMonths;
  final int? monthlyGrossCents;

  /// Durée hebdomadaire en heures entières.
  final int? weeklyHours;

  /// Fin prévue d'un CDD.
  final DateTime? endsOn;

  bool get isEmpty =>
      type == null &&
      trialMonths == null &&
      noticeMonths == null &&
      monthlyGrossCents == null &&
      weeklyHours == null &&
      endsOn == null;

  Map<String, Object?> toJson() => {
    'type': ?type?.name,
    'trialMonths': ?trialMonths,
    'noticeMonths': ?noticeMonths,
    'monthlyGross': ?monthlyGrossCents,
    'weeklyHours': ?weeklyHours,
    if (endsOn != null) 'endsOn': dateToJson(endsOn!),
  };

  /// Fin de la période d'essai quand l'entrée est connue.
  DateTime? trialEnd(DateTime? pEnteredOn) {
    final vMonths = trialMonths;
    if (pEnteredOn == null || vMonths == null) {
      return null;
    }

    return DateTime(pEnteredOn.year, pEnteredOn.month + vMonths, pEnteredOn.day);
  }
}

const _numberWords = {
  'un': 1,
  'une': 1,
  'deux': 2,
  'trois': 3,
  'quatre': 4,
  'cinq': 5,
  'six': 6,
  'sept': 7,
  'huit': 8,
};

int? _count(String? pWord) => pWord == null ? null : int.tryParse(pWord) ?? _numberWords[pWord];

const _duration =
    r'(\d{1,2}|un|une|deux|trois|quatre|cinq|six|sept|huit)\s*\(?\d*\)?\s*(mois|semaines?)';
final _trial = RegExp("periode d'essai[^.]{0,80}?$_duration");
final _notice = RegExp("preavis[^.]{0,60}?$_duration");
final _salary = RegExp(
  r'(?:remuneration|salaire)[^.\n]{0,80}?(\d[\d .]*(?:,\d{1,2})?)\s*(?:€|euros?)'
  r'(?:\s*bruts?)?\s*(par mois|mensuel(?:s|le)?|/\s*mois|par an|annuel(?:s|le)?|/\s*an)',
);
final _hours = RegExp(
  r'(\d{2})(?:,\d+)?\s*(?:heures?|h)\s*(?:par semaine|/\s*semaine|hebdomadaires?)',
);
final _until = RegExp(r"jusqu'au\s+(\d{1,2})[/.](\d{1,2})[/.](\d{4})");

int? _months(RegExpMatch? pMatch) {
  final vCount = _count(pMatch?.group(1));
  if (vCount == null) {
    return null;
  }

  return pMatch!.group(2)!.startsWith('semaine') ? (vCount / 4).ceil() : vCount;
}

/// Lit le contrat dans [pText] ; null quand rien n'y est reconnu.
WorkContract? readWorkContract(String pText) {
  final vText = plainText(pText).replaceAll(RegExp(r"['’]"), "'");
  final vType = vText.contains('duree indeterminee') || RegExp(r'\bcdi\b').hasMatch(vText)
      ? ContractType.cdi
      : (vText.contains('duree determinee') || RegExp(r'\bcdd\b').hasMatch(vText)
            ? ContractType.cdd
            : null);
  final vSalary = _salary.firstMatch(vText);
  int? vMonthly;
  if (vSalary != null) {
    final vEuros = double.tryParse(vSalary.group(1)!.replaceAll(' ', '').replaceAll(',', '.'));
    if (vEuros != null && vEuros > 0) {
      final vYearly = vSalary.group(2)!.contains('an');
      vMonthly = (vEuros * 100 / (vYearly ? 12 : 1)).round();
    }
  }
  final vHours = int.tryParse(_hours.firstMatch(vText)?.group(1) ?? '');
  final vUntil = vType == ContractType.cdd ? _until.firstMatch(vText) : null;
  final vContract = WorkContract(
    type: vType,
    trialMonths: _months(_trial.firstMatch(vText)),
    noticeMonths: _months(_notice.firstMatch(vText)),
    monthlyGrossCents: vMonthly,
    weeklyHours: vHours != null && vHours >= 1 && vHours <= 48 ? vHours : null,
    endsOn: vUntil == null
        ? null
        : DateTime(
            int.parse(vUntil.group(3)!),
            int.parse(vUntil.group(2)!),
            int.parse(vUntil.group(1)!),
          ),
  );

  return vContract.isEmpty ? null : vContract;
}
