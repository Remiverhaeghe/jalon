/// Personne dont le nom figure sur un papier (avis d'impôt, relevé, bulletin, carte d'identité),
/// pour proposer son dossier quand il n'existe pas encore. Lu seulement sur le téléphone ; un nom
/// n'est jamais écrit dans un journal.
library;

import 'owner_match.dart';

const _letter = r"[A-Za-zÀ-ÖØ-öø-ÿ'’\-]";
const _cap = r"[A-ZÀ-ÖØ-Þ]";

/// « M », « Mme », « Monsieur »… suivis de deux ou trois mots à majuscule sur la même ligne.
final _salutation = RegExp(
  '(?:^|[\\n\\t ])(?:Monsieur|MONSIEUR|Madame|MADAME|Mademoiselle|MADEMOISELLE|M OU MME|M ET MME|'
  'MME OU M|Mme|MME|Mlle|MLLE|Mr|MR|M\\.?)[ \\t]+'
  '($_cap$_letter+(?:[ \\t]+$_cap$_letter+){1,2})(?=[ \\t]*(?:\\r?\\n|\$|,)|[ \\t]+(?:ET|OU|et|ou)[ \\t])',
);

/// Mots qui font de la ligne autre chose qu'un nom de personne.
const _notNames = {
  'le',
  'la',
  'les',
  'directeur',
  'directrice',
  'responsable',
  'president',
  'présidente',
  'président',
  'banque',
  'societe',
  'société',
  'service',
  'madame',
  'monsieur',
  'de',
  'du',
  'des',
  'cher',
  'chere',
  'chère',
};

String _title(String pWord) {
  if (pWord.isEmpty) {
    return pWord;
  }

  return pWord
      .split('-')
      .map(
        (pPart) =>
            pPart.isEmpty ? pPart : '${pPart[0].toUpperCase()}${pPart.substring(1).toLowerCase()}',
      )
      .join('-');
}

String _titled(String pName) => pName.trim().split(RegExp(r'[ \t]+')).map(_title).join(' ');

bool _plausible(String pName) {
  final vWords = pName.toLowerCase().split(RegExp(r'[ \t]+'));

  return vWords.length >= 2 && !vWords.any(_notNames.contains);
}

/// Valeur qui suit l'étiquette [pLabel] (même ligne après « : » ou ligne suivante), en majuscules
/// ou en casse de nom.
String? _afterLabel(String pText, RegExp pLabel) {
  final vMatch = pLabel.firstMatch(pText);
  if (vMatch == null) {
    return null;
  }
  final vRest = pText.substring(vMatch.end);
  final vValue = RegExp(
    '^[ \\t:/]*(?:\\r?\\n[ \\t]*)?($_cap$_letter+(?:[ \\t]+$_cap$_letter+)?)',
  ).firstMatch(vRest);

  return vValue?.group(1);
}

final _surname = RegExp(
  r'(?:^|\n)[ \t]*NOM(?:[ \t]*/[ \t]*Surname)?[ \t]*(?=[:\n\r])',
  caseSensitive: false,
);

/// « Nom d'usage » : le nom que la personne porte au quotidien, préféré au nom de naissance.
final _usageSurname = RegExp(
  r"(?:^|\n)[ \t]*NOM[ \t]+D['’]USAGE(?:[ \t]*/[ \t]*[A-Za-z' ]+)?[ \t]*(?=[:\n\r])",
  caseSensitive: false,
);
final _given = RegExp(
  r'(?:^|\n)[ \t]*PR[ÉE]NOMS?(?:\(S\))?(?:[ \t]*/[ \t]*Given names?)?[ \t]*(?=[:\n\r])',
  caseSensitive: false,
);

/// Nom de la personne lu sur le texte brut [pText], « Prénom Nom » ou « Nom Prénom » selon l'ordre
/// du papier, en casse de nom ; null quand rien ne ressemble à un nom de personne.
String? readPaperPerson(String pText) {
  final vSalutation = _salutation.firstMatch(pText)?.group(1);
  if (vSalutation != null && _plausible(vSalutation)) {
    return _titled(vSalutation);
  }
  final vSurname = _afterLabel(pText, _usageSurname) ?? _afterLabel(pText, _surname);
  final vGiven = _afterLabel(pText, _given);
  if (vSurname != null && vGiven != null) {
    final vFirst = vGiven.split(RegExp(r'[ \t]+')).first;
    final vName = '$vFirst $vSurname';
    if (_plausible(vName)) {
      return _titled(vName);
    }
  }

  return _fromMachineZone(pText);
}

/// Ligne de nom de la zone lisible à la machine d'un passeport ou d'une carte d'identité
/// (« DUPONT<<JEAN<MARC<<<< », précédée de « P<FRA » sur un passeport) : « Jean Dupont ». Une ligne
/// avec un chiffre est une ligne de numéros, pas de nom.
String? _fromMachineZone(String pText) {
  for (final vLine in pText.split(RegExp(r'[\r\n]+'))) {
    final vClean = vLine.replaceAll(RegExp(r'\s'), '');
    if (!vClean.contains('<<') || RegExp(r'\d').hasMatch(vClean)) {
      continue;
    }
    final vBody = vClean.replaceFirst(RegExp(r'^[A-Z]<[A-Z]{3}'), '');
    final vParts = vBody.split('<<');
    if (vParts.length < 2 || !RegExp(r'^[A-Z<]+$').hasMatch(vBody)) {
      continue;
    }
    final vSurname = vParts.first.replaceAll('<', ' ').trim();
    final vGivenNames = vParts[1].replaceAll('<', ' ').trim();
    if (vSurname.isEmpty || vGivenNames.isEmpty) {
      continue;
    }
    final vName = '${vGivenNames.split(' ').first} $vSurname';

    return _plausible(vName) ? _titled(vName) : null;
  }

  return null;
}

/// Les deux premiers noms lus sur le papier : un compte joint ou un avis d'impôt à deux noms en
/// porte deux, « M DUPONT Jean ET MME MARTIN Anne ». Le premier est celui de [readPaperPerson].
List<String> readPaperPeople(String pText) {
  final vHead = pText.length > 2000 ? pText.substring(0, 2000) : pText;
  final vNames = <String>[];
  for (final vMatch in _salutation.allMatches(vHead)) {
    final vRaw = vMatch.group(1)!;
    if (!_plausible(vRaw)) {
      continue;
    }
    final vName = _titled(vRaw);
    if (!vNames.any((pOther) => sameName(pOther, vName))) {
      vNames.add(vName);
    }
    if (vNames.length == 2) {
      break;
    }
  }
  final vFirst = readPaperPerson(pText);
  if (vFirst != null && !vNames.any((pOther) => sameName(pOther, vFirst))) {
    vNames.insert(0, vFirst);
  }

  return vNames.take(2).toList();
}
