/// Format d'échange d'une offre d'emploi (`docs/echange-offre.md`) : un petit fichier JSON qu'un
/// outil du PC, comme Tremplin, pose dans le dossier `a-envoyer` et que Jalon reprend dans
/// « Et si j'allais ailleurs… ». Tout est vérifié : une valeur hors plage est ignorée.
library;

import 'dart:convert';

import 'offer_reader.dart';

/// Valeur du champ `format` d'un fichier d'offre.
const offerExchangeFormat = 'jalon-offre';

/// Nombre de compétences gardées, et longueur d'un nom de compétence ou d'offre.
const offerExchangeMaxSkills = 20;
const offerExchangeMaxSkillLength = 30;
const offerExchangeMaxNameLength = 80;

int? _cents(Object? pEuros, {required int pMin, required int pMax}) {
  if (pEuros is! num || !pEuros.isFinite) {
    return null;
  }
  final vCents = (pEuros * 100).round();

  return vCents >= pMin && vCents <= pMax ? vCents : null;
}

int? _within(Object? pValue, int pMin, int pMax) =>
    pValue is int && pValue >= pMin && pValue <= pMax ? pValue : null;

String _short(String pName) => pName.length <= offerExchangeMaxNameLength
    ? pName
    : pName.substring(0, offerExchangeMaxNameLength);

/// Lit le texte d'un fichier d'offre ; null quand ce n'en est pas un ou qu'il ne dit rien d'utile.
OfferGuess? readOfferExchange(String pJson) {
  final Object? vRaw;
  try {
    vRaw = jsonDecode(pJson);
  } on FormatException {
    return null;
  }
  if (vRaw is! Map<String, Object?> || vRaw['format'] != offerExchangeFormat) {
    return null;
  }
  final vName = vRaw['name'];
  final vSkills = vRaw['skills'];
  final vGuess = OfferGuess(
    annualCents: _cents(vRaw['annualGross'], pMin: 1000000, pMax: 50000000),
    months: vRaw['months'] == 13 ? 13 : null,
    percent: _within(vRaw['percent'], 10, 99),
    leaveDays: _within(vRaw['leaveDays'], 20, 60),
    benefitsCents: _cents(vRaw['benefitsMonthly'], pMin: 1, pMax: 500000),
    name: vName is String && vName.trim().isNotEmpty ? _short(vName.trim()) : null,
    skills: [
      if (vSkills is List<Object?>)
        for (final vSkill in vSkills)
          if (vSkill is String &&
              vSkill.trim().isNotEmpty &&
              vSkill.trim().length <= offerExchangeMaxSkillLength)
            vSkill.trim(),
    ].take(offerExchangeMaxSkills).toList(),
  );

  return vGuess.isEmpty ? null : vGuess;
}
