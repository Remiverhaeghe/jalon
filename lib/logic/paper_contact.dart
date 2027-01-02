/// Coordonnées de la personne lues sur un papier (adresse du destinataire, naissance), pour
/// remplir sa fiche contact. Lu seulement sur le téléphone ; rien de lu n'est écrit dans un journal.
/// Seule l'adresse placée juste sous le nom du destinataire est prise, et le téléphone ou l'e-mail
/// seulement quand le papier dit « votre » : les coordonnées de la banque ou de l'employeur
/// (téléphone, e-mail, siège) ne sont jamais lues.
library;

import 'owner_match.dart';
import 'papers.dart';
import 'people.dart';

class PaperContact {
  const PaperContact({
    this.address = '',
    this.birthDate,
    this.birthPlace = '',
    this.phone = '',
    this.mobile = '',
    this.email = '',
  });

  final String address;
  final DateTime? birthDate;
  final String birthPlace;

  /// Téléphone fixe, portable et e-mail, lus seulement quand le papier les donne comme ceux de la
  /// personne (« Votre téléphone : … ») : ceux de la banque ou de l'employeur ne sont jamais pris.
  final String phone;
  final String mobile;
  final String email;

  bool get isEmpty =>
      address.isEmpty &&
      birthDate == null &&
      birthPlace.isEmpty &&
      phone.isEmpty &&
      mobile.isEmpty &&
      email.isEmpty;
}

final _salutationLine = RegExp(
  r'^[ \t]*(?:Monsieur|MONSIEUR|Madame|MADAME|Mademoiselle|MADEMOISELLE|M OU MME|M ET MME|'
  r'MME OU M|Mme|MME|Mlle|MLLE|Mr|MR|M\.?)[ \t]+[A-ZÀ-ÖØ-Þ]',
);

final _street = RegExp(
  r'^[ \t]*\d{1,4}(?:[ \t]?(?:bis|ter|BIS|TER))?[ ,]+(?:rue|RUE|Rue|avenue|AVENUE|Avenue|av\.|AV\.|'
  r'boulevard|BOULEVARD|Boulevard|bd|BD|chemin|CHEMIN|Chemin|impasse|IMPASSE|Impasse|'
  r'all[ée]e|ALL[ÉE]E|Allée|place|PLACE|Place|route|ROUTE|Route|square|SQUARE|Square|quai|QUAI|'
  r'Quai|cours|COURS|Cours|passage|PASSAGE|Passage|r[ée]sidence|R[ÉE]SIDENCE|Résidence|'
  r'lotissement|LOTISSEMENT|Lotissement)\b[^\n]{2,70}$',
);

final _postal = RegExp(r"^[ \t]*(\d{5})[ \t]+([A-ZÀ-ÖØ-Þ][A-Za-zÀ-ÖØ-öø-ÿ' \-]{1,40})[ \t]*$");

String _city(String pCity) => pCity
    .trim()
    .split(RegExp(r'[ \t]+'))
    .map(
      (pWord) => pWord
          .split('-')
          .map(
            (pPart) => pPart.isEmpty
                ? pPart
                : '${pPart[0].toUpperCase()}${pPart.substring(1).toLowerCase()}',
          )
          .join('-'),
    )
    .join(' ');

/// Adresse de la rue et ville sous la ligne du destinataire (cinq lignes au plus après lui).
String _addressBelowName(List<String> pLines) {
  for (var vIndex = 0; vIndex < pLines.length; vIndex++) {
    if (!_salutationLine.hasMatch(pLines[vIndex])) {
      continue;
    }
    final vEnd = vIndex + 6 < pLines.length ? vIndex + 6 : pLines.length;
    for (var vStreet = vIndex + 1; vStreet < vEnd; vStreet++) {
      if (!_street.hasMatch(pLines[vStreet])) {
        continue;
      }
      for (var vTown = vStreet + 1; vTown < vEnd + 1 && vTown < pLines.length; vTown++) {
        final vMatch = _postal.firstMatch(pLines[vTown]);
        if (vMatch != null) {
          return '${pLines[vStreet].trim()}, ${vMatch[1]} ${_city(vMatch[2]!)}';
        }
      }
    }
  }

  return '';
}

