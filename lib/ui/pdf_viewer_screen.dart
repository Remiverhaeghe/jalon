import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/activity_log.dart';
import '../storage/pdf_pages.dart';

/// Un PDF rangé dans l'appli, lu page par page à l'écran (rendu par le moteur PDF du téléphone),
/// avec un bouton pour l'envoyer vers une autre appli ; chaque page s'agrandit au pincement.
class PdfViewerScreen extends StatefulWidget {
  const PdfViewerScreen({
    super.key,
    required this.bytes,
    required this.onShare,
    this.rasterize = rasterizeSystemPdf,
  });

  final Uint8List bytes;
  final Future<void> Function() onShare;
  final PdfPageRasterizer rasterize;

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  late final Future<List<Uint8List>> _pages = _render();

  Future<List<Uint8List>> _render() async {
    try {
      final vPages = await widget.rasterize(widget.bytes, pMaxPages: viewerMaxPages);
      noteActivity('papiers', 'Visionneuse PDF : ${vPages.length} page(s) dessinée(s)');

      return vPages;
    } on Object catch (pError) {
      noteActivity('papiers', 'Visionneuse PDF : échec du dessin (${pError.runtimeType})');

      return const [];
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(
        title: Text(vTexts.papersOpenPaper),
        actions: [
          IconButton(
            key: const Key('pdf-share'),
            tooltip: vTexts.pdfViewerShare,
            icon: const Icon(Icons.ios_share),
            onPressed: widget.onShare,
          ),
        ],
      ),
      body: FutureBuilder<List<Uint8List>>(
        future: _pages,
        builder: (pContext, pSnapshot) {
          final vPages = pSnapshot.data;
          if (vPages == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (vPages.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(vTexts.pdfViewerUnreadable, key: const Key('pdf-unreadable')),
              ),
            );
          }

          return InteractiveViewer(
            maxScale: 5,
            child: ListView(
              children: [
                for (final (vIndex, vPage) in vPages.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Image.memory(vPage, key: Key('pdf-page-$vIndex'), fit: BoxFit.fitWidth),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
