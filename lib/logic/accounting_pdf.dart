import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'pdf_borne.dart';
import 'savs_pdf.dart' show pdfSafe;
import 'text_pdf.dart' show wrapText;

const _margin = 40.0;
const _pageWidth = 595.0;
const _pageHeight = 842.0;
const _bottom = _pageHeight - 50;

/// Facture à joindre au dossier : son nom dans le dossier et son contenu (photo ou PDF).
class AccountingInvoice {
  const AccountingInvoice(this.name, this.bytes);

  final String name;
  final Uint8List bytes;

  bool get isPdf => name.toLowerCase().endsWith('.pdf');
}

/// Dossier du comptable en un PDF chiffré (AES 256) par [pPassword] : le titre et les lignes de
/// l'année (« # » pour un intertitre), puis une page par facture photographiée, chacune titrée de
/// son nom ; les factures en PDF sont jointes au document. Sans mot de passe, rien n'est chiffré.
Future<Uint8List> buildAccountingPdf({
  required String pTitle,
  required List<String> pLines,
  List<AccountingInvoice> pInvoices = const [],
  String? pPassword,
}) async {
  final vDocument = PdfDocument();
  if (pPassword != null && pPassword.isNotEmpty) {
    vDocument.security
      ..algorithm = PdfEncryptionAlgorithm.aesx256Bit
      ..userPassword = pPassword
      ..ownerPassword = pPassword;
  }
  final vFont = PdfStandardFont(PdfFontFamily.helvetica, 10);
  final vBold = PdfStandardFont(PdfFontFamily.helvetica, 12, style: PdfFontStyle.bold);
  final vTitle = PdfStandardFont(PdfFontFamily.helvetica, 16, style: PdfFontStyle.bold);
  var vPage = vDocument.pages.add();
  var vY = _margin;

  void write(String pText, PdfFont pFont, double pHeight) {
    if (vY + pHeight > _bottom) {
      vPage = vDocument.pages.add();
      vY = _margin;
    }
    vPage.graphics.drawString(
      pdfSafe(pText),
      pFont,
      brush: PdfBrushes.black,
      bounds: Rect.fromLTWH(_margin, vY, _pageWidth - 2 * _margin, pHeight),
    );
    vY += pHeight;
  }

  drawPdfBorne(vPage.graphics, _margin - 6, vY - 6, 32);
  vPage.graphics.drawString(
    pdfSafe(pTitle),
    vTitle,
    brush: PdfBrushes.black,
    bounds: Rect.fromLTWH(_margin + 34, vY, _pageWidth - 2 * _margin - 34, 28),
  );
  vY += 28;
  for (final vLine in pLines) {
    if (vLine.isEmpty) {
      vY += 8;
    } else if (vLine.startsWith('# ')) {
      vY += 6;
      write(vLine.substring(2), vBold, 18);
    } else {
      for (final vPart in wrapText(vLine)) {
        write(vPart, vFont, 14);
      }
    }
  }

  for (final vInvoice in pInvoices) {
    if (vInvoice.isPdf) {
      vDocument.attachments.add(PdfAttachment(vInvoice.name, vInvoice.bytes));
      continue;
    }
    final vImagePage = vDocument.pages.add();
    vImagePage.graphics.drawString(
      pdfSafe(vInvoice.name),
      vBold,
      brush: PdfBrushes.black,
      bounds: const Rect.fromLTWH(_margin, _margin, _pageWidth - 2 * _margin, 18),
    );
    final vImage = PdfBitmap(vInvoice.bytes);
    final vBoxWidth = _pageWidth - 2 * _margin;
    final vBoxHeight = _bottom - _margin - 28;
    final vScale = [
      vBoxWidth / vImage.width,
      vBoxHeight / vImage.height,
      1.0,
    ].reduce((pA, pB) => pA < pB ? pA : pB);
    vImagePage.graphics.drawImage(
      vImage,
      Rect.fromLTWH(_margin, _margin + 28, vImage.width * vScale, vImage.height * vScale),
    );
  }

  final vBytes = Uint8List.fromList(await vDocument.save());
  vDocument.dispose();

  return vBytes;
}
