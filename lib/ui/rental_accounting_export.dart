import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/accounting_pdf.dart';
import '../logic/rental.dart';
import '../logic/rental_accounting.dart';
import '../storage/file_sharer.dart';
import '../storage/proof_store.dart';
import 'expandable_text.dart';

/// Ce que le comptable reçoit : le tableau seul, ou le dossier chiffré avec les factures.
enum AccountingFormat { csv, sealedPdf }

/// Mots de l'export, dans la langue de l'appli.
AccountingWords accountingWords(AppLocalizations pTexts, String pLocale) => AccountingWords(
  income: pTexts.accountingIncome,
  expense: pTexts.accountingExpense,
  rent: pTexts.accountingRent,
  charges: pTexts.accountingCharges,
  yearRent: pTexts.accountingYearRent,
  kindName: (pKind) => pTexts.rentalKindName(pKind.name),
  monthName: (pMonth) => pTexts.accountingMonthRent(DateFormat.yMMMM(pLocale).format(pMonth)),
);

/// Lignes du dossier PDF : un intertitre par logement, une ligne par recette ou dépense, puis les
/// totaux du logement.
List<String> accountingPdfLines(
  AppLocalizations pTexts,
  List<AccountingRow> pRows,
  String Function(int) pMoney,
) {
  final rLines = <String>[];
  String? vUnit;
  final vByUnit = <String, List<AccountingRow>>{};
  for (final vRow in pRows) {
    vByUnit.putIfAbsent(vRow.unitId, () => []).add(vRow);
  }
  for (final (vIndex, vRow) in pRows.indexed) {
    if (vRow.unitId != vUnit) {
      if (vUnit != null) {
        rLines.addAll(_totals(pTexts, vByUnit[vUnit]!, pMoney));
      }
      vUnit = vRow.unitId;
      rLines
        ..add('')
        ..add('# ${vRow.unit}');
    }
    final vInvoice = vRow.proof == null ? '' : ' (${invoiceName(vRow, vIndex + 1)})';
    rLines.add(
      '${DateFormat('dd/MM/yyyy').format(vRow.date)}  ${vRow.nature}'
      '${vRow.label.isEmpty ? '' : ', ${vRow.label}'} : ${pMoney(vRow.cents)}$vInvoice',
    );
  }
  if (vUnit != null) {
    rLines.addAll(_totals(pTexts, vByUnit[vUnit]!, pMoney));
  }

  return rLines;
}

List<String> _totals(
  AppLocalizations pTexts,
  List<AccountingRow> pRows,
  String Function(int) pMoney,
) {
  final vTotals = accountingTotals(pRows);

  return [
    pTexts.accountingTotals(
      pMoney(vTotals.income),
      pMoney(vTotals.expense),
      pMoney(vTotals.balance),
    ),
  ];
}

/// Demande le format, puis le mot de passe du dossier chiffré, et partage l'export de [pYear].
/// Rend faux quand on renonce.
Future<bool> exportForAccountant(
  BuildContext pContext, {
  required RentalData pData,
  required int pYear,
  required FileSharer pSharer,
  required String Function(int) pMoney,
  ProofStore? pProofs,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vLocale = Localizations.localeOf(pContext).toString();
  final vRows = accountingRows(pData, pYear, accountingWords(vTexts, vLocale));
  final vFormat = await showModalBottomSheet<AccountingFormat>(
    context: pContext,
    builder: (pSheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const Key('accounting-csv'),
            leading: const Icon(Icons.table_chart_outlined),
            title: Text(vTexts.accountingCsv),
            subtitle: Text(vTexts.accountingCsvHelp),
            onTap: () => Navigator.pop(pSheet, AccountingFormat.csv),
          ),
          ListTile(
            key: const Key('accounting-pdf'),
            leading: const Icon(Icons.lock_outline),
            title: Text(vTexts.accountingPdf),
            subtitle: Text(vTexts.accountingPdfHelp),
            onTap: () => Navigator.pop(pSheet, AccountingFormat.sealedPdf),
          ),
        ],
      ),
    ),
  );
  if (vFormat == null) {
    return false;
  }
  if (vFormat == AccountingFormat.csv) {
    await pSharer.shareText(
      'comptable-$pYear.csv',
      accountingCsv(vRows, accountingWords(vTexts, vLocale)),
      pMime: 'text/csv',
    );

    return true;
  }
  if (!pContext.mounted) {
    return false;
  }
  final vPassword = await askAccountingPassword(pContext);
  if (vPassword == null) {
    return false;
  }
  final vInvoices = <AccountingInvoice>[];
  for (final (vIndex, vRow) in vRows.indexed) {
    final vProof = vRow.proof;
    if (vProof == null || pProofs == null) {
      continue;
    }
    final Uint8List? vBytes = await pProofs.read(vProof);
    if (vBytes != null) {
      vInvoices.add(AccountingInvoice(invoiceName(vRow, vIndex + 1), vBytes));
    }
  }
  final vPdf = await buildAccountingPdf(
    pTitle: vTexts.accountingTitle(pYear),
    pLines: [vTexts.accountingIntro, ...accountingPdfLines(vTexts, vRows, pMoney)],
    pInvoices: vInvoices,
    pPassword: vPassword,
  );
  await pSharer.shareBytes('comptable-$pYear.pdf', vPdf, pMime: 'application/pdf');

  return true;
}

/// Mot de passe du dossier chiffré, 8 caractères au moins ; null si on renonce.
Future<String?> askAccountingPassword(BuildContext pContext) =>
    showDialog<String>(context: pContext, builder: (_) => const _PasswordDialog());

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog();

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _password = TextEditingController();
  var _short = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.accountingPassword),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('accounting-password'),
            controller: _password,
            autofocus: true,
            obscureText: true,
            decoration: InputDecoration(
              labelText: vTexts.accountingPassword,
              errorText: _short ? vTexts.backupPassphraseShort : null,
            ),
          ),
          const SizedBox(height: 8),
          ExpandableText(
            vTexts.accountingPasswordHint,
            style: Theme.of(pContext).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('accounting-password-ok'),
          onPressed: () {
            if (_password.text.length < 8) {
              setState(() => _short = true);

              return;
            }
            Navigator.pop(pContext, _password.text);
          },
          child: Text(vTexts.accountingShare),
        ),
      ],
    );
  }
}
