import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/identity_documents.dart';
import 'paper_text.dart' show identityKindText;
import '../state/papers_controller.dart';
import 'identity_dialog.dart';
import 'plain_expansion.dart';

/// Pièces d'identité d'un dossier : fin de validité, état (à renouveler trois mois avant), et les
/// pièces à réunir pour le renouvellement.
class IdentitySection extends StatelessWidget {
  const IdentitySection({super.key, required this.papers, required this.folderId});

  final PapersController papers;
  final String folderId;

  Future<void> _open(BuildContext pContext, IdentityDocument? pDocument) async {
    final vChoice = await askIdentity(
      pContext,
      pDocument ??
          IdentityDocument(id: papers.newId(), folderId: folderId, kind: IdentityKind.idCard),
      pExisting: pDocument != null,
      pNow: papers.now,
    );
    if (vChoice == null) {
      return;
    }
    if (vChoice.remove && pDocument != null) {
      await papers.removeIdentity(pDocument.id);
    } else if (vChoice.document case final vDocument?) {
      await papers.saveIdentity(vDocument);
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vScheme = Theme.of(pContext).colorScheme;
    final vDate = DateFormat.yMMMd(Localizations.localeOf(pContext).toString());
    final vDocuments = papers.identitiesFor(folderId);

    return Column(
      key: const Key('identity-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final vDocument in vDocuments)
          Builder(
            builder: (pContext) {
              final vState = identityState(vDocument, papers.now);
              final vPieces = renewalPieces(vDocument.kind);
              final vName = [
                identityKindText(vTexts, vDocument.kind),
                if (vDocument.label.isNotEmpty) vDocument.label,
              ].join(' · ');
              final vLine = switch (vState) {
                IdentityState.noEnd => vTexts.identityNoEnd,
                IdentityState.expired => vTexts.identityExpiredOn(vDate.format(vDocument.expires!)),
                _ => vTexts.identityExpiresOn(vDate.format(vDocument.expires!)),
              };
              final (vIcon, vColor) = switch (vState) {
                IdentityState.valid ||
                IdentityState.noEnd => (Icons.verified_outlined, vScheme.primary),
                IdentityState.renewSoon => (Icons.update, vScheme.tertiary),
                IdentityState.expired => (Icons.error_outline, vScheme.error),
              };

              return PlainExpansion(
                tileKey: Key('identity-${vDocument.id}'),
                icon: vIcon,
                iconColor: vColor,
                tilePadding: null,
                title: vName,
                subtitle: Text(
                  vState == IdentityState.renewSoon ? '$vLine · ${vTexts.identityRenewNow}' : vLine,
                ),
                initiallyExpanded: vState == IdentityState.renewSoon,
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (vPieces.isNotEmpty) ...[
                    Text(
                      vTexts.identityPiecesTitle,
                      style: Theme.of(pContext).textTheme.titleSmall,
                    ),
                    for (final vPiece in vPieces)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.check_box_outline_blank, size: 18),
                            const SizedBox(width: 8),
                            Expanded(child: Text(renewalPieceText(vTexts, vPiece))),
                          ],
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      vTexts.identityPiecesSource,
                      style: Theme.of(pContext).textTheme.bodySmall,
                    ),
                  ],
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      key: Key('identity-edit-${vDocument.id}'),
                      onPressed: () => _open(pContext, vDocument),
                      child: Text(vTexts.identityEdit),
                    ),
                  ),
                ],
              );
            },
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: TextButton.icon(
            key: const Key('identity-add'),
            onPressed: () => _open(pContext, null),
            icon: const Icon(Icons.badge_outlined),
            label: Text(vTexts.identityAdd),
          ),
        ),
      ],
    );
  }
}

/// Libellé d'une pièce à réunir pour un renouvellement.
String renewalPieceText(AppLocalizations pTexts, RenewalPiece pPiece) => switch (pPiece) {
  RenewalPiece.preRequest => pTexts.renewPreRequest,
  RenewalPiece.appointment => pTexts.renewAppointment,
  RenewalPiece.oldDocument => pTexts.renewOldDocument,
  RenewalPiece.photo => pTexts.renewPhoto,
  RenewalPiece.ePhoto => pTexts.renewEPhoto,
  RenewalPiece.addressProof => pTexts.renewAddressProof,
  RenewalPiece.identityProof => pTexts.renewIdentityProof,
  RenewalPiece.stampPassport => pTexts.renewStampPassport,
  RenewalPiece.stampLostCard => pTexts.renewStampLostCard,
  RenewalPiece.onlineAnts => pTexts.renewOnlineAnts,
};
