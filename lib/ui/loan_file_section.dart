import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/loan_file.dart';
import '../logic/papers.dart';
import 'plain_expansion.dart';

/// Dossier de prêt immobilier d'une personne : les pièces qu'une banque demande d'ordinaire, avec
/// celles que le dossier contient déjà. Replié par défaut.
class LoanFileSection extends StatelessWidget {
  const LoanFileSection({super.key, required this.papers, required this.now});

  final List<Paper> papers;
  final DateTime now;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vStatus = loanFile(papers, now);
    final vReady = vStatus.where((pOne) => pOne.complete).length;

    return PlainExpansion(
      tileKey: const Key('loan-file'),
      icon: Icons.account_balance_outlined,
      tilePadding: null,
      title: vTexts.loanFileTitle,
      subtitle: Text(vTexts.tenantFileReady(vReady, vStatus.length)),
      children: [
        for (final vOne in vStatus)
          ListTile(
            key: Key('loan-piece-${vOne.piece.name}'),
            dense: true,
            leading: Icon(
              vOne.complete ? Icons.check_circle_outline : Icons.radio_button_unchecked,
              color: vOne.complete ? Theme.of(pContext).colorScheme.primary : null,
            ),
            title: Text(_label(vTexts, vOne.piece)),
            trailing: Text('${vOne.have.clamp(0, vOne.need)} / ${vOne.need}'),
          ),
      ],
    );
  }

  String _label(AppLocalizations pTexts, LoanPiece pPiece) => switch (pPiece) {
    LoanPiece.identity => pTexts.tenantPieceIdentity,
    LoanPiece.payslips => pTexts.tenantPiecePayslips,
    LoanPiece.taxNotices => pTexts.loanPieceTax,
    LoanPiece.statements => pTexts.loanPieceStatements,
    LoanPiece.proofOfAddress => pTexts.loanPieceAddress,
  };
}
