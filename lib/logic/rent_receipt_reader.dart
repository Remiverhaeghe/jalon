import 'paper_reader.dart' show plainText;
import 'rental_lease.dart';

/// Loyer et charges lus sur une quittance : chaque montant reste vide quand rien de sûr n'est écrit.
class RentReceiptReading {
  const RentReceiptReading({required this.rentCents, this.chargesCents = 0});

  final int rentCents;
  final int chargesCents;
}

final _amount = RegExp(r'(\d{1,3}(?:[  .]\d{3})+|\d+)(?:,(\d{2}))?\s*(?:€|eur)');

int? _centsIn(String pLine) {
  final vMatch = _amount.firstMatch(pLine);
  if (vMatch == null) {
    return null;
  }
  final vEuros = int.parse(vMatch.group(1)!.replaceAll(RegExp(r'[  .]'), ''));

  return vEuros * 100 + int.parse(vMatch.group(2) ?? '0');
}

/// Lit le loyer (ligne « loyer ») et les charges (ligne « charges ») d'une quittance ; null sans
/// loyer. Une ligne « total » ou « charges comprises » n'est pas prise pour le loyer.
RentReceiptReading? readRentReceipt(String pText) {
  int? vRent;
  int? vCharges;
  for (final vRaw in pText.split('\n')) {
    final vLine = plainText(vRaw);
    if (vLine.contains('total') || vLine.contains('comprises') || vLine.contains('somme')) {
      continue;
    }
    if (vCharges == null && vLine.contains('charges')) {
      vCharges = _centsIn(vLine);
    } else if (vRent == null && vLine.contains('loyer')) {
      vRent = _centsIn(vLine);
    }
  }

  return vRent == null ? null : RentReceiptReading(rentCents: vRent, chargesCents: vCharges ?? 0);
}

/// Le bail dont le locataire est nommé dans [pText] : tous les mots de son nom (de plus de deux
/// lettres) s'y trouvent. Null quand aucun bail ou plusieurs correspondent : rien n'est deviné.
RentalLease? leaseForReceipt(String pText, List<RentalLease> pLeases) {
  final vPlain = plainText(pText);
  final vFound = [
    for (final vLease in pLeases)
      if (_named(vPlain, vLease.tenant)) vLease,
  ];

  return vFound.length == 1 ? vFound.single : null;
}

bool _named(String pPlain, String pName) {
  final vWords = plainText(pName).split(' ').where((pWord) => pWord.length > 2).toList();

  return vWords.isNotEmpty && vWords.every(pPlain.contains);
}
