import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/activity_log.dart';
import '../logic/papers.dart';
import '../logic/profiles.dart';
import '../state/papers_controller.dart';
import '../storage/file_sharer.dart';
import '../storage/pdf_pages.dart';
import '../storage/proof_store.dart';
import 'paper_text.dart';
import 'pdf_viewer_screen.dart';
import 'proof_viewer.dart';

/// Les documents gardés d'un sujet (relevés, bulletins, avis…), sous forme de pastilles à ouvrir
/// d'un toucher, pour les retrouver dans l'écran du sujet sans passer par « Papiers ».
class PaperShelf extends StatelessWidget {
  const PaperShelf({
    super.key,
    required this.papers,
    required this.kinds,
    this.view = const ProfileView.all(),
    this.sharer = const SystemFileSharer(),
    this.rasterizer = rasterizeSystemPdf,
    this.max = 12,
  });

  final PapersController papers;

  /// Les sortes de papiers à montrer.
  final Set<PaperKind> kinds;
  final ProfileView view;
  final FileSharer sharer;
  final PdfPageRasterizer rasterizer;
  final int max;

  /// Les papiers à montrer, du plus récent au plus ancien, ceux dont le fichier est gardé.
  List<Paper> shown() {
    final vAll = <Paper>[
      for (final vFolder in papers.foldersOfView(view))
        for (final vPaper in papers.papersFor(vFolder.id))
          if (kinds.contains(vPaper.kind) && vPaper.proof != null) vPaper,
    ]..sort((pA, pB) => pB.period.compareTo(pA.period));

    return vAll.take(max).toList();
  }

  Future<void> _open(BuildContext pContext, Paper pPaper) async {
    final vTexts = AppLocalizations.of(pContext);
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vNavigator = Navigator.of(pContext);
    final vName = pPaper.proof;
    final vStore = papers.proofs;
    if (vName == null || vStore == null) {
      return;
    }
    if (!isPdfProof(vName)) {
      final vImage = vStore.image(vName);
      if (vImage == null) {
        vMessenger.showSnackBar(SnackBar(content: Text(vTexts.proofMissing)));

        return;
      }
      await vNavigator.push(MaterialPageRoute<void>(builder: (_) => ProofViewer(image: vImage)));

      return;
    }
    final vBytes = await vStore.read(vName);
    noteActivity('papiers', 'Ouverture depuis un sujet : ${vBytes == null ? 'absent' : 'ok'}');
    if (vBytes == null) {
      vMessenger.showSnackBar(SnackBar(content: Text(vTexts.proofMissing)));

      return;
    }
    await vNavigator.push(
      MaterialPageRoute<void>(
        builder: (_) => PdfViewerScreen(
          bytes: vBytes,
          rasterize: rasterizer,
          onShare: () => sharer.shareBytes(vName, vBytes, pMime: 'application/pdf'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();

    return ListenableBuilder(
      listenable: papers,
      builder: (pContext, _) {
        final vPapers = shown();
        if (vPapers.isEmpty) {
          return const SizedBox.shrink();
        }
        final vScheme = Theme.of(pContext).colorScheme;

        return Column(
          key: const Key('paper-shelf'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.folder_copy_outlined, size: 18, color: vScheme.primary),
                const SizedBox(width: 8),
                Text(vTexts.shelfTitle, style: Theme.of(pContext).textTheme.titleSmall),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final vPaper in vPapers)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        key: Key('shelf-${vPaper.id}'),
                        avatar: Icon(
                          isPdfProof(vPaper.proof!)
                              ? Icons.picture_as_pdf_outlined
                              : Icons.photo_outlined,
                          size: 18,
                        ),
                        label: Text(
                          '${paperKindLabel(vTexts, vPaper.kind)} · '
                          '${periodText(vLocale, vPaper.period, vPaper.kind.cadence)}',
                        ),
                        onPressed: () => _open(pContext, vPaper),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
