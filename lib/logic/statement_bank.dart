/// Banque d'un relevé, reconnue d'après son texte (nom, adresse du site, code BIC). Chaque banque
/// met ses relevés en page à sa façon : savoir laquelle on lit sert à le dire au journal et à
/// choisir la bonne lecture. Aucune donnée du client n'est lue ici, seulement le nom de la banque.
library;

/// Banques que l'on sait nommer ; [unknown] quand aucun repère n'est trouvé.
enum StatementBank {
  creditAgricole('credit-agricole', 'Crédit Agricole'),
  bnpParibas('bnp-paribas', 'BNP Paribas'),
  societeGenerale('societe-generale', 'Société Générale'),
  banquePostale('banque-postale', 'La Banque Postale'),
  lcl('lcl', 'LCL'),
  cic('cic', 'CIC'),
  creditMutuel('credit-mutuel', 'Crédit Mutuel'),
  caisseEpargne('caisse-epargne', "Caisse d'Épargne"),
  banquePopulaire('banque-populaire', 'Banque Populaire'),
  boursorama('boursorama', 'Boursorama'),
  hsbc('hsbc', 'HSBC'),
  ing('ing', 'ING'),
  fortuneo('fortuneo', 'Fortuneo'),
  helloBank('hello-bank', 'Hello bank'),
  n26('n26', 'N26'),
  revolut('revolut', 'Revolut'),
  qonto('qonto', 'Qonto'),
  unknown('inconnue', '');

  const StatementBank(this.id, this.label);

  /// Identifiant écrit dans le journal.
  final String id;

  /// Nom de la banque, tel qu'on l'écrit ; vide pour [unknown].
  final String label;

  /// La banque d'identifiant [pId] ; null quand il est inconnu.
  static StatementBank? fromId(Object? pId) {
    for (final vBank in values) {
      if (vBank.id == pId) {
        return vBank;
      }
    }

    return null;
  }
}

final _marks = <StatementBank, RegExp>{
  StatementBank.creditAgricole: RegExp(
    r'cr[ée]dit\s+agricole|credit-agricole|AGRIFRPP',
    caseSensitive: false,
  ),
  StatementBank.bnpParibas: RegExp(
    r'bnp\s*paribas|mabanque\.bnpparibas|BNPAFRPP',
    caseSensitive: false,
  ),
  StatementBank.societeGenerale: RegExp(
    r'soci[ée]t[ée]\s+g[ée]n[ée]rale|particuliers\.sg\.fr|SOGEFRPP',
    caseSensitive: false,
  ),
  StatementBank.banquePostale: RegExp(
    r'banque\s+postale|labanquepostale|PSSTFRPP',
    caseSensitive: false,
  ),
  StatementBank.lcl: RegExp(r'\bLCL\b|cr[ée]dit\s+lyonnais|CRLYFRPP'),
  StatementBank.cic: RegExp(
    r'\bCIC\b|\bC\.I\.C\.|CMCIFRPP|cic\.fr|cr[ée]dit\s+industriel\s+et\s+commercial',
    caseSensitive: false,
  ),
  StatementBank.creditMutuel: RegExp(
    r'cr[ée]dit\s+mutuel|creditmutuel|CMCIFR2A',
    caseSensitive: false,
  ),
  StatementBank.caisseEpargne: RegExp(r"caisse\s+d.[ée]pargne|CEPAFRPP", caseSensitive: false),
  StatementBank.banquePopulaire: RegExp(r'banque\s+populaire|CCBPFRPP', caseSensitive: false),
  StatementBank.boursorama: RegExp(r'boursorama|BOUSFRPP', caseSensitive: false),
  StatementBank.hsbc: RegExp(r'\bHSBC\b|CCFRFRPP'),
  StatementBank.ing: RegExp(r'\bING\s+(?:direct|bank)\b|INGBFRPP', caseSensitive: false),
  StatementBank.fortuneo: RegExp(r'fortuneo|FTNOFRP1', caseSensitive: false),
  StatementBank.helloBank: RegExp(r'hello\s*bank|BNPAFRPPXXX.*hello', caseSensitive: false),
  StatementBank.n26: RegExp(r'\bN26\b|NTSBDEB1'),
  StatementBank.revolut: RegExp(r'revolut|REVOFRP2', caseSensitive: false),
  StatementBank.qonto: RegExp(r'\bqonto\b|QNTOFRP1', caseSensitive: false),
};

/// Banque d'un relevé d'après les [pHead] premiers caractères de son texte (nom en en-tête, pied de
/// page) ; la banque la plus mentionnée l'emporte. [StatementBank.unknown] sans repère.
StatementBank detectBank(String pText, {int pHead = 6000}) {
  final vText = pText.length > pHead ? pText.substring(0, pHead) : pText;
  var vBest = StatementBank.unknown;
  var vMost = 0;
  for (final vEntry in _marks.entries) {
    final vCount = vEntry.value.allMatches(vText).length;
    if (vCount > vMost) {
      vMost = vCount;
      vBest = vEntry.key;
    }
  }

  // Les relevés du CIC (banque privée comprise) citent aussi le groupe Crédit Mutuel : le nom CIC
  // l'emporte dès qu'il figure
  if (vBest == StatementBank.creditMutuel && _marks[StatementBank.cic]!.hasMatch(vText)) {
    return StatementBank.cic;
  }

  return vBest;
}
