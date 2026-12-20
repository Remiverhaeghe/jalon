import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/identity_documents.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/profile_sheet.dart';

import '../support/fakes.dart';

void main() {
  test('échéances à venir limitées, contrats avec référence ou contact classés par nom', () {
    JalonItem item(
      String pId,
      String pName, {
      String ref = '',
      String contact = '',
      bool stop = false,
    }) => JalonItem(
      id: pId,
      family: DueFamily.subscription,
      name: pName,
      reference: ref,
      contact: contact,
      stopped: stop,
      amountCents: 1000,
      period: BillingPeriod.monthly,
      renewal: DateTime(2026, 12, 20),
    );
    final vSheet = buildProfileSheet([
      item('a', 'Zeta Test', ref: 'REF-1'),
      item('b', 'alpha Test', contact: '0100000000'),
      item('c', 'Sans repère Test'),
      item('d', 'Arrêté Test', ref: 'X', stop: true),
    ], fixedNow);

    expect(vSheet.contracts.map((pItem) => pItem.name), ['alpha Test', 'Zeta Test']);
    expect(vSheet.events, isNotEmpty);
    expect(vSheet.isEmpty, isFalse);
    expect(buildProfileSheet(const [], fixedNow).isEmpty, isTrue);
    expect(buildProfileSheet([sampleSubscription()], fixedNow, pLimit: 0).events, isEmpty);
  });

  test('les pièces d\'identité datées entrent dans la fiche, la plus proche d\'abord', () {
    SheetIdentity id(String pId, DateTime? pExpires) => SheetIdentity(
      folder: 'Dossier Test',
      document: IdentityDocument(
        id: pId,
        folderId: 'f',
        kind: IdentityKind.passport,
        expires: pExpires,
      ),
    );
    final vSheet = buildProfileSheet(
      const [],
      fixedNow,
      pIdentities: [id('b', DateTime(2030, 1, 1)), id('a', DateTime(2027, 5, 1)), id('c', null)],
    );

    expect(vSheet.identities.map((pItem) => pItem.document.id), ['a', 'b']);
    expect(vSheet.isEmpty, isFalse);
  });
}
