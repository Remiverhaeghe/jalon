/// Lecture d'un papier importé : à partir de son texte, sa sorte, son mois et la personne à qui il
/// appartient, pour le ranger dans le bon dossier. Règles simples et lisibles, les mêmes que le
/// Classeur du PC (`tool/classeur/regles.py`) : des mots-clés par sorte, des dates en chiffres ou
/// en lettres, le nom du dossier cherché dans le texte.
library;

import 'identity_reader.dart';
import 'home_insurance_reader.dart';
import 'income_tax_settlement.dart';
import 'invoice_reader.dart';
import 'loan_contract_reader.dart';
import 'subscription_contract.dart';
import 'loan_schedule_reader.dart';
import 'life_insurance_costs_reader.dart';
import 'life_insurance_reader.dart';
import 'car_paper_reader.dart';
import 'contact_role.dart';
import 'paper_contact.dart';
import 'paper_person.dart';
import 'papers.dart';
import 'payslip_reader.dart';
import 'property_tax_reader.dart';
import 'payslips.dart';
import 'tax_notice.dart';
import 'text_quality.dart';
import 'product_sheet.dart';
import 'payslip_job.dart';
import 'work_contract.dart';
import 'account_holding.dart';
import 'statement_findings.dart';
import 'statement_pdf.dart' show BalanceCheck, checkLayoutBalances;
import 'statement_text.dart';
import 'rent_receipt_reader.dart';
import 'savings_statement_reader.dart';
import 'bill_coherence.dart';
import 'energy_cheque_reader.dart';
import 'pension_reader.dart';

/// Mots-clés de chaque sorte, écrits sans accent ni majuscule.
const paperKeywords = <PaperKind, List<String>>{
  PaperKind.payslip: [
    'bulletin de paie',
    'bulletin de salaire',
    'salaire brut',
    'net a payer avant impot',
    'net social',
    'cotisations salariales',
  ],
  PaperKind.rentReceipt: ['quittance de loyer', 'quittance', "avis d'echeance loyer"],
  PaperKind.energyBill: [
    'edf',
    'engie',
    'totalenergies',
    'kwh',
    'electricite',
    'consommation de gaz',
    'point de livraison',
  ],
  PaperKind.phoneBill: [
    'free mobile',
    'freebox',
    'orange',
    'sfr',
    'bouygues telecom',
    'sosh',
    'forfait mobile',
    'abonnement internet',
    'box internet',
  ],
  PaperKind.bankStatement: [
    'releve de compte',
    'extrait de compte',
    'releve bancaire',
    'solde crediteur',
    'solde debiteur',
    'ancien solde',
    'nouveau solde',
    // Les colonnes et l'en-tête d'un relevé pèsent plus que les noms de commerçants des opérations
    // (un « ENGIE » ou un « ORANGE » dans la liste ne fait pas une facture)
    'releve et informations bancaires',
    'date valeur',
    'debit euros',
    'credit euros',
  ],
  PaperKind.taxNotice: [
    "avis d'impot",
    'impot sur le revenu',
    'taxe fonciere',
    'taxes foncieres',
    'avis de situation declarative',
    'direction generale des finances publiques',
    'revenu fiscal de reference',
  ],
  PaperKind.insuranceCertificate: [
    "attestation d'assurance",
    'assurance habitation',
    'responsabilite civile',
    'attestation multirisque',
  ],
  PaperKind.lifeInsurance: [
    'assurance vie',
    'assurance-vie',
    'situation de votre contrat',
    'valeur de votre epargne',
    'versements effectues',
    'plus-value de votre contrat',
  ],
  PaperKind.subscriptionContract: [
    "contrat d'abonnement",
    "conditions generales d'abonnement",
    "conditions particulieres d'abonnement",
    "duree d'engagement",
    'resiliation de votre abonnement',
    "reconduction tacite",
  ],
  PaperKind.loan: [
    "tableau d'amortissement",
    'echeancier de pret',
    'echeancier du pret',
    'offre de pret',
    'contrat de pret',
    'offre de credit',
    'contrat de credit',
    'capital restant du',
  ],
  PaperKind.carInsurance: [
    "attestation d'assurance automobile",
    'assurance automobile',
    'assurance auto',
    'carte verte',
    'vehicule assure',
    'responsabilite civile automobile',
  ],
  PaperKind.carPaper: [
    "certificat d'immatriculation",
    'carte grise',
    'controle technique',
    'proces-verbal de controle',
  ],
  PaperKind.savingsStatement: [
    'epargne salariale',
    "plan d'epargne entreprise",
    "plan d'epargne retraite",
    'perco',
    'pereco',
    'releve de portefeuille',
    "plan d'epargne en actions",
    'compte-titres',
  ],
  PaperKind.pensionStatement: [
    'estimation retraite',
    'info retraite',
    'montant de votre retraite',
    'age de depart',
    'droit a l\'information',
    'releve de carriere',
    'trimestres valides',
  ],
  PaperKind.energyCheque: ['cheque energie', 'chequeenergie'],
  PaperKind.employmentContract: [
    'contrat de travail',
    'contrat a duree indeterminee',
    'contrat a duree determinee',
    "periode d'essai",
    "lettre d'engagement",
  ],
  PaperKind.identity: ["carte nationale d'identite", 'passeport', 'permis de conduire'],
  PaperKind.other: ['facture', 'devis', 'contrat', 'attestation'],
};

