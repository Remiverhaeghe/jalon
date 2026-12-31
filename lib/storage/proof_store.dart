import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cryptography/cryptography.dart' show Sha256;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';

import '../logic/eml_reader.dart';
import '../logic/proof_crypto.dart';
import '../logic/proof_kind.dart';
import 'document_scanner.dart';
import 'eml_import.dart';
import 'key_vault.dart';
import 'pdf_compress.dart';
import 'pdf_split.dart';
import 'pdf_text.dart';
import 'pdf_pages.dart';
import 'text_recognizer.dart';
import '../logic/activity_log.dart';

/// D'où vient la pièce jointe d'une facture ou d'une notice : une photo, un fichier PDF, ou un
/// scan de plusieurs pages, recadrées par le téléphone et réunies en un PDF.
enum ProofSource { camera, gallery, pdf, scan }

/// Vrai quand [pBytes] porte l'en-tête d'un PDF dans son premier kilo-octet.
bool looksLikePdf(List<int> pBytes) {
  final vHead = String.fromCharCodes(pBytes.take(1024));

  return vHead.contains('%PDF');
}

/// Vrai quand le fichier [pName] est un PDF.
bool isPdfProof(String pName) => pName.toLowerCase().endsWith('.pdf');

/// Pièce jointe d'une facture ou d'une notice, rangée chiffrée dans le dossier de l'appli, sur le
/// téléphone ; remplacée par une version en mémoire dans les tests.
abstract interface class ProofStore {
  /// Prend ou choisit une pièce pour l'élément [pItemId], la range chez l'appli et rend son nom de
  /// fichier ; null quand l'utilisateur renonce (ou que le fichier choisi n'est pas un PDF).
  Future<String?> add(String pItemId, ProofSource pSource);

  /// Choisit plusieurs PDF d'un coup et les range chez l'appli ; rend pour chacun l'identifiant que
  /// [pNewId] a donné et le nom du fichier rangé. Vide quand on renonce.
  Future<List<(String, String)>> addPdfs(String Function() pNewId);

  /// Range des fichiers déjà en main (récupérés sur le PC) comme [addPdfs] : chacun est chiffré ;
  /// seuls les PDF, les JPEG et les PNG sont gardés, le reste est écarté.
  Future<List<(String, String)>> addFileBytes(String Function() pNewId, List<Uint8List> pFiles);

  /// Image du fichier [pName] ; null quand il n'existe plus ou qu'il est un PDF.
  ImageProvider? image(String pName);

  /// Place prise sur le téléphone par le fichier [pName] et son texte de recherche, en octets ;
  /// null quand il n'existe plus.
  Future<int?> sizeOf(String pName);

  /// Empreinte (SHA-256, en hexadécimal) du contenu déchiffré de [pName] : deux fichiers de même
  /// empreinte sont identiques. Null quand il n'existe plus ou n'est plus lisible.
  Future<String?> digest(String pName);

  /// Contenu déchiffré du fichier [pName] ; null quand il n'existe plus ou n'est plus lisible.
  Future<Uint8List?> read(String pName);

  /// Texte lu sur la photo [pName], sur le téléphone ; null pour un PDF, un fichier absent ou une
  /// photo sans texte lisible.
  Future<String?> readText(String pName);

  /// Prend ou choisit une photo (ou un PDF) et rend le texte lu dessus, sans la ranger : sert à remplir un
  /// nouvel élément depuis une facture. Null quand on renonce ou que rien n'est lisible.
  Future<String?> readPhoto(ProofSource pSource);

  /// Texte de la photo [pName] pour la recherche : lu une seule fois puis gardé chiffré à côté
  /// de la photo, pour ne pas relire l'image à chaque recherche. Null pour un PDF, un fichier
  /// absent ou une photo sans texte lisible.
  Future<String?> searchText(String pName);

  /// Range [pBytes] sous le nom [pName] (restauration d'une sauvegarde) ; sans effet pour un nom
  /// qui sortirait du dossier.
  Future<void> put(String pName, Uint8List pBytes);

