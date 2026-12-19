import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';

/// Une photo de papier en grand, qu'on peut agrandir au pincement.
class ProofViewer extends StatelessWidget {
  const ProofViewer({super.key, required this.image});

  final ImageProvider image;

  @override
  Widget build(BuildContext pContext) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(pContext).factProof)),
    body: SafeArea(
      child: InteractiveViewer(
        maxScale: 5,
        child: Center(child: Image(image: image)),
      ),
    ),
  );
}
