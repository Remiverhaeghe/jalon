import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers.dart';
import '../logic/tenant_file.dart';
import 'plain_expansion.dart';

/// Dossier de location d'une personne : les pièces qu'un propriétaire demande d'ordinaire, avec
/// celles que le dossier contient déjà. Replié par défaut.
class TenantFileSection extends StatelessWidget {
  const TenantFileSection({super.key, required this.papers, required this.now});

  final List<Paper> papers;
  final DateTime now;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vStatus = tenantFile(papers, now);
    final vReady = vStatus.where((pOne) => pOne.complete).length;

    return PlainExpansion(
      tileKey: const Key('tenant-file'),
      icon: Icons.home_work_outlined,
      tilePadding: null,
      title: vTexts.tenantFileTitle,
      subtitle: Text(vTexts.tenantFileReady(vReady, vStatus.length)),
      children: [
        for (final vOne in vStatus)
          ListTile(
            key: Key('tenant-piece-${vOne.piece.name}'),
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

  String _label(AppLocalizations pTexts, TenantPiece pPiece) => switch (pPiece) {
    TenantPiece.identity => pTexts.tenantPieceIdentity,
    TenantPiece.payslips => pTexts.tenantPiecePayslips,
    TenantPiece.taxNotice => pTexts.tenantPieceTax,
    TenantPiece.rentReceipts => pTexts.tenantPieceRent,
    TenantPiece.insurance => pTexts.tenantPieceInsurance,
  };
}
