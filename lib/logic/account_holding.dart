/// Compte du patrimoine lu sur un relevé de banque : sa référence (quatre derniers chiffres du
/// numéro), son type et le solde de fin de relevé. Tout se lit sur le téléphone ; aucun numéro
/// entier ni montant n'est écrit dans un journal.
library;

import 'statement_account.dart';
import 'statement_bank.dart';
import 'statement_pdf.dart';

/// Ce que dit un relevé du compte qu'il décrit.
class AccountReading {
  const AccountReading({
    required this.reference,
    this.type,
    this.bank = StatementBank.unknown,
    this.closingCents,
    this.closingOn,
  });

  /// Quatre derniers chiffres du numéro de compte.
  final String reference;

  /// Type de compte lu (« Livret A », « Compte courant ») ; null quand rien ne le dit.
  final String? type;
  final StatementBank bank;

  /// Solde de fin de relevé, en centimes (négatif si débiteur) ; null quand il n'est pas lu.
  final int? closingCents;
  final DateTime? closingOn;
}

final _datedRow = RegExp(r'\bAU\s+(\d{2})/(\d{2})/(\d{4})');
final _digitsEnd = RegExp(r'(\d{4})\s*$');

/// Solde de fin d'un relevé : la dernière ligne « NOUVEAU SOLDE » ou « SOLDE … AU … » du texte.
({int cents, DateTime? on})? readClosingBalance(String pText) {
  ({int cents, DateTime? on})? rLast;
  for (final vRow in pText.split(RegExp(r'\r?\n'))) {
    final vCents = statementBalanceOf(vRow.trimRight());
    if (vCents == null) {
      continue;
    }
    final vDate = _datedRow.firstMatch(vRow);
    rLast = (
      cents: vCents,
      on: vDate == null
          ? null
          : DateTime(
              int.parse(vDate.group(3)!),
              int.parse(vDate.group(2)!),
              int.parse(vDate.group(1)!),
            ),
    );
  }

  return rLast;
}

/// Le compte du relevé [pText] ; null quand aucun numéro de compte n'y est lu.
AccountReading? readAccount(String pText) {
  final vLabel = detectAccount(pText);
  if (vLabel == null) {
    return null;
  }
  final vEnd = _digitsEnd.firstMatch(vLabel);
  if (vEnd == null) {
    return null;
  }
  final vNumberAt = vLabel.lastIndexOf(RegExp(r'\s\S+$'));
  final vType = vNumberAt > 0 ? vLabel.substring(0, vNumberAt).trim() : null;
  final vClosing = readClosingBalance(pText);

  return AccountReading(
    reference: vEnd.group(1)!,
    type: vType == null || vType.isEmpty ? null : vType,
    bank: detectBank(pText),
    closingCents: vClosing?.cents,
    closingOn: vClosing?.on,
  );
}