final _born = RegExp(
  r'n[ée]{1,2}(?:\(e\))?[ \t]+le[ \t]+(\d{1,2}[/.\-]\d{1,2}[/.\-]\d{4})'
  r"(?:[ \t]+[àa][ \t]+([A-ZÀ-ÖØ-Þ][A-Za-zÀ-ÖØ-öø-ÿ'\-]+(?:[ \t]+[A-ZÀ-ÖØ-Þ][A-Za-zÀ-ÖØ-öø-ÿ'\-]+)?))?",
  caseSensitive: false,
);

final _birthLabel = RegExp(
  r"(?:lieu[ \t]+de[ \t]+naissance)[ \t]*(?:/[ \t]*place[ \t]+of[ \t]+birth)?[ \t]*[:/]?[ \t]*\n?[ \t]*"
  r"([A-Za-zÀ-ÖØ-öø-ÿ'\-]+(?:[ \t]+[A-Za-zÀ-ÖØ-öø-ÿ'\-]+)?)",
  caseSensitive: false,
);

final _birthDateLabel = RegExp(
  r'(?:date[ \t]+de[ \t]+naissance|date[ \t]+of[ \t]+birth)[ \t]*[:/]?[ \t]*\n?[ \t]*'
  r'(\d{1,2}[ /.\-]\d{1,2}[ /.\-]\d{4})',
  caseSensitive: false,
);

final _ownPhone = RegExp(
  r'(?:votre|vos|mon|ma)[ \t]+(?:num[ée]ro[ \t]+de[ \t]+)?(?:t[ée]l[ée]phone|t[ée]l\.?|portable|mobile)'
  r'[^\n\d]{0,25}((?:\+33|0033|0)[ \t.]?[1-9](?:[ \t.]?\d{2}){4})(?!\d)',
  caseSensitive: false,
);

final _ownEmail = RegExp(
  r'(?:votre|vos|mon|ma)[ \t]+(?:adresse[ \t]+)?(?:e-?mail|mail|courriel)[^\n@]{0,25}?'
  r'([A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,})',
  caseSensitive: false,
);

/// « 06 12 34 56 78 » depuis « +33 6 12 34 56 78 », « 06.12.34.56.78 » ou collé.
String _formatPhone(String pRaw) {
  var vDigits = pRaw.replaceAll(RegExp(r'[^0-9]'), '');
  if (vDigits.startsWith('0033')) {
    vDigits = '0${vDigits.substring(4)}';
  } else if (vDigits.startsWith('33') && vDigits.length == 11) {
    vDigits = '0${vDigits.substring(2)}';
  }

  return [
    for (var vAt = 0; vAt < vDigits.length; vAt += 2) vDigits.substring(vAt, vAt + 2),
  ].join(' ');
}

/// Coordonnées lues sur le texte brut [pText] ; vide quand rien n'est sûr.
PaperContact readPaperContact(String pText) {
  final vAddress = _addressBelowName(pText.split(RegExp(r'\r?\n')));
  DateTime? vBirth;
  var vPlace = '';
  final vBorn = _born.firstMatch(pText);
  if (vBorn != null) {
    vBirth = parseFrenchDate(vBorn[1]!);
    vPlace = vBorn[2] == null ? '' : _city(vBorn[2]!);
  }
  vBirth ??= switch (_birthDateLabel.firstMatch(pText)) {
    final RegExpMatch vMatch => parseFrenchDate(vMatch[1]!.replaceAll(' ', '/')),
    null => null,
  };
  if (vPlace.isEmpty) {
    vPlace = switch (_birthLabel.firstMatch(pText)) {
      // Un lieu s'écrit avec une majuscule : « Place of » ou une phrase n'en est pas un.
      final RegExpMatch vMatch when vMatch[1]![0] == vMatch[1]![0].toUpperCase() => _city(
        vMatch[1]!,
      ),
      _ => '',
    };
  }

  final vPhone = switch (_ownPhone.firstMatch(pText)) {
    final RegExpMatch vMatch => _formatPhone(vMatch[1]!),
    null => '',
  };
  final vMobile = vPhone.startsWith('06') || vPhone.startsWith('07');

  return PaperContact(
    address: vAddress,
    birthDate: vBirth,
    birthPlace: vPlace,
    phone: vMobile ? '' : vPhone,
    mobile: vMobile ? vPhone : '',
    email: _ownEmail.firstMatch(pText)?[1] ?? '',
  );
}

