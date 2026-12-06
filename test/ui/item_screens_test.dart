import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/home_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<(ItemsController, MemoryItemStore)> open(
  WidgetTester pTester, [
  List<JalonItem> pSeed = const [],
]) async {
  final vStore = MemoryItemStore(pSeed);
  final vItems = ItemsController(vStore, clock: () => fixedNow);
  await vItems.load();
  await pTester.pumpWidget(localized(HomeScreen(items: vItems)));

  return (vItems, vStore);
}

Future<void> tapText(WidgetTester pTester, String pText) async {
  // Un abonnement avec préavis occupe deux lignes : on prend la première
  await pTester.ensureVisible(find.text(pText).first);
  await pTester.tap(find.text(pText).first);
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('le formulaire refuse un nom vide et un montant invalide', (pTester) async {
    final (_, vStore) = await open(pTester);

    await tapText(pTester, 'Ajouter');
    await tapText(pTester, 'Enregistrer');

    expect(find.text('Donne un nom'), findsOneWidget);
    expect(find.text('Montant invalide'), findsOneWidget);
    expect(vStore.saved, isEmpty);
  });

  testWidgets('créer un abonnement l\'enregistre et le montre sur l\'accueil', (pTester) async {
    final (_, vStore) = await open(pTester);

    await tapText(pTester, 'Ajouter');
    expect(find.text('Nouvel abonnement'), findsOneWidget);
    await pTester.enterText(find.byType(TextFormField).at(0), 'Salle de sport test');
    await pTester.enterText(find.byType(TextFormField).at(1), '29,90');
    await pTester.enterText(find.byType(TextFormField).at(2), '30');
    await tapText(pTester, 'Enregistrer');

    expect(vStore.saved, hasLength(1));
    final vSaved = vStore.saved.single;
    expect(vSaved.name, 'Salle de sport test');
    expect(vSaved.amountCents, 2990);
    expect(vSaved.noticeDays, 30);
    expect(vSaved.renewal, DateTime(2027, 1, 5));
    // Une ligne pour le renouvellement, une pour la fin du préavis
    expect(find.text('Salle de sport test'), findsNWidgets(2));
    expect(find.text('Nouvel abonnement'), findsNothing);
  });

  testWidgets('un nombre de jours de préavis absurde est refusé', (pTester) async {
    final (_, vStore) = await open(pTester);

    await tapText(pTester, 'Ajouter');
    await pTester.enterText(find.byType(TextFormField).at(0), 'Test');
    await pTester.enterText(find.byType(TextFormField).at(1), '5');
    await pTester.enterText(find.byType(TextFormField).at(2), '999');
    await tapText(pTester, 'Enregistrer');

    expect(find.text('Nombre de jours invalide'), findsOneWidget);
    expect(vStore.saved, isEmpty);
  });

  testWidgets('la fiche montre les données, et la modification les reprend', (pTester) async {
    final (_, vStore) = await open(pTester, [sampleSubscription(pNoticeDays: 10)]);

    await tapText(pTester, 'Streaming test');
    expect(find.text('Prochain renouvellement'), findsOneWidget);
    expect(find.text('Fin du préavis'), findsOneWidget);
    expect(find.text('14 j, 3 j avant'), findsOneWidget);

    await tapText(pTester, 'Modifier');
    expect(find.text('Modifier l\'abonnement'), findsOneWidget);
    expect(find.text('13,99'), findsOneWidget);
    await pTester.enterText(find.byType(TextFormField).at(0), 'Renommé');
    await tapText(pTester, 'Enregistrer');

    expect(vStore.saved.single.name, 'Renommé');
    expect(vStore.saved.single.id, 'a');
    expect(find.text('Renommé'), findsWidgets);
  });

  testWidgets('résilier range l\'abonnement dans « Résiliés », reprendre le remet', (
    pTester,
  ) async {
    final (vItems, _) = await open(pTester, [sampleSubscription()]);

    await tapText(pTester, 'Streaming test');
    await tapText(pTester, 'Marquer résilié');
    expect(vItems.byId('a')!.stopped, isTrue);
    expect(find.text('Reprendre'), findsOneWidget);

    await tapText(pTester, 'Reprendre');
    expect(vItems.byId('a')!.stopped, isFalse);
  });

  testWidgets('supprimer demande confirmation, et annuler garde l\'abonnement', (pTester) async {
    final (vItems, _) = await open(pTester, [sampleSubscription()]);

    await tapText(pTester, 'Streaming test');
    await tapText(pTester, 'Supprimer');
    expect(find.text('Supprimer cet élément ?'), findsOneWidget);
    await tapText(pTester, 'Annuler');

    expect(vItems.items, hasLength(1));
  });

  testWidgets('confirmer la suppression retire l\'abonnement et revient à l\'accueil', (
    pTester,
  ) async {
    final (vItems, _) = await open(pTester, [sampleSubscription()]);

    await tapText(pTester, 'Streaming test');
    await tapText(pTester, 'Supprimer');
    await pTester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await pTester.pumpAndSettle();

    expect(vItems.items, isEmpty);
    expect(find.text('Rien à venir'), findsOneWidget);
  });
}
