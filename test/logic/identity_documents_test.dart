import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/identity_documents.dart';
import 'package:jalon/logic/paper_reminders.dart';
import 'package:jalon/logic/papers.dart';

void main() {
  final vNow = DateTime(2026, 12, 18, 10);
  IdentityDocument card(DateTime? pExpires) =>
      IdentityDocument(id: 'c', folderId: 'f', kind: IdentityKind.idCard, expires: pExpires);

  test('l\'état d\'une pièce suit sa fin de validité, à renouveler trois mois avant', () {
    expect(identityState(card(DateTime(2028, 1, 1)), vNow), IdentityState.valid);
    expect(identityState(card(DateTime(2027, 3, 18)), vNow), IdentityState.renewSoon);
    expect(identityState(card(DateTime(2026, 12, 18)), vNow), IdentityState.renewSoon);
    expect(identityState(card(DateTime(2026, 12, 17)), vNow), IdentityState.expired);
    expect(identityState(card(null), vNow), IdentityState.noEnd);
  });

  test('une pièce s\'écrit et se relit ; une ligne abîmée est écartée', () {
    final vDocument = IdentityDocument(
      id: 'p',
      folderId: 'f',
      kind: IdentityKind.passport,
      expires: DateTime(2030, 5, 2),
      label: 'secours',
    );
    final vBack = IdentityDocument.fromJson(vDocument.toJson())!;
    expect(vBack.kind, IdentityKind.passport);
    expect(vBack.expires, DateTime(2030, 5, 2));
    expect(vBack.label, 'secours');
    expect(IdentityDocument.fromJson(card(null).toJson())!.expires, isNull);
    expect(IdentityDocument.fromJson({'id': 'x', 'folder': 'f', 'kind': 'inconnu'}), isNull);
    expect(IdentityDocument.fromJson('texte'), isNull);
  });

  test('chaque pièce a sa liste à réunir, rien pour une autre pièce', () {
    expect(renewalPieces(IdentityKind.passport), contains(RenewalPiece.stampPassport));
    expect(renewalPieces(IdentityKind.idCard), contains(RenewalPiece.stampLostCard));
    expect(renewalPieces(IdentityKind.drivingLicence).first, RenewalPiece.onlineAnts);
    expect(renewalPieces(IdentityKind.other), isEmpty);
  });

  test('les rappels portent le nom de la personne, trois mois puis un mois avant', () {
    final vReminders = paperReminders(
      pFolders: const [PaperFolder(id: 'f', name: 'Marie')],
      pIdentities: [
        card(DateTime(2027, 6, 1)),
        card(null),
        IdentityDocument(
          id: 'o',
          folderId: 'inconnu',
          kind: IdentityKind.idCard,
          expires: DateTime(2027),
        ),
      ],
      pTodos: [
        PaperTodo(
          id: 't',
          folderId: 'f',
          kind: TodoKind.ask,
          title: 'Mutuelle',
          due: DateTime(2027, 1, 10),
        ),
        PaperTodo(
          id: 'd',
          folderId: 'f',
          kind: TodoKind.ask,
          title: 'Fait',
          due: DateTime(2027, 1, 10),
          done: true,
        ),
        const PaperTodo(id: 's', folderId: 'f', kind: TodoKind.ask, title: 'Sans date'),
      ],
      pNow: vNow,
    );

    expect(vReminders.map((pItem) => pItem.at), [
      DateTime(2027, 1, 7, 9),
      DateTime(2027, 1, 10, 9),
      DateTime(2027, 3, 3, 9),
      DateTime(2027, 5, 2, 9),
    ]);
    expect(vReminders.every((pItem) => pItem.person == 'Marie'), isTrue);
    expect(vReminders.first.kind, PaperReminderKind.todoDue);
    expect(vReminders.first.title, 'Mutuelle');
    expect(vReminders[2].identity, IdentityKind.idCard);
    expect(vReminders[2].days, 90);
    expect(vReminders[2], vReminders[2]);
    expect(vReminders[2].hashCode, vReminders[2].hashCode);
  });

  test('les rappels passés sont écartés et la liste est bornée', () {
    final vReminders = paperReminders(
      pFolders: const [PaperFolder(id: 'f', name: 'Marie')],
      pIdentities: [
        for (var vIndex = 0; vIndex < 5; vIndex++)
          IdentityDocument(
            id: '$vIndex',
            folderId: 'f',
            kind: IdentityKind.passport,
            expires: DateTime(2027, 6 + vIndex),
          ),
        card(DateTime(2027, 1, 1)),
      ],
      pTodos: const [],
      pNow: vNow,
      pMax: 4,
    );

    expect(vReminders, hasLength(4));
    // Les rappels de la carte qui expire le 1er janvier 2027 (3 octobre, 2 décembre) sont passés
    expect(vReminders.every((pItem) => pItem.at.isAfter(vNow)), isTrue);
    expect(vReminders.first.at, DateTime(2027, 3, 3, 9));
    expect(vReminders.first.days, 90);
  });
}