  /// Efface le fichier [pName] ; sans effet s'il n'existe pas.
  Future<void> remove(String pName);
}

/// Ce que l'utilisateur a choisi : l'extension du fichier à ranger et son contenu.
class PickedProof {
  const PickedProof(this.extension, this.bytes, {this.pages = const []});

  final String extension;
  final Future<Uint8List> Function() bytes;

  /// Images des pages d'un scan, le temps de lire leur texte ; effacées ensuite.
  final List<String> pages;
}

/// Choix d'une pièce : rend ce qui a été choisi, ou null quand on renonce.
typedef ProofPicker = Future<PickedProof?> Function(ProofSource pSource);

/// Choix de plusieurs documents ou photos à la fois : rend ce qui a été choisi (rien quand on
/// renonce ; les fichiers qui ne sont ni PDF, ni photo, ni mail sont écartés).
typedef ProofBatchPicker = Future<List<PickedProof>> Function();

/// Sélecteur de fichiers du système : plusieurs PDF, photos ou mails d'un coup. La sélection est
/// tracée au journal (nombres seulement).
Future<List<PickedProof>> pickSystemPdfs() async {
  final vFiles = await FilePicker.pickFiles();
  final rPicked = <PickedProof>[];
  var vMails = 0;
  var vIgnored = 0;
  for (final vFile in vFiles) {
    final vBytes = await vFile.readAsBytes();
    final vOwn = proofExtensionOf(vBytes);
    if (vOwn != null) {
      rPicked.add(PickedProof(vOwn, () async => vBytes));
    } else if (looksLikeEml(vBytes)) {
      vMails++;
      for (final vPart in await filesOfEml(vBytes)) {
        rPicked.add(PickedProof(proofExtensionOf(vPart) ?? 'pdf', () async => vPart));
      }
    } else {
      vIgnored++;
    }
  }
  final vPdfs = rPicked.where((pOne) => pOne.extension == 'pdf').length;
  noteActivity(
    'import',
    'sélection : ${vFiles.length} choisis, ${rPicked.length} gardés '
        '($vPdfs PDF, ${rPicked.length - vPdfs} photos, $vMails mails), $vIgnored ignorés',
    pLevel: vIgnored > 0 ? LogLevel.warning : LogLevel.info,
  );

  return rPicked;
}

/// Appareil photo, galerie et sélecteur de fichiers du système : l'appli ne demande aucune
/// permission, c'est l'application du système qui donne la photo ou le fichier. Les photos sont
/// redimensionnées et compressées pour rester légères.
Future<PickedProof?> pickSystemProof(ProofSource pSource) async {
  if (pSource == ProofSource.scan) {
    return scanSystemDocument();
  }
  if (pSource == ProofSource.pdf) {
    final vFile = await FilePicker.pickFile();
    if (vFile == null) {
      return null;
    }
    final vBytes = await vFile.readAsBytes();
    // Un PDF porte « %PDF » dans son premier kilo-octet (certains logiciels écrivent quelques
    // octets avant) : tout autre fichier choisi par erreur est refusé
    if (!looksLikePdf(vBytes)) {
      return null;
    }

    return PickedProof('pdf', () async => vBytes);
  }
  final vPhoto = await ImagePicker().pickImage(
    source: pSource == ProofSource.camera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 1600,
    imageQuality: 80,
  );

  return vPhoto == null ? null : PickedProof('jpg', vPhoto.readAsBytes);
}

/// Pièces jointes dans un dossier de l'appli, chiffrées en AES-256-GCM avec la clé du coffre. Une
/// ancienne photo en clair reste lisible et se chiffre à sa première lecture.
class FileProofStore implements ProofStore {
  /// Suffixe du fichier chiffré qui garde le texte lu sur une photo, pour la recherche.
  static const textSuffix = '.texte';