final _anyPhone = RegExp(r'(?<!\d)((?:\+33|0033|0)[ \t.]?[1-9](?:[ \t.]?\d{2}){4})(?!\d)');
final _anyEmail = RegExp(r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}');

/// Téléphone et e-mail d'une personne qui n'est pas du foyer (conseillère, notaire…), lus sur les
/// lignes de son nom (la sienne, une avant, trois après) : ce sont les siens, pas ceux de
/// l'établissement. Vide quand le nom n'est pas sur une ligne ou que rien ne le suit.
PaperContact readNearbyContact(String pText, String pName) {
  final vWords = nameWords(pName);
  final vLines = pText.split(RegExp(r'\r?\n'));
  for (var vAt = 0; vAt < vLines.length; vAt++) {
    if (vWords.isEmpty || !nameWords(vLines[vAt]).containsAll(vWords)) {
      continue;
    }
    final vFrom = vAt > 0 ? vAt - 1 : 0;
    final vTo = vAt + 4 < vLines.length ? vAt + 4 : vLines.length;
    final vWindow = vLines.sublist(vFrom, vTo).join('\n');
    final vPhone = switch (_anyPhone.firstMatch(vWindow)) {
      final RegExpMatch vMatch => _formatPhone(vMatch[1]!),
      null => '',
    };
    final vMobile = vPhone.startsWith('06') || vPhone.startsWith('07');

    return PaperContact(
      phone: vMobile ? '' : vPhone,
      mobile: vMobile ? vPhone : '',
      email: _anyEmail.firstMatch(vWindow)?[0] ?? '',
    );
  }

  return const PaperContact();
}

/// Fiche [pPerson] complétée par [pContact] : seuls les champs vides se remplissent, rien de saisi
/// n'est écrasé.
Person completePerson(Person pPerson, PaperContact pContact) => Person(
  id: pPerson.id,
  role: pPerson.role,
  lastName: pPerson.lastName,
  firstName: pPerson.firstName,
  birthDate: pPerson.birthDate ?? pContact.birthDate,
  birthPlace: pPerson.birthPlace.isEmpty ? pContact.birthPlace : pPerson.birthPlace,
  address: pPerson.address.isEmpty ? pContact.address : pPerson.address,
  phone: pPerson.phone.isEmpty ? pContact.phone : pPerson.phone,
  mobile: pPerson.mobile.isEmpty ? pContact.mobile : pPerson.mobile,
  email: pPerson.email.isEmpty ? pContact.email : pPerson.email,
);

String _key(String pName) {
  final vWords = pName.toLowerCase().split(RegExp(r'[ \t]+'))..sort();

  return vWords.join(' ');
}

/// La fiche qui porte le nom [pName] (dans un sens ou dans l'autre), ou null.
Person? personNamed(List<Person> pPeople, String pName) {
  final vKey = _key(pName.trim());
  for (final vPerson in pPeople) {
    if (_key('${vPerson.firstName.trim()} ${vPerson.lastName.trim()}') == vKey) {
      return vPerson;
    }
  }

  return null;
}

/// Nouvelle fiche au nom [pName] (« Prénom Nom ») avec les coordonnées lues.
Person newPerson(
  String pId,
  String pName,
  PaperContact pContact, {
  PersonRole pRole = PersonRole.other,
}) {
  final vWords = pName.trim().split(RegExp(r'[ \t]+'));

  return completePerson(
    Person(
      id: pId,
      role: pRole,
      firstName: vWords.first,
      lastName: vWords.skip(1).join(' '),
    ),
    pContact,
  );
}

/// Le dossier de papiers qui porte le nom de la fiche [pPerson] (dans un sens ou dans l'autre).
PaperFolder? folderOfPerson(List<PaperFolder> pFolders, Person pPerson) {
  final vKey = _key('${pPerson.firstName.trim()} ${pPerson.lastName.trim()}');
  if (vKey.trim().isEmpty) {
    return null;
  }
  for (final vFolder in pFolders) {
    if (_key(vFolder.name.trim()) == vKey) {
      return vFolder;
    }
  }

  return null;
}
