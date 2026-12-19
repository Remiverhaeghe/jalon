import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/claims_screen.dart';

import '../support/localized.dart';

void main() {
  Future<SettingsController> open(WidgetTester pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(
      localized(ClaimsScreen(settings: vSettings, clock: () => DateTime(2026, 12, 19, 10))),
    );
    await pTester.pumpAndSettle();

    return vSettings;
  }

  Future<void> addClaim(WidgetTester pTester, String pLabel, String pPaid) async {
    await pTester.tap(find.byKey(const Key('claim-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('claim-label')), pLabel);
    await pTester.enterText(find.byKey(const Key('claim-paid')), pPaid);
    await pTester.tap(find.byKey(const Key('claim-save')));
    await pTester.pumpAndSettle();
  }

  testWidgets('noter un soin, puis son remboursement : le reste à charge ressort', (pTester) async {
    final vSettings = await open(pTester);
    expect(find.textContaining('Note un soin payé'), findsOneWidget);

    await addClaim(pTester, 'Dentiste', '50');
    final vId = vSettings.claims.single.id;
    expect(vSettings.claims.single.paidCents, 5000);
    expect(find.textContaining('en attente'), findsWidgets);

    await pTester.tap(find.byKey(Key('claim-refund-$vId')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('claim-refunded')), '35');
    await pTester.tap(find.byKey(const Key('claim-refund-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.claims.single.refundedCents, 3500);
    expect(vSettings.claims.single.outOfPocketCents, 1500);
    expect(find.byKey(Key('claim-refund-$vId')), findsNothing);
  });

  testWidgets('un soin sans libellé ou sans montant n\'est pas noté ; on peut le retirer', (
    pTester,
  ) async {
    final vSettings = await open(pTester);

    await addClaim(pTester, '', '50');
    await addClaim(pTester, 'Lunettes', '');
    expect(vSettings.claims, isEmpty);

    await addClaim(pTester, 'Lunettes', '120');
    await pTester.tap(find.byKey(Key('claim-remove-${vSettings.claims.single.id}')));
    await pTester.pumpAndSettle();

    expect(vSettings.claims, isEmpty);
  });

  testWidgets('les soins suivent le profil montré, et un soin neuf va à ce profil', (
    pTester,
  ) async {
    final vSettings = await open(pTester);
    await vSettings.setProfile(const Profile(id: 'frere', name: 'Frère'));
    await addClaim(pTester, 'Dentiste', '50');
    await vSettings.setProfileView(const ProfileView.only('frere'));
    await pTester.pumpAndSettle();
    expect(find.text('Dentiste'), findsNothing);

    await addClaim(pTester, 'Lunettes', '120');

    expect(find.text('Lunettes'), findsOneWidget);
    expect(vSettings.claims.firstWhere((pClaim) => pClaim.label == 'Lunettes').ownerId, 'frere');
    expect(vSettings.claims.firstWhere((pClaim) => pClaim.label == 'Dentiste').ownerId, '');
    await vSettings.setProfileView(const ProfileView.all());
    await pTester.pumpAndSettle();
    expect(find.text('Dentiste'), findsOneWidget);
    expect(find.text('Lunettes'), findsOneWidget);
  });
}