const _months = {
  'janvier': 1,
  'fevrier': 2,
  'mars': 3,
  'avril': 4,
  'mai': 5,
  'juin': 6,
  'juillet': 7,
  'aout': 8,
  'septembre': 9,
  'octobre': 10,
  'novembre': 11,
  'decembre': 12,
};

const _accents = {
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'ç': 'c',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'ô': 'o',
  'ö': 'o',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ÿ': 'y',
  'œ': 'oe',
  '’': "'",
};

/// Texte sans accent ni majuscule, espaces réduits, pour comparer sans souci d'écriture.
String plainText(String pText) {
  final vBuffer = StringBuffer();
  for (final vChar in pText.toLowerCase().split('')) {
    vBuffer.write(_accents[vChar] ?? vChar);
  }

  return vBuffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Ce qui a été compris d'un papier ; un champ nul quand rien de sûr n'a été trouvé.
class PaperReading {
  const PaperReading({
    this.kind,
    this.period,
    this.folderId,
    this.person,
    this.carPaper,
    this.savings,
    this.personKind,
    this.people = const [],
    this.contact,
    this.tax,
    this.payslip,
    this.identity,
    this.invoice,
    this.lifeInsurance,
    this.lifeCosts,
    this.propertyTax,
    this.loan,
    this.loanContract,
    this.homeInsurance,
    this.settlement,
    this.productSheet,
    this.payslipJob,
    this.subscriptionContract,
    this.workContract,
    this.rentReceipt,
    this.leaseText = '',
    this.pension,
    this.energyCheque,
    this.billCoherence,
    this.balanceCheck,
    this.statement,
    this.account,
  });

  /// Compte d'un relevé de banque : référence, type et solde de fin ; null hors relevé.
  final AccountReading? account;

  final PaperKind? kind;

  /// Poste lu sur un bulletin (employeur, emploi, statut, coefficient, convention, entrée) ; null sinon.
  final JobFacts? payslipJob;

  /// Le fournisseur, le préavis et le rythme lus sur un contrat d'abonnement.
  final SubscriptionContract? subscriptionContract;

  /// Essai, préavis, salaire et durée d'un contrat de travail ; null sinon.
  final WorkContract? workContract;

  /// Loyer et charges d'une quittance, et le texte du papier pour retrouver le bail.
  final RentReceiptReading? rentReceipt;
  final String leaseText;

  /// La pension et l'année de départ d'une estimation de retraite.
  final PensionReading? pension;

  /// Contrôle des soldes d'un relevé de compte ; null quand aucun intervalle n'a pu être jugé.
  final BalanceCheck? balanceCheck;

  /// Contrôle de cohérence d'une facture (totaux, chèque énergie déduit) ; null sinon.
  final BillCoherence? billCoherence;

  /// Montant du chèque énergie annoncé par le courrier ; null sinon.
  final EnergyChequeReading? energyCheque;

  /// Prélèvements réguliers et employeur lus sur un relevé de compte ; null sinon.
  final StatementFindings? statement;

  /// Fiche de placement lue sur une brochure (durée conseillée, enveloppes) ; null si le papier n'en est pas une.
  final ProductSheet? productSheet;

  /// Mois du papier (1er du mois), janvier pour un papier annuel.
  final DateTime? period;

  /// Dossier de la personne dont le nom apparaît dans le texte.
  final String? folderId;

  /// Nom de la personne lu sur le papier quand aucun dossier ne porte son nom ; sert à proposer d'en
  /// créer un.
  final String? person;

  /// Carte grise ou contrôle technique : première immatriculation, énergie, nom, date du contrôle.
  final CarPaper? carPaper;

  /// Relevé de PEA, compte-titres, PEE, PERCO ou PER : produit, valeur totale et date.
  final SavingsStatement? savings;

  /// Rôle de [person] quand le papier dit que ce n'est pas quelqu'un du foyer (conseillère de la
  /// banque, locataire, notaire) : elle a une fiche contact, jamais un dossier ni un profil.
  final ContactKind? personKind;

  /// Les noms lus (deux au plus) : un papier à deux noms se range chez les deux personnes.
  final List<String> people;

  /// Adresse et naissance lues sur le papier, pour remplir la fiche contact ; null si rien lu.
  final PaperContact? contact;

  /// Ce que dit un avis d'impôt (année des revenus, revenu, impôt) ; null si rien n'est lu. Compte
  /// seulement quand le papier est rangé comme avis d'impôt.
  final TaxSheet? tax;

  /// Ce que dit un bulletin de paie (salaire de base, taux, primes, congés) ; null si le papier
  /// n'en est pas un ou si son mois n'est pas lu.
  final PayslipFacts? payslip;

  /// Sorte et fin de validité d'une pièce d'identité ; null si le papier n'en est pas une ou si la
  /// date n'est pas lue.
  final IdentityReading? identity;

  /// Fournisseur et montant d'une facture ou d'une attestation d'assurance ; null sans les deux.
  final InvoiceGuess? invoice;

  /// Valeur de l'épargne d'un relevé d'assurance vie ; null sinon.
  final LifeInsuranceSheet? lifeInsurance;

  /// Total versé, frais et date d'effet d'un relevé ou contrat d'assurance vie ; null sinon.
  final LifeInsuranceCosts? lifeCosts;

  /// Somme à payer d'un avis de taxe foncière ; null sinon.
  final PropertyTaxBill? propertyTax;

  /// Le tableau d'amortissement d'un prêt, quelle que soit la sorte du papier.
  final LoanSchedule? loan;

  /// Les conditions particulières d'une assurance habitation.
  final LoanContract? loanContract;
  final HomeInsurance? homeInsurance;

  /// Le solde de l'avis d'impôt sur le revenu : somme remboursée ou à payer.
  final IncomeTaxSettlement? settlement;

  bool get isEmpty =>
      kind == null && period == null && folderId == null && person == null && contact == null;
}

/// Nombre de mots-clés de chaque sorte qui répondent à [pFound] ; les sortes sans mot trouvé
/// n'y figurent pas.
Map<PaperKind, int> _scores(String pPlain, bool Function(String) pFound) {
  final rScores = <PaperKind, int>{};
  for (final MapEntry(key: vKind, value: vWords) in paperKeywords.entries) {
    final vCount = vWords.where(pFound).length;
    if (vCount > 0) {
      rScores[vKind] = vCount;
    }
  }

  return rScores;
}

/// Sorte au plus grand nombre de mots-clés trouvés ; « autre » ne gagne que si elle est seule, et
/// rien n'est choisi à égalité entre deux sortes.
PaperKind? readPaperKind(String pPlain) {
  final vScores = _scores(pPlain, (pWord) => pPlain.contains(pWord));
  if (vScores.isEmpty) {
    // Un texte sans espaces (« releve de compte » lu « relevedecompte ») se cherche sans espaces
    final vCompact = pPlain.replaceAll(' ', '');
    vScores.addAll(_scores(pPlain, (pWord) => vCompact.contains(pWord.replaceAll(' ', ''))));
  }
  final vPrecise = {
    for (final vEntry in vScores.entries)
      if (vEntry.key != PaperKind.other) vEntry.key: vEntry.value,
  };
  if (vPrecise.isNotEmpty) {
    final vBest = vPrecise.values.reduce((pA, pB) => pA > pB ? pA : pB);
    final vWinners = [
      for (final vEntry in vPrecise.entries)
        if (vEntry.value == vBest) vEntry.key,
    ];

    return vWinners.length == 1 ? vWinners.single : null;
  }

  return vScores.containsKey(PaperKind.other) ? PaperKind.other : null;
}

/// Mois du papier : la période annoncée d'abord (« période du 01/03/2026 »), puis un mois écrit en
/// lettres (« mars 2026 »), puis la date la plus citée, puis l'année la plus citée (janvier).
DateTime? readPaperPeriod(String pPlain) {
  final vAnnounced = RegExp(
    r'(periode|mois de|du)\s*:?\s*(\d{1,2})[/.\-](\d{1,2})[/.\-](20\d{2})',
  ).firstMatch(pPlain);
  if (vAnnounced != null) {
    final vMonth = int.parse(vAnnounced.group(3)!);
    if (vMonth >= 1 && vMonth <= 12) {
      return DateTime(int.parse(vAnnounced.group(4)!), vMonth);
    }
  }
  final vWritten = RegExp(
    r'\b(janvier|fevrier|mars|avril|mai|juin|juillet|aout|septembre|octobre|novembre|decembre)\s+(20\d{2})\b',
  ).firstMatch(pPlain);
  if (vWritten != null) {
    return DateTime(int.parse(vWritten.group(2)!), _months[vWritten.group(1)]!);
  }
  final vCounts = <DateTime, int>{};
  for (final vMatch in RegExp(
    r'(?<!\d)(\d{1,2})[/.\-](\d{1,2})[/.\-](20\d{2})(?!\d)',
  ).allMatches(pPlain)) {
    final vMonth = int.parse(vMatch.group(2)!);
    if (vMonth >= 1 && vMonth <= 12) {
      final vKey = DateTime(int.parse(vMatch.group(3)!), vMonth);
      vCounts[vKey] = (vCounts[vKey] ?? 0) + 1;
    }
  }
  if (vCounts.isNotEmpty) {
    return _mostCited(vCounts);
  }
  final vYears = <DateTime, int>{};
  for (final vMatch in RegExp(r'\b(20\d{2})\b').allMatches(pPlain)) {
    final vKey = DateTime(int.parse(vMatch.group(1)!));
    vYears[vKey] = (vYears[vKey] ?? 0) + 1;
  }

  return vYears.isEmpty ? null : _mostCited(vYears);
}

/// La clé la plus citée ; à égalité, la première rencontrée.
DateTime _mostCited(Map<DateTime, int> pCounts) {
  var rBest = pCounts.keys.first;
  for (final vEntry in pCounts.entries) {
    if (vEntry.value > pCounts[rBest]!) {
      rBest = vEntry.key;
    }
  }

  return rBest;
}

/// Dossier dont tous les mots du nom (trois lettres au moins) apparaissent dans le texte ; le plus
/// précis gagne (le plus de mots), rien à égalité.
String? readPaperFolder(String pPlain, List<PaperFolder> pFolders) {
  final vWords = pPlain.split(RegExp(r"[^a-z0-9']+")).toSet();
  // Sans espaces dans le texte, les mots du nom se cherchent collés
  final vCompact = looksSpaceless(pPlain) ? pPlain.replaceAll(RegExp(r"[^a-z0-9']+"), '') : null;
  String? rId;
  var vBest = 0;
  var vTie = false;
  for (final vFolder in pFolders) {
    final vNameWords = plainText(
      vFolder.name,
    ).split(RegExp(r"[^a-z0-9']+")).where((pWord) => pWord.length >= 3).toList();
    if (vNameWords.isEmpty) {
      continue;
    }
    final vFound =
        vNameWords.every(vWords.contains) ||
        (vCompact != null && vNameWords.every(vCompact.contains));
    if (!vFound) {
      continue;
    }
    if (vNameWords.length > vBest) {
      rId = vFolder.id;
      vBest = vNameWords.length;
      vTie = false;
    } else if (vNameWords.length == vBest) {
      vTie = true;
    }
  }

  return vTie ? null : rId;
}

const _billKinds = {
  PaperKind.energyBill,
  PaperKind.phoneBill,
  PaperKind.insuranceCertificate,
  PaperKind.carInsurance,
};

InvoiceGuess? _billOf(String pText) {
  final vGuess = readInvoice(pText, DateTime(2100));

  return vGuess.vendor != null && vGuess.amountCents != null ? vGuess : null;
}

/// Ce que dit le texte [pText] d'un papier, avec les dossiers [pFolders] où le ranger.
PaperReading readPaper(String pText, List<PaperFolder> pFolders) {
  final vPlain = plainText(pText);
  final vSheet = readProductSheet(pText);
  final vRead = readPaperKind(vPlain);
  final vIsLoan = readLoanSchedule(pText) != null || readLoanContract(pText) != null;
  final vCar = readCarPaper(pText);
  final vSavings = readSavingsStatement(pText);
  final vUnsure = vRead == null || vRead == PaperKind.other;
  final vKind = vSheet != null
      ? PaperKind.investmentSheet
      : (vIsLoan && vUnsure
            ? PaperKind.loan
            : (vCar != null && vUnsure
                  ? PaperKind.carPaper
                  : (vSavings != null &&
                            (vUnsure ||
                                vRead == PaperKind.savingsStatement ||
                                vRead == PaperKind.bankStatement)
                        ? PaperKind.savingsStatement
                        : vRead)));
  final vPeriod = readPaperPeriod(vPlain);
  final vFolderId = readPaperFolder(vPlain, pFolders);
  final vPerson = vFolderId == null ? readPaperPerson(pText) : null;

  return PaperReading(
    kind: vKind,
    period: vPeriod == null || vKind == null ? vPeriod : periodOf(vPeriod, vKind.cadence),
    folderId: vFolderId,
    carPaper: vKind == PaperKind.carPaper ? vCar : null,
    savings: vKind == PaperKind.savingsStatement ? vSavings : null,
    person: vPerson,
    personKind: vPerson == null
        ? null
        : contactKindOf(
            pText.split(RegExp(r'\r?\n')).map(plainText).toList(),
            vPerson,
            pKind: vKind,
          ),
    people: readPaperPeople(pText),
    contact: switch (readPaperContact(pText)) {
      final PaperContact vContact when !vContact.isEmpty => vContact,
      _ => null,
    },
    tax: switch (readTaxSheet(pText)) {
      final TaxSheet vSheet when !taxSheetIsEmpty(vSheet) => vSheet,
      _ => null,
    },
    payslip: vKind == PaperKind.payslip && vPeriod != null ? readPayslip(pText, vPeriod) : null,
    identity: vKind == PaperKind.identity && readIdentityExpiry(pText) != null
        ? readIdentity(pText)
        : null,
    invoice: _billKinds.contains(vKind) ? _billOf(pText) : null,
    lifeInsurance: vKind == PaperKind.lifeInsurance ? readLifeInsurance(pText) : null,
    lifeCosts: vKind == PaperKind.lifeInsurance ? readLifeInsuranceCosts(pText) : null,
    propertyTax: vKind == PaperKind.taxNotice ? readPropertyTaxBill(pText) : null,
    loan: readLoanSchedule(pText),
    loanContract: readLoanContract(pText),
    homeInsurance: readHomeInsurance(pText),
    settlement: vKind == PaperKind.taxNotice ? readIncomeTaxSettlement(pText) : null,
    productSheet: vSheet,
    statement: vKind == PaperKind.bankStatement ? _readStatementFindings(pText) : null,
    account: vKind == PaperKind.bankStatement ? readAccount(pText) : null,
    rentReceipt: vKind == PaperKind.rentReceipt ? readRentReceipt(pText) : null,
    leaseText: vKind == PaperKind.rentReceipt ? pText : '',
    pension: switch (vKind == PaperKind.pensionStatement ? readPension(pText) : null) {
      final PensionReading vPension when !vPension.isEmpty => vPension,
      _ => null,
    },
    energyCheque: vKind == PaperKind.energyCheque ? readEnergyCheque(pText) : null,
    balanceCheck: vKind == PaperKind.bankStatement ? _balanceOf(pText) : null,
    billCoherence: switch (checkBillCoherence(pText)) {
      final BillCoherence vResult when vResult.checked > 0 || vResult.chequeCents != null =>
        vResult,
      _ => null,
    },
    workContract: vKind == PaperKind.employmentContract ? readWorkContract(pText) : null,
    subscriptionContract: vKind == PaperKind.subscriptionContract
        ? readSubscriptionContract(pText)
        : null,
    payslipJob: switch (vKind) {
      PaperKind.payslip when vPeriod != null => readPayslipJob(pText, vPeriod),
      PaperKind.employmentContract => readContractJob(pText),
      _ => null,
    },
  );
}

StatementFindings? _readStatementFindings(String pText) {
  final vLines = statementFromText(pText, pIsPdf: true)?.lines;
  if (vLines == null || vLines.isEmpty) {
    return null;
  }
  final vFound = findInStatement(vLines);

  return vFound.isEmpty ? null : vFound;
}

BalanceCheck? _balanceOf(String pText) {
  final vCheck = checkLayoutBalances(pText);

  return vCheck.checked > 0 ? vCheck : null;
}
