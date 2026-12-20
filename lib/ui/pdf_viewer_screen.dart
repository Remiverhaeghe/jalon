import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/activity_log.dart';
import '../storage/pdf_pages.dart';

const _minScale = 1.0;
const _maxScale = 8.0;
const _zoomStep = 1.6;
const _doubleTapZoom = 2.5;

/// Un PDF rangé dans l'appli, lu page par page à l'écran (rendu par le moteur PDF du téléphone),
/// avec un bouton pour l'envoyer vers une autre appli ; on agrandit au pincement, au double toucher
/// ou avec les boutons + et −, et on se déplace d'un doigt dans tous les sens.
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
  final _transform = TransformationController();
  var _viewport = Size.zero;
  var _doubleTapAt = Offset.zero;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  /// Zoom de [pScale] fois autour du point [pFocal] (en coordonnées de l'écran) ; 1 revient à la
  /// page entière. Les pages restent calées en haut à gauche, sans sortir du cadre.
  void _zoomTo(double pScale, Offset pFocal) {
    final vScale = pScale.clamp(_minScale, _maxScale).toDouble();
    final vCurrent = _transform.value.getMaxScaleOnAxis();
    final vRatio = vScale / vCurrent;
    final vOldX = _transform.value.getTranslation().x;
    final vOldY = _transform.value.getTranslation().y;
    final vNext = Matrix4.diagonal3Values(vScale, vScale, 1);
    if (vScale <= _minScale) {
      _transform.value = Matrix4.identity();

      return;
    }
    vNext.setTranslationRaw(
      pFocal.dx - (pFocal.dx - vOldX) * vRatio,
      pFocal.dy - (pFocal.dy - vOldY) * vRatio,
      0,
    );
    _transform.value = vNext;
  }

  void _zoomBy(double pFactor) => _zoomTo(
    _transform.value.getMaxScaleOnAxis() * pFactor,
    Offset(_viewport.width / 2, _viewport.height / 2),
  );

  /// Double toucher : agrandit à l'endroit touché, ou revient à la page entière.
  void _toggleZoom() => _transform.value.getMaxScaleOnAxis() > 1.05
      ? _zoomTo(_minScale, _doubleTapAt)
      : _zoomTo(_doubleTapZoom, _doubleTapAt);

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
            key: const Key('pdf-zoom-out'),
            tooltip: vTexts.pdfViewerZoomOut,
            icon: const Icon(Icons.zoom_out),
            onPressed: () => _zoomBy(1 / _zoomStep),
          ),
          IconButton(
            key: const Key('pdf-zoom-in'),
            tooltip: vTexts.pdfViewerZoomIn,
            icon: const Icon(Icons.zoom_in),
            onPressed: () => _zoomBy(_zoomStep),
          ),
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

          return LayoutBuilder(
            builder: (pLayout, pBox) {
              _viewport = Size(pBox.maxWidth, pBox.maxHeight);

              // Un seul geste pour tout : pincer, glisser dans tous les sens, double toucher
              return GestureDetector(
                onDoubleTapDown: (pDetails) => _doubleTapAt = pDetails.localPosition,
                onDoubleTap: _toggleZoom,
                child: InteractiveViewer(
                  transformationController: _transform,
                  constrained: false,
                  minScale: _minScale,
                  maxScale: _maxScale,
                  child: SizedBox(
                    width: pBox.maxWidth,
                    child: Column(
                      children: [
                        for (final (vIndex, vPage) in vPages.indexed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Image.memory(
                              vPage,
                              key: Key('pdf-page-$vIndex'),
                              width: pBox.maxWidth,
                              fit: BoxFit.fitWidth,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
