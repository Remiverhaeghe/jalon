import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/trip_plan.dart';
import '../storage/proof_store.dart';

/// Joint le ticket d'une dépense : le voyageur choisit photo, galerie, PDF ou scan, le fichier est
/// rangé chiffré chez l'appli. Rend la dépense avec son ticket, ou null quand il renonce.
Future<TripExpense?> attachTripTicket(
  BuildContext pContext,
  ProofStore pStore,
  TripExpense pExpense,
) async {
  final vTexts = AppLocalizations.of(pContext);
  final vSource = await showModalBottomSheet<ProofSource>(
    context: pContext,
    builder: (pSheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (vPick, vIcon, vLabel) in [
            (ProofSource.camera, Icons.photo_camera_outlined, vTexts.proofCamera),
            (ProofSource.gallery, Icons.photo_library_outlined, vTexts.proofGallery),
            (ProofSource.pdf, Icons.picture_as_pdf_outlined, vTexts.proofPdf),
            (ProofSource.scan, Icons.document_scanner_outlined, vTexts.proofScan),
          ])
            ListTile(
              key: Key('trip-ticket-${vPick.name}'),
              leading: Icon(vIcon),
              title: Text(vLabel),
              onTap: () => Navigator.pop(pSheet, vPick),
            ),
        ],
      ),
    ),
  );
  if (vSource == null) {
    return null;
  }
  final vName = await pStore.add(pExpense.id, vSource);

  return vName == null ? null : pExpense.withProof(vName);
}

/// Montre le ticket d'une dépense ; rend vrai quand le voyageur le retire (le fichier est effacé).
Future<bool> showTripTicket(BuildContext pContext, ProofStore pStore, TripExpense pExpense) async {
  final vName = pExpense.proof;
  if (vName == null) {
    return false;
  }
  final vTexts = AppLocalizations.of(pContext);
  final vImage = pStore.image(vName);
  final vRemove = await showDialog<bool>(
    context: pContext,
    builder: (pDialog) => AlertDialog(
      title: Text(pExpense.label),
      content: vImage == null
          ? Text(vTexts.tripTicketPdf, key: const Key('trip-ticket-pdf'))
          : Image(image: vImage, key: const Key('trip-ticket-image')),
      actions: [
        TextButton(
          key: const Key('trip-ticket-remove'),
          onPressed: () => Navigator.pop(pDialog, true),
          child: Text(vTexts.tripTicketRemove),
        ),
        TextButton(
          onPressed: () => Navigator.pop(pDialog, false),
          child: Text(vTexts.tripTicketClose),
        ),
      ],
    ),
  );
  if (vRemove != true) {
    return false;
  }
  await pStore.remove(vName);

  return true;
}
