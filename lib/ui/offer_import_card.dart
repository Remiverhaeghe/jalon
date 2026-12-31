import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';

/// Tête de « Et si j'allais ailleurs… » : on donne la proposition d'embauche (PDF ou photo) et le
/// brut, les mois, le taux d'activité et les congés se remplissent tout seuls, avec « Annuler ».
class OfferImportCard extends StatelessWidget {
  const OfferImportCard({super.key, required this.onPdf, required this.onPhoto, this.onTremplin});

  final VoidCallback onPdf;
  final VoidCallback onPhoto;

  /// Absent sans pont vers le PC : l'offre posée par Tremplin ne peut pas se récupérer.
  final VoidCallback? onTremplin;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Card(
      key: const Key('offer-import-card'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    vTexts.offerImportTitle,
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(vTexts.offerImportBody),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  key: const Key('offer-import-pdf'),
                  onPressed: onPdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(vTexts.offerImportPdf),
                ),
                FilledButton.tonalIcon(
                  key: const Key('offer-import-photo'),
                  onPressed: onPhoto,
                  icon: const Icon(Icons.document_scanner_outlined),
                  label: Text(vTexts.offerImportPhoto),
                ),
                if (onTremplin != null)
                  FilledButton.tonalIcon(
                    key: const Key('offer-import-tremplin'),
                    onPressed: onTremplin,
                    icon: const Icon(Icons.rocket_launch_outlined),
                    label: Text(vTexts.offerImportTremplin),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
