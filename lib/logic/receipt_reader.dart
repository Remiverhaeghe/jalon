/// Lecture d'un reçu fiscal à partir du texte reconnu sur sa photo : famille, date et montant
/// probables. Ce ne sont que des propositions, à vérifier avant d'enregistrer.
library;

import 'invoice_reader.dart';
import 'tax_receipts.dart';

/// Ce qu'on a cru lire sur le reçu ; chaque champ reste vide quand rien de sûr n'a été trouvé.
class ReceiptGuess {
  const ReceiptGuess({this.kind, this.date, this.cents, this.label});

  final ReceiptKind? kind;
  final DateTime? date;
  final int? cents;
  final String? label;

  bool get isEmpty => kind == null && date == null && cents == null && label == null;
}

const _kindWords = {
  ReceiptKind.donation: [
    'don ',
    'dons ',
    'reçu fiscal',
    'recu fiscal',
    'association',
    'fondation',
    'article 200',
    'article 238 bis',
    'liberalite',
  ],
  ReceiptKind.homeHelp: [
    'cesu',
    'emploi a domicile',
    'services a la personne',
    'aide a domicile',
    'menage',
    'jardinage',
    'attestation fiscale',
    'soutien scolaire',
  ],
  ReceiptKind.childcare: [
    'creche',
    'assistante maternelle',
    'assistant maternel',
    'garde d\'enfant',
    'halte-garderie',
    'micro-creche',
    'moins de 6 ans',
  ],
};

const _amountWords = ['montant du don', 'montant du versement', 'somme versee', 'verse la somme'];

final _amount = RegExp(r'(\d{1,3}(?:[ .]\d{3})*|\d+)(?:[.,](\d{1,2}))?\s*(?:€|eur)');

/// Famille la plus citée dans le texte ; la première en cas d'égalité, null quand aucun mot ne parle.
ReceiptKind? _kindOf(String pPlain) {
  ReceiptKind? rBest;
  var vBestCount = 0;
  for (final vEntry in _kindWords.entries) {
    var vCount = 0;
    for (final vWord in vEntry.value) {
      vCount += vWord.allMatches(pPlain).length;
    }
    if (vCount > vBestCount) {
      vBestCount = vCount;
      rBest = vEntry.key;
    }
  }

  return rBest;
}

int? _centsOf(RegExpMatch pMatch) {
  final vWhole = (pMatch[1] ?? '').replaceAll(RegExp(r'[ .]'), '');
  final vDecimals = (pMatch[2] ?? '').padRight(2, '0');
  final vValue = int.tryParse(vWhole);

  return vValue == null ? null : vValue * 100 + int.parse(vDecimals.isEmpty ? '0' : vDecimals);
}

/// Montant d'un reçu : celui qui suit « montant du don » ou « somme versée », sinon le total de
/// la facture lue de la même façon.
int? _receiptCents(String pText, InvoiceGuess pInvoice) {
  final vLines = pText.split(RegExp(r'[\r\n]+'));
  for (final vWord in _amountWords) {
    for (var vAt = 0; vAt < vLines.length; vAt++) {
      if (!plain(vLines[vAt]).contains(vWord)) {
        continue;
      }
      final vSame = _amount.firstMatch(vLines[vAt]);
      final vNext = vAt + 1 < vLines.length ? _amount.firstMatch(vLines[vAt + 1]) : null;
      final vFound = vSame ?? vNext;
      if (vFound != null) {
        return _centsOf(vFound);
      }
    }
  }

  return pInvoice.amountCents;
}

/// Famille, date et montant probables d'après le texte d'un reçu fiscal ; [pNow] borne les dates
/// plausibles. L'émetteur (association, crèche, organisme) devient le mot du reçu.
ReceiptGuess readReceipt(String pText, DateTime pNow) {
  final vInvoice = readInvoice(pText, pNow);

  return ReceiptGuess(
    kind: _kindOf('${plain(pText)} '),
    date: vInvoice.date,
    cents: _receiptCents(pText, vInvoice),
    label: vInvoice.vendor,
  );
}
