import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/storage/proof_store.dart';

void main() {
  late Directory vRoot;
  late Directory vProofs;
  late File vSource;

  setUp(() async {
    vRoot = await Directory.systemTemp.createTemp('jalon_proofs');
    vProofs = Directory('${vRoot.path}/proofs');
    vSource = File('${vRoot.path}/camera.jpg')..writeAsBytesSync([1, 2, 3]);
  });

  tearDown(() => vRoot.delete(recursive: true));

  FileProofStore build({String? pPicked}) => FileProofStore(
    vProofs,
    picker: (pSource) async => pPicked,
    clock: () => DateTime.fromMillisecondsSinceEpoch(1234),
  );

  test('add copie la photo choisie chez l\'appli sous le nom de l\'élément', () async {
    final vStore = build(pPicked: vSource.path);

    final vName = await vStore.add('abo', ProofSource.camera);

    expect(vName, 'abo-1234.jpg');
    expect(File('${vProofs.path}/abo-1234.jpg').readAsBytesSync(), [1, 2, 3]);
    expect(vStore.image(vName!), isA<FileImage>());
  });

  test('renoncer à la photo ne crée rien', () async {
    final vStore = build();

    expect(await vStore.add('abo', ProofSource.gallery), isNull);
    expect(vProofs.existsSync(), isFalse);
  });

  test('remove efface le fichier, et un fichier absent ne fait pas d\'erreur', () async {
    final vStore = build(pPicked: vSource.path);
    final vName = (await vStore.add('abo', ProofSource.camera))!;

    await vStore.remove(vName);
    await vStore.remove(vName);

    expect(File('${vProofs.path}/$vName').existsSync(), isFalse);
    expect(vStore.image(vName), isNull);
  });

  test('un nom qui sort du dossier est refusé, sans toucher aux autres fichiers', () async {
    final vStore = build();

    expect(vStore.image('../camera.jpg'), isNull);
    expect(vStore.image(r'..\camera.jpg'), isNull);
    expect(vStore.image(''), isNull);
    await vStore.remove('../camera.jpg');
    expect(vSource.existsSync(), isTrue);
  });
}
