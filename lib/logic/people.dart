import 'item.dart';

/// Lien d'une personne avec celle qu'on accompagne. Banque, locataire, bailleur et professionnel
/// sont des contacts : ils ne font pas partie du foyer.
enum PersonRole {
  concerned,
  parent,
  sibling,
  spouse,
  child,
  family,
  friend,
  banker,
  tenant,
  landlord,
  professional,
  other,
}

/// Vrai pour un contact (banque, locataire, bailleur, professionnel) qui n'est pas du foyer.
bool isContactRole(PersonRole pRole) => switch (pRole) {
  PersonRole.banker ||
  PersonRole.tenant ||
  PersonRole.landlord ||
  PersonRole.professional => true,
  _ => false,
};

/// Une fiche d'identité pour remplir les dossiers sans tout retaper : nom, naissance, adresse,
/// téléphones. Tout reste sur le téléphone.
class Person {
  const Person({
    required this.id,
    required this.role,
    this.lastName = '',
    this.firstName = '',
    this.birthDate,
    this.birthPlace = '',
    this.address = '',
    this.phone = '',
    this.mobile = '',
    this.email = '',
  });

  final String id;
  final PersonRole role;
  final String lastName;
  final String firstName;
  final DateTime? birthDate;
  final String birthPlace;
  final String address;
  final String phone;
  final String mobile;
  final String email;

  /// Nombre d'infos qui manquent à la fiche : adresse, naissance, un téléphone, un e-mail.
  int get missingCount =>
      (address.trim().isEmpty ? 1 : 0) +
      (birthDate == null ? 1 : 0) +
      (phone.trim().isEmpty && mobile.trim().isEmpty ? 1 : 0) +
      (email.trim().isEmpty ? 1 : 0);

  /// « Prénom NOM », ou ce qui est saisi si l'un des deux manque.
  String get displayName => [
    firstName.trim(),
    lastName.trim().toUpperCase(),
  ].where((pPart) => pPart.isNotEmpty).join(' ');

  Map<String, Object?> toJson() => {
    'id': id,
    'role': role.name,
    if (lastName.isNotEmpty) 'last': lastName,
    if (firstName.isNotEmpty) 'first': firstName,
    if (birthDate != null) 'birth': dateToJson(birthDate!),
    if (birthPlace.isNotEmpty) 'place': birthPlace,
    if (address.isNotEmpty) 'address': address,
    if (phone.isNotEmpty) 'phone': phone,
    if (mobile.isNotEmpty) 'mobile': mobile,
    if (email.isNotEmpty) 'email': email,
  };

  static Person? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    if (vId is! String || vId.isEmpty) {
      return null;
    }
    String text(String pKey) => pJson[pKey] is String ? pJson[pKey]! as String : '';

    return Person(
      id: vId,
      role: PersonRole.values.asNameMap()[pJson['role']] ?? PersonRole.other,
      lastName: text('last'),
      firstName: text('first'),
      birthDate: dateFromJson(pJson['birth']),
      birthPlace: text('place'),
      address: text('address'),
      phone: text('phone'),
      mobile: text('mobile'),
      email: text('email'),
    );
  }
}

List<Person> peopleFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vRaw in pJson)
      if (Person.fromJson(vRaw) case final Person vPerson) vPerson,
];

List<Object?> peopleToJson(List<Person> pPeople) => [
  for (final vPerson in pPeople) vPerson.toJson(),
];

/// Les fiches rangées par lien (la personne concernée d'abord), puis par ordre de saisie.
List<Person> sortedPeople(List<Person> pPeople) {
  final rSorted = [...pPeople];
  rSorted.sort((pA, pB) => pA.role.index.compareTo(pB.role.index));

  return rSorted;
}

/// Lit « jj/mm/aaaa » (ou avec des tirets ou des points) ; null si ce n'est pas un vrai jour.
DateTime? parseFrenchDate(String pText) {
  final vMatch = RegExp(r'^\s*(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{4})\s*$').firstMatch(pText);
  if (vMatch == null) {
    return null;
  }
  final vDay = int.parse(vMatch[1]!);
  final vMonth = int.parse(vMatch[2]!);
  final vYear = int.parse(vMatch[3]!);
  final vDate = DateTime(vYear, vMonth, vDay);

  return vDate.year == vYear && vDate.month == vMonth && vDate.day == vDay ? vDate : null;
}

/// « jj/mm/aaaa ».
String formatFrenchDate(DateTime pDate) =>
    '${pDate.day.toString().padLeft(2, '0')}/${pDate.month.toString().padLeft(2, '0')}/'
    '${pDate.year.toString().padLeft(4, '0')}';
