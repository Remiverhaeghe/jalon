import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';

/// Tête du formulaire d'un élément : on donne un document (contrat PDF, facture, photo) et le nom,
/// le prix, le rythme, le préavis et le numéro de client se remplissent tout seuls ; rien n'est
/// enregistré avant que l'utilisateur valide.
class FillFromDocumentCard extends StatelessWidget {
  const FillFromDocumentCard({super.key, required this.onInvoice, this.onContract});

  final VoidCallback onInvoice;

  /// Absent hors abonnement : un contrat n'y dit ni préavis ni rythme de paiement.
  final VoidCallback? onContract;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Card(
      key: const Key('fill-card'),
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
                    vTexts.fillCardTitle,
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(vTexts.fillCardBody),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onContract != null)
                  FilledButton.tonalIcon(
                    key: const Key('contract-fill'),
                    onPressed: onContract,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(vTexts.fillCardContract),
                  ),
                FilledButton.tonalIcon(
                  key: const Key('invoice-fill'),
                  onPressed: onInvoice,
                  icon: const Icon(Icons.document_scanner_outlined),
                  label: Text(vTexts.fillCardInvoice),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
