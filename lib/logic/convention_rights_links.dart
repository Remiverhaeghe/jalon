/// Les conventions dont l'appli reconnaît le nom sur un bulletin sans en relever les chiffres :
/// Branche ferroviaire, Bâtiment (ouvriers, ETAM, cadres), Industries chimiques, Plasturgie et
/// Industrie pharmaceutique. Pour chaque droit, la valeur légale est donnée en lien et la
/// convention s'ouvre sur sa page du Code du travail numérique : rien n'est avancé qu'on n'ait lu
/// dans le texte. Les chiffres de chaque convention viendront un à un, avec leur article.
library;

import 'convention_rights.dart';

const _base = 'https://code.travail.gouv.fr/convention-collective/';

String _plain(String pText) => pText
    .toLowerCase()
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[àâä]'), 'a')
    .replaceAll(RegExp('[ôö]'), 'o')
    .replaceAll(RegExp('[ûùü]'), 'u')
    .replaceAll(RegExp('[îï]'), 'i')
    .replaceAll("'", ' ')
    .replaceAll('’', ' ');

bool _idcc(String pText, int pNumber) =>
    RegExp('idcc\\s*:?\\s*$pNumber\\b|\\b$pNumber\\b\\s*-').hasMatch(pText) ||
    RegExp('^\\s*$pNumber\\s*\$').hasMatch(pText);

/// La page de la convention d'un poste, ou null quand la convention n'est pas l'une des cinq (ou
/// que celle du Bâtiment ne se distingue pas : ouvriers de plus ou moins de 10 salariés sans
/// précision). [pStatus] est le statut du bulletin (« Cadre », « ETAM », « Ouvrier »).
Uri? linkedConventionPage(String? pConvention, {String? pStatus}) {
  if (pConvention == null || pConvention.trim().isEmpty) {
    return null;
  }
  final vText = _plain(pConvention);
  if (vText.contains('ferroviaire') || _idcc(vText, 3217)) {
    return Uri.parse('${_base}3217-branche-ferroviaire');
  }
  if (vText.contains('industries chimiques') || _idcc(vText, 44)) {
    return Uri.parse('${_base}44-industries-chimiques-et-connexes');
  }
  if (vText.contains('plasturgie') || _idcc(vText, 292)) {
    return Uri.parse('${_base}292-plasturgie');
  }
  if (vText.contains('pharmaceutique') || _idcc(vText, 176)) {
    return Uri.parse('${_base}176-industrie-pharmaceutique');
  }
  if (_idcc(vText, 2609)) {
    return Uri.parse('${_base}2609-batiment-etam');
  }
  if (_idcc(vText, 2420)) {
    return Uri.parse('${_base}2420-batiment-cadres');
  }
  if (_idcc(vText, 1596)) {
    return Uri.parse('${_base}1596-batiment-ouvriers-entreprises-occupant-jusqua-10-salaries');
  }
  if (_idcc(vText, 1597)) {
    return Uri.parse('${_base}1597-batiment-ouvriers-entreprises-occupant-plus-de-10-salaries');
  }
  if (!vText.contains('batiment')) {
    return null;
  }
  final vAll = '$vText ${_plain(pStatus ?? '')}';
  if (vAll.contains('etam')) {
    return Uri.parse('${_base}2609-batiment-etam');
  }
  if (vAll.contains('cadre')) {
    return Uri.parse('${_base}2420-batiment-cadres');
  }
  if (vAll.contains('ouvrier')) {
    if (vAll.contains('jusqu')) {
      return Uri.parse('${_base}1596-batiment-ouvriers-entreprises-occupant-jusqua-10-salaries');
    }
    if (vAll.contains('plus de 10')) {
      return Uri.parse('${_base}1597-batiment-ouvriers-entreprises-occupant-plus-de-10-salaries');
    }
  }

  return null;
}

Uri _law(String pArticle) => Uri.parse('https://code.travail.gouv.fr/code-du-travail/$pArticle');

/// Les droits d'une convention reconnue mais non relevée : la loi en lien, la convention sur sa page.
List<ConventionRight> linkedConventionRights(Uri pPage) {
  ConventionRight right(RightKey pKey, RightGroup pGroup, Uri pLaw, {RightValue? pLawValue}) =>
      ConventionRight(
        key: pKey,
        group: pGroup,
        law: pLawValue,
        verdict: RightVerdict.lawLink,
        conventionUrl: pPage,
        lawUrl: pLaw,
      );

  return [
    right(
      RightKey.paidLeave,
      RightGroup.leave,
      _law('l3141-3'),
      pLawValue: const RightValue(RightUnit.days, 30, 0, DayKind.workable),
    ),
    right(RightKey.marriage, RightGroup.family, _law('l3142-1')),
    right(RightKey.birth, RightGroup.family, _law('l3142-1')),
    right(RightKey.mourningSpouse, RightGroup.family, _law('l3142-1')),
    right(RightKey.mourningParent, RightGroup.family, _law('l3142-1')),
    right(RightKey.sickPay, RightGroup.health, _law('l1226-1')),
    right(RightKey.maternity, RightGroup.health, _law('l1225-17')),
    right(RightKey.trialPeriod, RightGroup.leaving, _law('l1221-19')),
    right(RightKey.notice, RightGroup.leaving, _law('l1234-1')),
    right(
      RightKey.dismissalPay,
      RightGroup.leaving,
      Uri.parse('https://www.service-public.gouv.fr/particuliers/vosdroits/F987'),
    ),
  ];
}
