import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/proof_crypto.dart';
import 'package:jalon/logic/text_pdf.dart';
import 'package:jalon/storage/key_vault.dart';
import 'package:jalon/storage/proof_store.dart';

void main() {
  late Directory vRoot;
  late Directory vProofs;
  final vVault = MemoryKeyVault();
  final vPhoto = Uint8List.fromList([1, 2, 3]);

  setUp(() async {
    vRoot = await Directory.systemTemp.createTemp('jalon_proofs');
    vProofs = Directory('${vRoot.path}/proofs');
  });

  tearDown(() => vRoot.delete(recursive: true));

  FileProofStore build({PickedProof? pPicked}) => FileProofStore(
    vProofs,
    picker: (pSource) async => pPicked,
    vault: vVault,
    clock: () => DateTime.fromMillisecondsSinceEpoch(1234),
  );

  PickedProof photo() => PickedProof('jpg', () async => vPhoto);

  test('add range la photo chiffrée sous le nom de l\'élément, et read la rend en clair', () async {
    final vStore = build(pPicked: photo());

    final vName = await vStore.add('abo', ProofSource.camera);

    expect(vName, 'abo-1234.jpg');
    final vOnDisk = File('${vProofs.path}/abo-1234.jpg').readAsBytesSync();
    expect(isSealedBytes(vOnDisk), isTrue);
    expect(vOnDisk, isNot(vPhoto));
    expect(await vStore.read(vName!), vPhoto);
    expect(vStore.image(vName), isA<SealedImage>());
  });

  test('un PDF garde son extension et n\'a pas d\'image', () async {
    final vStore = build(pPicked: PickedProof('pdf', () async => Uint8List.fromList([37, 80])));

    final vName = (await vStore.add('abo', ProofSource.pdf))!;

    expect(vName, endsWith('.pdf'));
    expect(isPdfProof(vName), isTrue);
    expect(vStore.image(vName), isNull);
    expect(await vStore.read(vName), [37, 80]);
  });

  test('une ancienne photo en clair reste lisible puis est chiffrée', () async {
    await vProofs.create(recursive: true);
    final vFile = File('${vProofs.path}/vieille.jpg')..writeAsBytesSync([9, 8, 7, 6, 5]);
    final vStore = build();

    expect(await vStore.read('vieille.jpg'), [9, 8, 7, 6, 5]);
    expect(isSealedBytes(vFile.readAsBytesSync()), isTrue);
    expect(await vStore.read('vieille.jpg'), [9, 8, 7, 6, 5]);
  });

  test('avec une autre clé, la pièce n\'est pas lisible', () async {
    final vName = (await build(pPicked: photo()).add('abo', ProofSource.camera))!;
    final vOther = FileProofStore(
      vProofs,
      vault: MemoryKeyVault(List.generate(32, (pIndex) => 100 + pIndex)),
    );

    expect(await vOther.read(vName), isNull);
  });

  test('renoncer à la photo ne crée rien', () async {
    final vStore = build();

    expect(await vStore.add('abo', ProofSource.gallery), isNull);
    expect(vProofs.existsSync(), isFalse);
  });

  test('remove efface le fichier, et un fichier absent ne fait pas d\'erreur', () async {
    final vStore = build(pPicked: photo());
    final vName = (await vStore.add('abo', ProofSource.camera))!;

    await vStore.remove(vName);
    await vStore.remove(vName);

    expect(File('${vProofs.path}/$vName').existsSync(), isFalse);
    expect(vStore.image(vName), isNull);
    expect(await vStore.read(vName), isNull);
  });

  test('un nom qui sort du dossier est refusé, sans toucher aux autres fichiers', () async {
    final vOutside = File('${vRoot.path}/camera.jpg')..writeAsBytesSync([1, 2, 3]);
    final vStore = build();

    expect(vStore.image('../camera.jpg'), isNull);
    expect(vStore.image(r'..\camera.jpg'), isNull);
    expect(vStore.image(''), isNull);
    expect(await vStore.read('../camera.jpg'), isNull);
    await vStore.remove('../camera.jpg');
    expect(vOutside.existsSync(), isTrue);
  });

  test('readPhoto lit la photo prise sans la ranger, et efface la copie de lecture', () async {
    String? vReadPath;
    final vStore = FileProofStore(
      vProofs,
      picker: (pSource) async => photo(),
      recognizer: (pPath) async {
        vReadPath = pPath;
        expect(File(pPath).readAsBytesSync(), vPhoto);

        return 'Facture du 04/11/2026';
      },
      vault: vVault,
    );

    expect(await vStore.readPhoto(ProofSource.gallery), 'Facture du 04/11/2026');
    expect(File(vReadPath!).existsSync(), isFalse);
    expect(vProofs.existsSync(), isFalse);
  });

  test('readPhoto rend null quand on renonce ou pour un PDF', () async {
    var vCalls = 0;
    final vStore = FileProofStore(
      vProofs,
      picker: (pSource) async => null,
      recognizer: (pPath) async {
        vCalls++;

        return 'texte';
      },
      vault: vVault,
    );

    expect(await vStore.readPhoto(ProofSource.camera), isNull);
    expect(await vStore.readPhoto(ProofSource.pdf), isNull);
    expect(vCalls, 0);
  });

  test('readPhoto lit le texte d\'un PDF choisi sans le ranger', () async {
    final vStore = FileProofStore(
      vProofs,
      picker: (pSource) async => PickedProof('pdf', () async => Uint8List.fromList([1, 2, 3])),
      pdfReader: (pBytes) => '  Préavis de 2 mois  ',
      recognizer: (pPath) async => null,
      vault: vVault,
    );

    expect(await vStore.readPhoto(ProofSource.pdf), 'Préavis de 2 mois');
    expect(vProofs.existsSync(), isFalse);
  });

  test('un PDF sans texte ne rend rien', () async {
    final vStore = FileProofStore(
      vProofs,
      picker: (pSource) async => PickedProof('pdf', () async => Uint8List.fromList([1])),
      pdfReader: (pBytes) => '   ',
      pdfRasterizer: (pBytes, {pMaxPages = 4}) async => const [],
      recognizer: (pPath) async => null,
      vault: vVault,
    );

    expect(await vStore.readPhoto(ProofSource.pdf), isNull);
  });

  test('un PDF scanné sans texte est lu page par page par la reconnaissance de texte', () async {
    final vRead = <int>[];
    final vStore = FileProofStore(
      vProofs,
      picker: (pSource) async => PickedProof('pdf', () async => Uint8List.fromList([1])),
      pdfReader: (pBytes) => '',
      pdfRasterizer: (pBytes, {pMaxPages = 4}) async => [
        Uint8List.fromList([10]),
        Uint8List.fromList([20]),
      ],
      recognizer: (pPath) async {
        vRead.add(File(pPath).readAsBytesSync().first);

        return 'Page ${vRead.length} : préavis de 2 mois';
      },
      vault: vVault,
    );

    final vText = await vStore.readPhoto(ProofSource.pdf);

    expect(vText, 'Page 1 : préavis de 2 mois\nPage 2 : préavis de 2 mois');
    expect(vRead, [10, 20]);
  });

  test('un PDF qui a du texte n\'est pas dessiné', () async {
    var vDrawn = 0;
    final vStore = FileProofStore(
      vProofs,
      picker: (pSource) async => PickedProof('pdf', () async => Uint8List.fromList([1])),
      pdfReader: (pBytes) => 'Texte déjà présent',
      pdfRasterizer: (pBytes, {pMaxPages = 4}) async {
        vDrawn++;

        return const [];
      },
      recognizer: (pPath) async => 'inutile',
      vault: vVault,
    );

    expect(await vStore.readPhoto(ProofSource.pdf), 'Texte déjà présent');
    expect(vDrawn, 0);
  });

  test('un échec du dessin d\'un PDF scanné ne rend rien et ne plante pas', () async {
    final vStore = FileProofStore(
      vProofs,
      picker: (pSource) async => PickedProof('pdf', () async => Uint8List.fromList([1])),
      pdfReader: (pBytes) => '',
      pdfRasterizer: (pBytes, {pMaxPages = 4}) async => throw StateError('moteur'),
      recognizer: (pPath) async => 'inutile',
      vault: vVault,
    );

    expect(await vStore.readPhoto(ProofSource.pdf), isNull);
  });

  test('un scan range son PDF chiffré, garde le texte des pages et efface leurs images', () async {
    final vPages = [
      for (final vName in ['p1.jpg', 'p2.jpg']) File('${vRoot.path}/$vName')..writeAsBytesSync([1]),
    ];
    final vStore = FileProofStore(
      vProofs,
      picker: (pSource) async => PickedProof(
        'pdf',
        () async => Uint8List.fromList([37, 80, 68, 70]),
        pages: [for (final vPage in vPages) vPage.path],
      ),
      recognizer: (pPath) async => pPath.endsWith('p1.jpg') ? 'Page un' : 'Page deux',
      vault: vVault,
      clock: () => DateTime.fromMillisecondsSinceEpoch(1234),
    );

    final vName = (await vStore.add('papier', ProofSource.scan))!;

    expect(vName, 'papier-1234.pdf');
    expect(await vStore.read(vName), [37, 80, 68, 70]);
    expect(vPages.any((pPage) => pPage.existsSync()), isFalse);
    expect(await vStore.searchText(vName), 'Page un\n\nPage deux');
    final vSidecar = File('${vProofs.path}/$vName${FileProofStore.textSuffix}');
    expect(isSealedBytes(vSidecar.readAsBytesSync()), isTrue);

    await vStore.remove(vName);
    expect(vSidecar.existsSync(), isFalse);
  });

  test('un PDF importé se lit par son texte, une photo est lue une seule fois', () async {
    var vCalls = 0;
    final vStore = FileProofStore(
      vProofs,
      picker: (pSource) async =>
          pSource == ProofSource.pdf ? PickedProof('pdf', () async => vPhoto) : photo(),
      recognizer: (pPath) async {
        vCalls++;

        return 'Quittance';
      },
      vault: vVault,
      pdfReader: (pBytes) => 'Bulletin de paie',
      clock: () => DateTime.fromMillisecondsSinceEpoch(vCalls),
    );
    final vPdf = (await vStore.add('a', ProofSource.pdf))!;
    final vJpg = (await vStore.add('b', ProofSource.camera))!;

    expect(await vStore.searchText(vPdf), 'Bulletin de paie');
    expect(await vStore.searchText(vJpg), 'Quittance');
    expect(await vStore.searchText(vJpg), 'Quittance');
    expect(vCalls, 1);
    expect(await vStore.readPhoto(ProofSource.scan), isNull);
  });

  test('un PDF sans texte ou illisible ne donne rien', () async {
    final vStore = FileProofStore(
      vProofs,
      picker: (pSource) async => PickedProof('pdf', () async => vPhoto),
      vault: vVault,
      pdfReader: (pBytes) => throw const FormatException('abîmé'),
    );
    final vPdf = (await vStore.add('a', ProofSource.pdf))!;

    expect(await vStore.searchText(vPdf), isNull);
  });

  test('un PDF illisible n\'est pas gardé vide : il est relu ensuite', () async {
    var vFail = true;
    final vStore = FileProofStore(
      vProofs,
      picker: (pSource) async => PickedProof('pdf', () async => vPhoto),
      vault: vVault,
      pdfReader: (pBytes) => vFail ? throw const FormatException('abîmé') : 'Bulletin de paie',
    );
    final vPdf = (await vStore.add('a', ProofSource.pdf))!;

    expect(await vStore.searchText(vPdf), isNull);
    vFail = false;
    expect(await vStore.searchText(vPdf), 'Bulletin de paie');
  });

  test('l\'en-tête d\'un PDF se cherche dans le premier kilo-octet', () {
    expect(looksLikePdf('%PDF-1.7'.codeUnits), isTrue);
    expect(looksLikePdf([0xEF, 0xBB, 0xBF, ...'%PDF-1.4'.codeUnits]), isTrue);
    expect(looksLikePdf('GIF89a'.codeUnits), isFalse);
    expect(looksLikePdf(const []), isFalse);
  });

  test('addFileBytes range un PDF de deux papiers en deux fichiers', () async {
    final vPdf = await buildTextPdf('Test', [
      'Bulletin de paie novembre 2026',
      pdfPageBreak,
      'Facture EDF electricite kWh',
    ]);
    final vStore = build();
    var vNext = 0;

    final vKept = await vStore.addFileBytes(() => 'p${vNext++}', [vPdf]);

    expect(vKept, hasLength(2));
    expect(await vStore.read(vKept.first.$2), isNotNull);
  });
}
