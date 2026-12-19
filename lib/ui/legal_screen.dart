import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';

/// Mentions légales : qui édite l'appli, ce qui reste sur le téléphone, ce que valent les calculs.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.legalTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            vTexts.legalBody,
            key: const Key('legal-body'),
            style: Theme.of(pContext).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}
