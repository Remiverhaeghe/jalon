/// Compte d'un relevé, lu dans son texte : le type (compte courant, livret…) et le numéro, d'après
/// « n° de compte » ou, à défaut, l'IBAN. Sert à classer les relevés d'une même banque par compte.
/// Le numéro reste sur le téléphone, dans le nom du compte ; il n'est jamais écrit au journal.
library;

// « Compte courant n° 00012345678 », « N° de compte : 00012345678 », « Compte n° 0001 2345678 »
final _numbered = [
  RegExp(
    r'compte(?:\s+[a-zàâäéèêëîïôöùûü]+){0,2}\s*n\s*[°ºo˚]\s*:?\s*(\d[\d ]{5,20}\d)',
    caseSensitive: false,
  ),
  RegExp(
    r'n\s*[°ºo˚]\s*(?:de\s+)?compte\s*:?\s*([0-9A-Z][0-9A-Z ]{5,20}[0-9A-Z])',
    caseSensitive: false,
  ),
  RegExp(r'num[ée]ro\s+de\s+compte\s*:?\s*(\d[\d ]{5,20}\d)', caseSensitive: false),
];

// IBAN français : FR76 + 5 chiffres banque + 5 guichet + 11 caractères de compte + 2 de clé
final _iban = RegExp(r'\bFR\d{2}(?:\s?[0-9A-Z]{4}){5}\s?[0-9A-Z]{3}\b');

final _type = RegExp(
  r'\b(compte\s+(?:courant|joint|ch[èe]ques?|de\s+d[ée]p[ôo]ts?|titres?|professionnel|pro)|'
  r"livret\s+(?:a|b|jeune|d.[ée]pargne\s+populaire|de\s+d[ée]veloppement\s+durable(?:\s+et\s+solidaire)?)|"
  r"plan\s+d.[ée]pargne\s+logement)\b",
  caseSensitive: false,
);

String _capital(String pText) {
  final vText = pText.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  final vCapital = vText.isEmpty ? vText : '${vText[0].toUpperCase()}${vText.substring(1)}';

  // « Livret a » s'écrit « Livret A »
  return vCapital.replaceFirstMapped(
    RegExp(r'^(Livret) ([ab])$'),
    (pM) => '${pM[1]} ${pM[2]!.toUpperCase()}',
  );
}

/// Numéro de compte du texte [pText], sans espace ; null quand rien ne le donne.
String? _number(String pText) {
  for (final vPattern in _numbered) {
    final vMatch = vPattern.firstMatch(pText);
    if (vMatch != null) {
      final vDigits = vMatch[1]!.replaceAll(' ', '').toUpperCase();
      if (vDigits.length >= 7) {
        return vDigits;
      }
    }
  }
  if (_iban.firstMatch(pText) case final RegExpMatch vIban) {
    final vCompact = vIban[0]!.replaceAll(RegExp(r'\s'), '');

    return vCompact.substring(14, 25);
  }

  return null;
}

/// Compte du relevé d'après les [pHead] premiers caractères de [pText], écrit « Compte courant
/// 00012345678 » ; seulement le numéro quand le type n'est pas lu ; null sans numéro.
String? detectAccount(String pText, {int pHead = 6000}) {
  final vText = pText.length > pHead ? pText.substring(0, pHead) : pText;
  final vNumber = _number(vText);
  if (vNumber == null) {
    return null;
  }
  final vType = _type.firstMatch(vText)?[1];

  return vType == null ? vNumber : '${_capital(vType)} $vNumber';
}
