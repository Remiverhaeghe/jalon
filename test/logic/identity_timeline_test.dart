import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/identity_documents.dart';
import 'package:jalon/logic/identity_timeline.dart';
import 'package:jalon/logic/papers.dart';

void main() {
  final vNow = DateTime(2027, 1, 2);
  const vFolders = [PaperFolder(id: 'a', name: 'Marc Fictif'), PaperFolder(id: 'b', name: 'Léa')];
  IdentityDocument doc(String pId, String pFolder, DateTime? pExpires) =>
      IdentityDocument(id: pId, folderId: pFolder, kind: IdentityKind.idCard, expires: pExpires);

  test('la frise garde ce qui est expiré ou expire dans l\'année, du plus pressé au moins', () {
    final vEntries = identityTimeline(
      [
        doc('late', 'a', DateTime(2026, 12, 20)),
        doc('soon', 'b', DateTime(2027, 2, 1)),
        doc('far', 'a', DateTime(2027, 12, 1)),
        doc('beyond', 'a', DateTime(2029, 1, 1)),
        doc('noend', 'a', null),
        doc('orphan', 'zz', DateTime(2027, 1, 5)),
      ],
      vFolders,
      vNow,
    );

    expect([for (final vE in vEntries) vE.document.id], ['late', 'soon', 'far']);
    expect(vEntries.first.days, -13);
    expect(vEntries.first.state, IdentityState.expired);
    expect(vEntries[1].state, IdentityState.renewSoon);
    expect(vEntries.last.state, IdentityState.valid);
  });

  test('la frise peut se limiter à certains dossiers et à un autre horizon', () {
    final vDocs = [doc('x', 'a', DateTime(2027, 6, 1)), doc('y', 'b', DateTime(2027, 6, 1))];

    expect(identityTimeline(vDocs, vFolders, vNow, pFolderIds: {'b'}).single.document.id, 'y');
    expect(identityTimeline(vDocs, vFolders, vNow, pHorizonDays: 30), isEmpty);
  });
}
