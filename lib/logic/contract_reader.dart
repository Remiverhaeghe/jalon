/// Lecture d'un contrat à partir de son texte (PDF) : durée d'engagement, préavis, reconduction
/// tacite, rythme de paiement. Ce ne sont que des propositions, à valider par l'utilisateur.
library;

import 'invoice_reader.dart' show plain;

/// Ce qu'on a cru lire ; chaque champ reste vide quand rien de sûr n'a été trouvé.
class ContractGuess {
  const ContractGuess({
    this.noticeDays,
    this.commitmentMonths,
    this.autoRenew,
    this.periodMonths,
    this.reference,
  });

  /// Numéro de contrat ou de client lu sur le document ; null quand il n'y en a pas.
  final String? reference;

  /// Préavis de résiliation en jours (un mois compte 30 jours).
  final int? noticeDays;

  /// Durée de l'engagement en mois.
  final int? commitmentMonths;

  /// Vrai pour une reconduction tacite, faux quand le contrat dit qu'il n'y en a pas.
  final bool? autoRenew;

  /// Mois entre deux paiements : 1, 3 ou 12.
  final int? periodMonths;

  bool get isEmpty =>
      noticeDays == null &&
      commitmentMonths == null &&
      autoRenew == null &&
      periodMonths == null &&
      reference == null;
}

const _numberWords = {
  'un': 1,
  'une': 1,
  'deux': 2,
  'trois': 3,
  'quatre': 4,
  'six': 6,
  'douze': 12,
  'dix-huit': 18,
  'vingt-quatre': 24,
  'trente-six': 36,
};

int? _number(String pText) => int.tryParse(pText) ?? _numberWords[pText];

const _count = r'(\d{1,3}|un|une|deux|trois|quatre|six|douze|dix-huit|vingt-quatre|trente-six)';
const _unit = r'(jours?|semaines?|mois|ans?|annees?)';

final _noticeBefore = RegExp('preavis (?:minimum |minimal )?(?:de |d\'|d )?$_count $_unit');
final _noticeAfter = RegExp('$_count $_unit (?:de )?preavis');
final _commitment = RegExp(
  '(?:duree|engagement|periode)(?: initiale| minimale| minimum| ferme)?(?: de| d\'| d| est de| est d\'| :)? ?$_count $_unit',
);

int? _toMonths(int pCount, String pUnit) {
  if (pUnit.startsWith('mois')) {
    return pCount;
  }
  if (pUnit.startsWith('an')) {
    return pCount * 12;
  }

  return null;
}

int? _toDays(int pCount, String pUnit) {
  if (pUnit.startsWith('jour')) {
    return pCount;
  }
  if (pUnit.startsWith('semaine')) {
    return pCount * 7;
  }
  if (pUnit.startsWith('mois')) {
    return pCount * 30;
  }
  if (pUnit.startsWith('an')) {
    return pCount * 365;
  }

  return null;
}

/// Lit [pText] et rend ce qui s'y trouve : préavis, durée, reconduction, rythme.
ContractGuess readContract(String pText) {
  final vText = plain(pText).replaceAll(RegExp(r'\s+'), ' ');
  int? vNotice;
  for (final vMatch in [..._noticeBefore.allMatches(vText), ..._noticeAfter.allMatches(vText)]) {
    final vCount = _number(vMatch.group(1)!);
    final vDays = vCount == null ? null : _toDays(vCount, vMatch.group(2)!);
    // Le préavis le plus long est celui qui engage : on garde le plus grand
    if (vDays != null && (vNotice == null || vDays > vNotice)) {
      vNotice = vDays;
    }
  }
  int? vCommitment;
  for (final vMatch in _commitment.allMatches(vText)) {
    final vCount = _number(vMatch.group(1)!);
    final vMonths = vCount == null ? null : _toMonths(vCount, vMatch.group(2)!);
    if (vMonths != null && vMonths > 0) {
      vCommitment = vMonths;
      break;
    }
  }
  final vNoRenewal = RegExp(
    r'sans tacite reconduction|ne (?:sera|pourra) (?:pas )?(?:etre )?(?:tacitement )?reconduit|pas de tacite reconduction',
  ).hasMatch(vText);
  final vRenewal = RegExp(
    r'tacite reconduction|reconduit tacitement|reconduction tacite|renouvel\w* (?:par )?tacit|renouvel\w* automatiquement',
  ).hasMatch(vText);
  final bool? vAuto = vNoRenewal ? false : (vRenewal ? true : null);
  final int? vPeriod = RegExp(r'par mois|mensuel|chaque mois').hasMatch(vText)
      ? 1
      : RegExp(r'par trimestre|trimestriel').hasMatch(vText)
      ? 3
      : RegExp(r'par an\b|annuel|chaque annee').hasMatch(vText)
      ? 12
      : null;

  return ContractGuess(
    noticeDays: vNotice,
    commitmentMonths: vCommitment,
    autoRenew: vAuto,
    periodMonths: vPeriod,
    reference: readReference(pText),
  );
}

final _reference = RegExp(
  r'(?:num[eé]ro|n°|n˚|no\.?)\s*(?:de\s+)?(?:contrat|client|abonn[eé]|adh[eé]rent)\s*:?\s*((?=[A-Z0-9\-/]*\d)[A-Z0-9][A-Z0-9\-/]{4,24})',
  caseSensitive: false,
);

/// Numéro de contrat ou de client écrit sur un document (« Numéro de client : AB-12345 ») ; null
/// quand aucun n'est lisible. Rien n'est envoyé ni journalisé.
String? readReference(String pText) {
  final vMatch = _reference.firstMatch(pText);

  return vMatch?.group(1)?.toUpperCase();
}