  FileProofStore(
    this.folder, {
    this.picker = pickSystemProof,
    this.batchPicker = pickSystemPdfs,
    this.recognizer = recognizeSystemText,
    this.vault = const SecureKeyVault(),
    this.pdfReader = readPdfText,
    this.pdfRasterizer = rasterizeSystemPdf,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Lecture du texte d'un PDF importé, sur le téléphone.
  final PdfTextReader pdfReader;

  /// Dessin des pages d'un PDF sans texte (un scan), pour les lire par reconnaissance de texte.
  final PdfPageRasterizer pdfRasterizer;

  final Directory folder;
  final ProofPicker picker;
  final ProofBatchPicker batchPicker;
  final TextRecognizerFn recognizer;
  final KeyVault vault;
  final DateTime Function() _clock;

  @override
  Future<String?> add(String pItemId, ProofSource pSource) async {
    final vPicked = await picker(pSource);

    return vPicked == null ? null : _keep(pItemId, vPicked);
  }

  @override
  Future<List<(String, String)>> addPdfs(String Function() pNewId) async {
    final rKept = <(String, String)>[];
    for (final vPicked in await batchPicker()) {
      for (final vPart in await _parts(vPicked)) {
        final vId = pNewId();
        rKept.add((vId, await _keep(vId, vPart)));
      }
    }

    return rKept;
  }

  @override
  Future<List<(String, String)>> addFileBytes(
    String Function() pNewId,
    List<Uint8List> pFiles,
  ) async {
    final rKept = <(String, String)>[];
    for (final vFile in pFiles) {
      for (final vBytes in looksLikeEml(vFile) ? await filesOfEml(vFile) : [vFile]) {
        final vExtension = proofExtensionOf(vBytes);
        if (vExtension == null) {
          continue;
        }
        final vWhole = PickedProof(vExtension, () async => vBytes);
        for (final vPart in await _parts(vWhole)) {
          final vId = pNewId();
          rKept.add((vId, await _keep(vId, vPart)));
        }
      }
    }

    return rKept;
  }

  /// Un PDF de plusieurs papiers à la suite (un scan général) devient un fichier par papier ; tout
  /// autre fichier reste tel quel.
  Future<List<PickedProof>> _parts(PickedProof pPicked) async {
    if (pPicked.extension != 'pdf') {
      return [pPicked];
    }
    final vBytes = await pPicked.bytes();
    final vParts = await splitGeneralPdf(vBytes, pOcr: _ocrPages);

    final vKept = vParts.length < 2 ? [vBytes] : vParts;

    return [for (final vPart in vKept) PickedProof('pdf', () => _lighten(vPart))];
  }

  /// Un PDF scanné lourd est recompressé avant d'être rangé ; un PDF avec texte reste intact.
  Future<Uint8List> _lighten(Uint8List pPdf) => compressScannedPdf(
    pPdf,
    pRasterize: pdfRasterizer,
    pHasText: pdfReader(pPdf).trim().isNotEmpty,
  );

  /// Texte des pages [pPages] d'un PDF scanné : chaque page est dessinée, lue, puis son image
  /// disparaît.
  Future<Map<int, String>> _ocrPages(Uint8List pPdf, List<int> pPages) async {
    final rTexts = <int, String>{};
    final vImages = await pdfRasterizer(pPdf, pMaxPages: splitMaxPages);
    for (final vAt in pPages) {
      if (vAt >= vImages.length) {
        continue;
      }
      final vText = await _recognize(vImages[vAt]);
      if (vText != null && vText.trim().isNotEmpty) {
        rTexts[vAt] = vText.trim();
      }
    }

    return rTexts;
  }

  /// Range [pPicked] chiffré sous un nom tiré de [pItemId] et rend ce nom.
  Future<String> _keep(String pItemId, PickedProof pPicked) async {
    await folder.create(recursive: true);
    final rName = '$pItemId-${_clock().millisecondsSinceEpoch}.${pPicked.extension}';
    final vKey = await vault.key();
    final vSealed = await sealBytes(await pPicked.bytes(), vKey);
    await File('${folder.path}/$rName').writeAsBytes(vSealed, flush: true);
    if (pPicked.pages.isNotEmpty) {
      await _keepScanText(rName, pPicked.pages, vKey);
    }

    return rName;
  }

  @override
  ImageProvider? image(String pName) {
    final vFile = _file(pName);
    if (vFile == null || !vFile.existsSync() || isPdfProof(pName)) {
      return null;
    }

    return SealedImage(vFile.path, () => read(pName));
  }

  @override
  Future<String?> digest(String pName) async {
    final vBytes = await read(pName);
    if (vBytes == null) {
      return null;
    }
    final vHash = await Sha256().hash(vBytes);

    return [for (final vByte in vHash.bytes) vByte.toRadixString(16).padLeft(2, '0')].join();
  }

  @override
  Future<int?> sizeOf(String pName) async {
    final vFile = _file(pName);
    if (vFile == null || !await vFile.exists()) {
      return null;
    }
    final vText = _file('$pName$textSuffix');

    return await vFile.length() +
        (vText != null && await vText.exists() ? await vText.length() : 0);
  }

  @override
  Future<Uint8List?> read(String pName) async {
    final vFile = _file(pName);
    if (vFile == null || !await vFile.exists()) {
      return null;
    }
    final vStored = await vFile.readAsBytes();
    final vKey = await vault.key();
    if (isSealedBytes(vStored)) {
      return openBytes(vStored, vKey);
    }
    // Ancienne pièce en clair : on la rend telle quelle et on la chiffre pour la suite
    try {
      await vFile.writeAsBytes(await sealBytes(vStored, vKey), flush: true);
    } on FileSystemException catch (pError) {
      developer.log('Pièce non chiffrée : $pError', name: 'jalon.photos');
      noteActivity('photos', 'Pièce non chiffrée : ${pError.runtimeType}', pLevel: LogLevel.error);
    }

    return vStored;
  }

  @override
  Future<String?> readText(String pName) async {
    if (isPdfProof(pName)) {
      return null;
    }
    final vBytes = await read(pName);
    if (vBytes == null) {
      return null;
    }

    return _recognize(vBytes);
  }

  @override
  Future<String?> readPhoto(ProofSource pSource) async {
    if (pSource == ProofSource.scan) {
      return null;
    }
    final vPicked = await picker(pSource);
    if (pSource == ProofSource.pdf) {
      // Un contrat PDF : son texte est lu sur le téléphone, le fichier n'est pas rangé
      if (vPicked == null) {
        return null;
      }
      return _pdfTextOf(await vPicked.bytes());
    }

    return vPicked == null ? null : _recognize(await vPicked.bytes());
  }

  /// Lit le texte de chaque page d'un scan et le garde chiffré pour la recherche, puis efface les
  /// images des pages : seul le PDF chiffré reste sur le téléphone.
  Future<void> _keepScanText(String pName, List<String> pPages, List<int> pKey) async {
    final vTexts = <String>[];
    for (final vPage in pPages) {
      try {
        final vText = await recognizer(vPage);
        if (vText != null && vText.trim().isNotEmpty) {
          vTexts.add(vText.trim());
        }
      } on Exception catch (pError) {
        developer.log('Page du scan illisible : $pError', name: 'jalon.photos');
        noteActivity(
          'photos',
          'Page du scan illisible : ${pError.runtimeType}',
          pLevel: LogLevel.error,
        );
      }
      try {
        await File(vPage).delete();
      } on FileSystemException catch (pError) {
        developer.log('Page du scan non effacée : $pError', name: 'jalon.photos');
        noteActivity(
          'photos',
          'Page du scan non effacée : ${pError.runtimeType}',
          pLevel: LogLevel.warning,
        );
      }
    }
    final vSaved = _file('$pName$textSuffix');
    if (vSaved != null) {
      await vSaved.writeAsBytes(
        await sealBytes(utf8.encode(vTexts.join('\n\n')), pKey),
        flush: true,
      );
    }
  }

  @override
  Future<String?> searchText(String pName) async {
    final vSaved = _file('$pName$textSuffix');
    if (vSaved == null) {
      return null;
    }
    final vKey = await vault.key();
    if (await vSaved.exists()) {
      final vBytes = await openBytes(await vSaved.readAsBytes(), vKey);
      final vText = vBytes == null ? '' : utf8.decode(vBytes, allowMalformed: true);

      return vText.isEmpty ? null : vText;
    }
    // Un PDF importé se lit par son texte ; celui d'un scan a gardé son texte à l'ajout
    final rText = isPdfProof(pName) ? await _pdfText(pName) : await readText(pName);
    noteActivity(
      'lecture',
      '${isPdfProof(pName) ? 'PDF' : 'Photo'} lu : ${rText == null ? 'aucun texte' : '${rText.length} caractères'}',
    );
    try {
      // Un PDF dont la lecture a échoué n'est pas gardé vide : il sera relu à la prochaine lecture
      if ((rText != null || !isPdfProof(pName)) && await _file(pName)!.exists()) {
        // Une photo sans texte garde un fichier vide : elle n'est pas relue à chaque recherche
        await vSaved.writeAsBytes(await sealBytes(utf8.encode(rText ?? ''), vKey), flush: true);
      }
    } on FileSystemException catch (pError) {
      developer.log('Texte de la photo non gardé : $pError', name: 'jalon.photos');
      noteActivity(
        'photos',
        'Texte de la photo non gardé : ${pError.runtimeType}',
        pLevel: LogLevel.error,
      );
    }

    return rText;
  }

  /// Texte d'un PDF rangé ; null quand il n'a pas de texte (PDF d'images) ou qu'il est illisible.
  Future<String?> _pdfText(String pName) async {
    final vBytes = await read(pName);
    if (vBytes == null) {
      return null;
    }

    return _pdfTextOf(vBytes);
  }

  /// Texte d'un PDF : son texte propre, ou à défaut, quand c'est un scan, celui que la
  /// reconnaissance de texte lit sur les images de ses premières pages.
  Future<String?> _pdfTextOf(Uint8List pBytes) async {
    try {
      final vText = pdfReader(pBytes).trim();
      if (vText.isNotEmpty) {
        return vText;
      }
    } on Object catch (pError) {
      developer.log('Lecture du PDF impossible : ${pError.runtimeType}', name: 'jalon.photos');
      noteActivity(
        'photos',
        'Lecture du PDF impossible : ${pError.runtimeType}',
        pLevel: LogLevel.error,
      );

      return null;
    }

    return _ocrPdf(pBytes);
  }

  /// Lit un PDF sans texte page par page : chaque page est dessinée, lue, puis son image effacée.
  Future<String?> _ocrPdf(Uint8List pBytes) async {
    final vSpan = startSpan('lecture', 'lecture d\'un PDF scanné');
    try {
      final vPages = await pdfRasterizer(pBytes, pMaxPages: ocrMaxPages);
      final vTexts = <String>[];
      for (final vPage in vPages) {
        final vText = await _recognize(vPage);
        if (vText != null && vText.trim().isNotEmpty) {
          vTexts.add(vText.trim());
        }
      }
      vSpan.end('${vPages.length} page(s) dessinée(s), ${vTexts.length} lue(s)');

      return vTexts.isEmpty ? null : vTexts.join('\n');
    } on Object catch (pError) {
      vSpan.end('PDF scanné illisible : ${pError.runtimeType}', pLevel: LogLevel.error);

      return null;
    }
  }

  /// Texte de la photo [pBytes], lu par ML Kit.
  Future<String?> _recognize(Uint8List pBytes) async {
    // ML Kit lit un fichier : la photo déchiffrée n'existe en clair que le temps de la lecture
    final vTemp = File(
      '${Directory.systemTemp.path}/jalon-lecture-${_clock().microsecondsSinceEpoch}.jpg',
    );
    try {
      await vTemp.writeAsBytes(pBytes, flush: true);

      return await recognizer(vTemp.path);
    } on Exception catch (pError) {
      developer.log('Lecture de la photo impossible : $pError', name: 'jalon.photos');
      noteActivity(
        'photos',
        'Lecture de la photo impossible : ${pError.runtimeType}'
            '${pError is PlatformException ? ' (code ${pError.code})' : ''}',
        pLevel: LogLevel.error,
      );

      return null;
    } finally {
      try {
        if (await vTemp.exists()) {
          await vTemp.delete();
        }
      } on FileSystemException catch (pError) {
        developer.log('Copie de lecture non effacée : $pError', name: 'jalon.photos');
        noteActivity(
          'photos',
          'Copie de lecture non effacée : ${pError.runtimeType}',
          pLevel: LogLevel.warning,
        );
      }
    }
  }

  @override
  Future<void> put(String pName, Uint8List pBytes) async {
    final vFile = _file(pName);
    if (vFile == null) {
      return;
    }
    await folder.create(recursive: true);
    await vFile.writeAsBytes(await sealBytes(pBytes, await vault.key()), flush: true);
  }

  /// Efface toutes les pièces du dossier, y compris celles qu'aucune donnée ne cite plus (« Tout
  /// effacer »). Une pièce qui résiste est notée au journal sans arrêter les autres.
  Future<void> removeAll() async {
    try {
      if (!await folder.exists()) {
        return;
      }
      await for (final vEntry in folder.list()) {
        try {
          await vEntry.delete(recursive: true);
        } on FileSystemException catch (pError) {
          noteActivity(
            'photos',
            'Pièce non effacée : ${pError.runtimeType}',
            pLevel: LogLevel.warning,
          );
        }
      }
    } on FileSystemException catch (pError) {
      noteActivity('photos', 'Dossier illisible : ${pError.runtimeType}', pLevel: LogLevel.warning);
    }
  }

  @override
  Future<void> remove(String pName) async {
    for (final vFile in [_file(pName), _file('$pName$textSuffix')]) {
      try {
        if (vFile != null && await vFile.exists()) {
          await vFile.delete();
        }
      } on FileSystemException catch (pError) {
        developer.log('Pièce non effacée : $pError', name: 'jalon.photos');
        noteActivity(
          'photos',
          'Pièce non effacée : ${pError.runtimeType}',
          pLevel: LogLevel.warning,
        );
      }
    }
  }

  /// Fichier du dossier de l'appli ; null pour un nom qui en sortirait (sauvegarde trafiquée).
  File? _file(String pName) {
    if (pName.isEmpty || pName.contains('/') || pName.contains(r'\') || pName.contains('..')) {
      return null;
    }

    return File('${folder.path}/$pName');
  }
}

/// Image dont les octets sont déchiffrés au moment de l'afficher : le fichier chiffré n'est jamais
/// décodé tel quel et rien n'est écrit en clair sur le téléphone.
@immutable
class SealedImage extends ImageProvider<SealedImage> {
  const SealedImage(this.path, this.load);

  final String path;
  final Future<Uint8List?> Function() load;

  @override
  Future<SealedImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<SealedImage>(this);

  @override
  ImageStreamCompleter loadImage(SealedImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _codec(decode), scale: 1);

  Future<ui.Codec> _codec(ImageDecoderCallback pDecode) async {
    final vBytes = await load();
    if (vBytes == null) {
      throw StateError('Pièce jointe illisible : $path');
    }

    return pDecode(await ui.ImmutableBuffer.fromUint8List(vBytes));
  }

  @override
  bool operator ==(Object other) => other is SealedImage && other.path == path;

  @override
  int get hashCode => path.hashCode;
}
