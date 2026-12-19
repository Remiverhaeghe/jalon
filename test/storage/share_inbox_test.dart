import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/shared_payload.dart';
import 'package:jalon/storage/share_inbox.dart';

void main() {
  late Directory vFolder;

  setUp(() => vFolder = Directory.systemTemp.createTempSync('jalon-partage'));
  tearDown(() => vFolder.deleteSync(recursive: true));

  test('la boîte rend le partage en attente puis se vide', () async {
    File('${vFolder.path}/en-attente.json').writeAsStringSync('{"kind":"text","text":"Bonjour"}');
    final vInbox = FileShareInbox(vFolder);

    expect((await vInbox.take())?.text, 'Bonjour');
    expect(await vInbox.take(), isNull);
  });

  test('une boîte vide ou une note illisible ne rend rien', () async {
    final vInbox = FileShareInbox(vFolder);
    expect(await vInbox.take(), isNull);

    File('${vFolder.path}/en-attente.json').writeAsStringSync('???');
    expect(await vInbox.take(), isNull);
    expect(File('${vFolder.path}/en-attente.json').existsSync(), isFalse);
  });

  test('le texte partagé se lit tel quel', () async {
    final vText = await readSharedText(const SharedPayload(kind: SharedKind.text, text: 'abc'));

    expect(vText, 'abc');
  });

  test('un PDF avec texte est lu sans reconnaissance, puis effacé', () async {
    final vFile = File('${vFolder.path}/fichier.pdf')..writeAsBytesSync([1, 2, 3]);

    final vText = await readSharedText(
      SharedPayload(kind: SharedKind.pdf, path: vFile.path),
      pPdfReader: (_) => 'Résiliation avec préavis de 1 mois',
      pOcr: (_) async => throw StateError('pas de scan'),
    );

    expect(vText, 'Résiliation avec préavis de 1 mois');
    expect(vFile.existsSync(), isFalse);
  });

  test('un PDF scanné passe par la reconnaissance de texte', () async {
    final vFile = File('${vFolder.path}/fichier.pdf')..writeAsBytesSync([1]);
    Uint8List? vSeen;

    final vText = await readSharedText(
      SharedPayload(kind: SharedKind.pdf, path: vFile.path),
      pPdfReader: (_) => '  ',
      pOcr: (pBytes) async {
        vSeen = pBytes;

        return 'texte du scan';
      },
    );

    expect(vText, 'texte du scan');
    expect(vSeen, isNotNull);
  });

  test('une image est lue par la reconnaissance de texte', () async {
    final vFile = File('${vFolder.path}/fichier.jpg')..writeAsBytesSync([1]);

    final vText = await readSharedText(
      SharedPayload(kind: SharedKind.image, path: vFile.path),
      pRecognizer: (pPath) async => pPath == vFile.path ? 'courrier' : null,
    );

    expect(vText, 'courrier');
    expect(vFile.existsSync(), isFalse);
  });

  test('un fichier absent ou une lecture qui échoue ne donnent rien', () async {
    expect(
      await readSharedText(const SharedPayload(kind: SharedKind.pdf, path: '/nulle/part.pdf')),
      isNull,
    );
    final vFile = File('${vFolder.path}/fichier.pdf')..writeAsBytesSync([1]);
    expect(
      await readSharedText(
        SharedPayload(kind: SharedKind.pdf, path: vFile.path),
        pPdfReader: (_) => throw StateError('cassé'),
      ),
      isNull,
    );
  });
}
