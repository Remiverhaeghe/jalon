/// Lecture d'un papier de voiture : la carte grise (première immatriculation, énergie, marque et
/// modèle) ou le procès-verbal d'un contrôle technique (date du contrôle). Ni plaque, ni numéro de
/// série, ni nom n'est gardé, et rien de lu n'est écrit dans un journal.
library;

import 'car.dart';
import 'tax_notice.dart';

typedef CarPaper = ({
  DateTime? firstRegistration,
  CarFuel? fuel,
  String name,
  DateTime? inspectionOn,
});

final _registrationDate = RegExp(
  r'date\s+de\s+(?:1ere|1re|premiere)\s+immatriculation[^0-9\n]{0,40}(\d{2})[/. ](\d{2})[/. ](\d{4})',
);
final _fuelCode = RegExp(r'\bp\.?\s?3\b[^\n]{0,70}?\b(es|go|eh|gh|el|ee|ge|gp|gn|gz|pl)\b');
final _brand = RegExp(r'\bd\.?\s?1\b\s*:?\s*(?:marque\s*:?\s*)?([a-z0-9][a-z0-9\-]{1,20})');
final _model = RegExp(
  r'\bd\.?\s?3\b\s*:?\s*(?:denomination\s+commerciale\s*:?\s*)?([a-z0-9][a-z0-9\- ]{0,22})',
);
final _inspectionDate = RegExp(
  r'date\s+(?:du|de)\s+(?:controle|visite)[^0-9\n]{0,30}(\d{2})[/. ](\d{2})[/. ](\d{4})',
);

DateTime? _date(RegExpMatch? pMatch) {
  if (pMatch == null) {
    return null;
  }
  final vDay = int.parse(pMatch.group(1)!);
  final vMonth = int.parse(pMatch.group(2)!);
  final vDate = DateTime(int.parse(pMatch.group(3)!), vMonth, vDay);

  return vDate.month == vMonth && vDate.day == vDay ? vDate : null;
}

CarFuel? _fuelOf(String pCode) => switch (pCode) {
  'go' || 'gh' => CarFuel.diesel,
  'es' || 'eh' => CarFuel.petrol,
  'ee' || 'ge' || 'pl' => CarFuel.hybridPlugin,
  'el' => CarFuel.electric,
  _ => CarFuel.gas,
};

String _title(String pWords) => pWords
    .trim()
    .split(RegExp(r'\s+'))
    .map((pWord) => '${pWord[0].toUpperCase()}${pWord.substring(1)}')
    .join(' ');

/// Ce que dit le texte [pText] d'une carte grise ou d'un contrôle technique ; null quand ce n'est
/// ni l'un ni l'autre ou que rien de sûr ne se lit.
CarPaper? readCarPaper(String pText) {
  final vFolded = foldKeepingLayout(pText);
  final vIsRegistration = RegExp(
    r'certificat\s+d.?immatriculation|carte\s+grise',
  ).hasMatch(vFolded);
  final vIsInspection = RegExp(r'controle\s+technique').hasMatch(vFolded);
  if (!vIsRegistration && !vIsInspection) {
    return null;
  }
  final vFirst = vIsRegistration ? _date(_registrationDate.firstMatch(vFolded)) : null;
  final vInspection = vIsInspection ? _date(_inspectionDate.firstMatch(vFolded)) : null;
  if (vFirst == null && vInspection == null) {
    return null;
  }
  final vCode = vIsRegistration ? _fuelCode.firstMatch(vFolded)?.group(1) : null;
  final vName = [
    if (vIsRegistration) ?_brand.firstMatch(vFolded)?.group(1),
    if (vIsRegistration) ?_model.firstMatch(vFolded)?.group(1),
  ].map(_title).join(' ');

  return (
    firstRegistration: vFirst,
    fuel: vCode == null ? null : _fuelOf(vCode),
    name: vName,
    inspectionOn: vInspection,
  );
}
