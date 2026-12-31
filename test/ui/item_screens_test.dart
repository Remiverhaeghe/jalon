import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/money.dart';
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
  // Écran haut : un formulaire long est construit en entier, sans défilement
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(HomeScreen(items: vItems)));

  return (vItems, vStore);
}

/// Touche l'icône d'action dont l'infobulle est [pTip] (les actions de la fiche sont en icônes).
Future<void> tapTip(WidgetTester pTester, String pTip) async {
  await pTester.ensureVisible(find.byTooltip(pTip).first);
  await pTester.tap(find.byTooltip(pTip).first);
  await pTester.pumpAndSettle();
}

Future<void> tapText(WidgetTester pTester, String pText) async {
  // Un abonnement avec préavis occupe deux lignes : on prend la première
  await pTester.ensureVisible(find.text(pText).first);
  await pTester.tap(find.text(pText).first);
  await pTester.pumpAndSettle();
}

/// Ouvre le choix de famille avec « Ajouter » puis prend la famille donnée.
Future<void> startAdd(WidgetTester pTester, String pFamily) async {
  await tapText(pTester, 'Ajouter');
  expect(find.text('Que veux-tu suivre ?'), findsOneWidget);
  final vChoice = find.descendant(of: find.byType(BottomSheet), matching: find.text(pFamily));
  await pTester.tap(vChoice);
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('le formulaire refuse un nom vide et un montant invalide', (pTester) async {
    final (_, vStore) = await open(pTester);

    await startAdd(pTester, 'Abonnement');
    await tapText(pTester, 'Enregistrer');

    expect(find.text('Donne un nom'), findsOneWidget);
    expect(find.text('Montant invalide'), findsOneWidget);
    expect(vStore.saved, isEmpty);
  });

  testWidgets('créer un abonnement l\'enregistre et le montre sur l\'accueil', (pTester) async {
    final (_, vStore) = await open(pTester);

    await startAdd(pTester, 'Abonnement');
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

    await startAdd(pTester, 'Abonnement');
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

    await tapTip(pTester, 'Modifier');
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
    await tapTip(pTester, 'Marquer résilié');
    expect(vItems.byId('a')!.stopped, isTrue);
    expect(find.byTooltip('Reprendre'), findsOneWidget);

    await tapTip(pTester, 'Reprendre');
    expect(vItems.byId('a')!.stopped, isFalse);
  });

  testWidgets('la fiche chiffre le coût par mois, par an et sur 10 ans, puis l\'économie', (
    pTester,
  ) async {
    await open(pTester, [sampleSubscription()]);

    await tapText(pTester, 'Streaming test');
    expect(find.text('Par mois'), findsOneWidget);
    expect(find.text('Sur 10 ans'), findsOneWidget);
    expect(find.text(formatMoney(167880)), findsOneWidget);

    await tapTip(pTester, 'Marquer résilié');
    expect(find.text('Économisé par mois'), findsOneWidget);
    expect(find.text('Économisé par an'), findsOneWidget);
    expect(find.text('Économisé sur 10 ans'), findsOneWidget);
    expect(find.text(formatMoney(167880)), findsOneWidget);
    expect(find.text('Sur 10 ans'), findsNothing);
  });

  testWidgets('marquer payé ajoute un paiement à l\'historique, au montant de l\'abonnement', (
    pTester,
  ) async {
    final (vItems, _) = await open(pTester, [sampleSubscription()]);

    await tapText(pTester, 'Streaming test');
    await tapText(pTester, 'Marquer payé');

    final vHistory = vItems.byId('a')!.history;
    expect(vHistory, hasLength(1));
    expect(vHistory.single.costCents, 1399);
    expect(vHistory.single.date, DateTime(2026, 12, 6));
    expect(find.text('Historique'), findsOneWidget);
  });

  testWidgets('un nouveau prix garde l\'ancien et chiffre la hausse sur l\'année', (pTester) async {
    final (vItems, _) = await open(pTester, [sampleSubscription()]);

    await tapText(pTester, 'Streaming test');
    await tapTip(pTester, 'Le prix a changé');
    await pTester.enterText(find.byType(TextField), '15,99');
    await tapText(pTester, 'Enregistrer');

    final vItem = vItems.byId('a')!;
    expect(vItem.amountCents, 1599);
    expect(vItem.priceChanges.single.fromCents, 1399);
    expect(vItem.priceChanges.single.deltaCents, 200);
    expect(find.text('Dernier changement de prix'), findsOneWidget);
    expect(
      find.textContaining('+${formatMoney(200)} par paiement, +${formatMoney(2400)} par an'),
      findsOneWidget,
    );
  });

  testWidgets('le même prix saisi ne crée aucun changement', (pTester) async {
    final (vItems, _) = await open(pTester, [sampleSubscription()]);

    await tapText(pTester, 'Streaming test');
    await tapTip(pTester, 'Le prix a changé');
    await tapText(pTester, 'Enregistrer');

    expect(vItems.byId('a')!.priceChanges, isEmpty);
  });

  testWidgets('noter une promotion garde le prix d\'après et la date de fin', (pTester) async {
    final (vItems, _) = await open(pTester, [sampleSubscription()]);

    await tapText(pTester, 'Streaming test');
    await tapTip(pTester, 'Noter une promotion');
    await pTester.enterText(find.byKey(const Key('promo-next')), '19,99');
    await pTester.enterText(find.byKey(const Key('promo-months')), '3');
    await tapText(pTester, 'Enregistrer');

    final vItem = vItems.byId('a')!;
    expect(vItem.promoNextCents, 1999);
    expect(vItem.promoUntil, DateTime(2027, 3, 6));
    expect(find.text('Tarif promotionnel'), findsOneWidget);
    expect(find.byTooltip('Retirer la promotion'), findsOneWidget);
  });

  testWidgets('une promotion incomplète n\'est pas notée, et on peut la retirer', (pTester) async {
    final (vItems, _) = await open(pTester, [sampleSubscription()]);

    await tapText(pTester, 'Streaming test');
    await tapTip(pTester, 'Noter une promotion');
    await pTester.enterText(find.byKey(const Key('promo-next')), '19,99');
    await tapText(pTester, 'Enregistrer');
    expect(vItems.byId('a')!.promoUntil, isNull);

    await tapTip(pTester, 'Noter une promotion');
    await pTester.enterText(find.byKey(const Key('promo-next')), '19,99');
    await pTester.enterText(find.byKey(const Key('promo-months')), '3');
    await tapText(pTester, 'Enregistrer');
    await tapTip(pTester, 'Retirer la promotion');

    expect(vItems.byId('a')!.promoUntil, isNull);
    expect(vItems.byId('a')!.promoNextCents, isNull);
  });

  testWidgets('supprimer demande confirmation, et annuler garde l\'abonnement', (pTester) async {
    final (vItems, _) = await open(pTester, [sampleSubscription()]);

    await tapText(pTester, 'Streaming test');
    await tapTip(pTester, 'Supprimer');
    expect(find.text('Supprimer cet élément ?'), findsOneWidget);
    await tapText(pTester, 'Annuler');

    expect(vItems.items, hasLength(1));
  });

  testWidgets('confirmer la suppression retire l\'abonnement et revient à l\'accueil', (
    pTester,
  ) async {
    final (vItems, _) = await open(pTester, [sampleSubscription()]);

    await tapText(pTester, 'Streaming test');
    await tapTip(pTester, 'Supprimer');
    await pTester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await pTester.pumpAndSettle();

    expect(vItems.items, isEmpty);
    expect(find.text('Rien à venir'), findsOneWidget);
  });

  testWidgets('créer un entretien note le dernier passage et donne la prochaine échéance', (
    pTester,
  ) async {
    final (_, vStore) = await open(pTester);

    await startAdd(pTester, 'Entretien');
    expect(find.text('Nouvel entretien'), findsOneWidget);
    await pTester.enterText(find.byType(TextFormField).at(0), 'Vidange test');
    await pTester.enterText(find.byType(TextFormField).at(1), '12');
    await pTester.enterText(find.byType(TextFormField).at(2), '15000');
    await pTester.enterText(find.byType(TextFormField).at(3), '42000');
    await tapText(pTester, 'Enregistrer');

    final vSaved = vStore.saved.single;
    expect(vSaved.family, DueFamily.upkeep);
    expect(vSaved.everyMonths, 12);
    expect(vSaved.everyKm, 15000);
    expect(vSaved.history.single.date, DateTime(2026, 12, 6));
    expect(vSaved.history.single.km, 42000);
    expect(find.text('J-365'), findsOneWidget);
    expect(find.text('Entretien · tous les 12 mois'), findsOneWidget);
  });

  testWidgets('un entretien sans rythme est refusé', (pTester) async {
    final (_, vStore) = await open(pTester);

    await startAdd(pTester, 'Entretien');
    await pTester.enterText(find.byType(TextFormField).at(0), 'Test');
    await tapText(pTester, 'Enregistrer');

    expect(find.text('Nombre de mois invalide'), findsOneWidget);
    expect(vStore.saved, isEmpty);
  });

  testWidgets('un entretien en retard reste affiché, et le marquer fait le reporte', (
    pTester,
  ) async {
    final (vItems, _) = await open(pTester, [sampleUpkeep(pEveryKm: 15000)]);
    expect(find.text('J+5'), findsOneWidget);

    await tapText(pTester, 'Chaudière test');
    expect(find.text('Historique'), findsOneWidget);
    expect(find.text('Prochain passage'), findsOneWidget);
    await tapText(pTester, 'Marquer fait');
    await pTester.enterText(find.byType(TextField).at(0), '89,50');
    await pTester.enterText(find.byType(TextField).at(1), '55000');
    await pTester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await pTester.pumpAndSettle();

    final vItem = vItems.byId('u')!;
    expect(vItem.history, hasLength(2));
    expect(vItem.history.last.date, DateTime(2026, 12, 6));
    expect(vItem.history.last.costCents, 8950);
    expect(vItem.history.last.km, 55000);
    expect(vItem.lastKm, 55000);
    expect(find.text('Prochain à'), findsOneWidget);
  });

  testWidgets('annuler « Marquer fait » ne change rien', (pTester) async {
    final (vItems, _) = await open(pTester, [sampleUpkeep()]);

    await tapText(pTester, 'Chaudière test');
    await tapText(pTester, 'Marquer fait');
    await tapText(pTester, 'Annuler');

    expect(vItems.byId('u')!.history, hasLength(1));
  });

  testWidgets('un entretien mis de côté parle de « mis de côté » et n\'a plus de bouton fait', (
    pTester,
  ) async {
    await open(pTester, [sampleUpkeep()]);

    await tapText(pTester, 'Chaudière test');
    await tapTip(pTester, 'Mettre de côté');

    expect(find.text('Mis de côté'), findsOneWidget);
    expect(find.text('Marquer fait'), findsNothing);
    expect(find.byTooltip('Reprendre'), findsOneWidget);
  });

  testWidgets('créer une garantie calcule sa fin', (pTester) async {
    final (_, vStore) = await open(pTester);

    await startAdd(pTester, 'Garantie');
    expect(find.text('Nouvelle garantie'), findsOneWidget);
    await pTester.enterText(find.byType(TextFormField).at(0), 'Four test');
    await pTester.enterText(find.byType(TextFormField).at(1), '24');
    await tapText(pTester, 'Enregistrer');

    final vSaved = vStore.saved.single;
    expect(vSaved.family, DueFamily.warranty);
    expect(vSaved.purchased, DateTime(2026, 12, 6));
    expect(vSaved.warrantyMonths, 24);
    expect(vSaved.remindDays, JalonItem.warrantyRemindDays);
    expect(find.text('J-731'), findsOneWidget);
    expect(find.text('Garantie · fin de garantie'), findsOneWidget);
  });

  testWidgets('la fiche d\'une garantie montre l\'achat et la fin', (pTester) async {
    await open(pTester, [sampleWarranty()]);
    expect(find.text('J-14'), findsOneWidget);

    await tapText(pTester, 'Lave-linge test');

    expect(find.text('Achat'), findsOneWidget);
    expect(find.text('Fin de garantie'), findsOneWidget);
    expect(find.text('30 j, 7 j avant'), findsOneWidget);
  });

  testWidgets('les rappels se règlent à la création, avec les jours de départ proposés', (
    pTester,
  ) async {
    final (_, vStore) = await open(pTester);

    await startAdd(pTester, 'Abonnement');
    expect(find.text('14, 3'), findsOneWidget);
    await pTester.enterText(find.byType(TextFormField).at(0), 'Test');
    await pTester.enterText(find.byType(TextFormField).at(1), '5');
    await pTester.enterText(find.byType(TextFormField).at(3), '30 7 1');
    await tapText(pTester, 'Enregistrer');

    expect(vStore.saved.single.remindDays, [30, 7, 1]);
  });

  testWidgets('une liste de jours de rappel vide est refusée', (pTester) async {
    final (_, vStore) = await open(pTester);

    await startAdd(pTester, 'Abonnement');
    await pTester.enterText(find.byType(TextFormField).at(0), 'Test');
    await pTester.enterText(find.byType(TextFormField).at(1), '5');
    await pTester.enterText(find.byType(TextFormField).at(3), '');
    await tapText(pTester, 'Enregistrer');

    expect(find.text('Liste de jours invalide'), findsOneWidget);
    expect(vStore.saved, isEmpty);
  });

  testWidgets('une garantie propose 30 et 7 jours, modifiables à la fiche', (pTester) async {
    final (_, vStore) = await open(pTester, [sampleWarranty()]);

    await tapText(pTester, 'Lave-linge test');
    await tapTip(pTester, 'Modifier');
    expect(find.text('30, 7'), findsOneWidget);
    await pTester.enterText(find.byType(TextFormField).at(4), '60, 14');
    await tapText(pTester, 'Enregistrer');

    expect(vStore.saved.single.remindDays, [60, 14]);
  });

  testWidgets('reporter les rappels se voit sur la fiche et se rétablit', (pTester) async {
    final (vItems, _) = await open(pTester, [sampleSubscription()]);

    await tapText(pTester, 'Streaming test');
    await tapTip(pTester, 'Reporter les rappels');
    await tapText(pTester, '3 jours');

    expect(vItems.byId('a')!.snoozedUntil, DateTime(2026, 12, 9));
    expect(find.byKey(const Key('fact-snoozed')), findsOneWidget);

    await tapTip(pTester, 'Reporter les rappels');
    await tapText(pTester, 'Rétablir les rappels');

    expect(vItems.byId('a')!.snoozedUntil, isNull);
    expect(find.byKey(const Key('fact-snoozed')), findsNothing);
  });

  testWidgets('suspendre un abonnement décale son renouvellement, reprendre le remet', (
    pTester,
  ) async {
    final (vItems, _) = await open(pTester, [sampleSubscription()]);

    await tapText(pTester, 'Streaming test');
    await tapTip(pTester, 'Suspendre les paiements');
    await tapText(pTester, 'OK');

    expect(vItems.byId('a')!.pausedUntil, DateTime(2027, 1, 6));
    expect(find.text('Suspendu'), findsOneWidget);
    expect(vItems.events.single.date, DateTime(2027, 1, 20));
    expect(find.byTooltip('Reprendre les paiements'), findsOneWidget);

    await tapTip(pTester, 'Reprendre les paiements');

    expect(vItems.byId('a')!.pausedUntil, isNull);
    expect(vItems.events.single.date, DateTime(2026, 12, 20));
  });

  testWidgets('modifier un abonnement suspendu garde sa suspension', (pTester) async {
    final vPaused = sampleSubscription().copyWith(pausedUntil: DateTime(2027, 1, 6));
    final (_, vStore) = await open(pTester, [vPaused]);

    await tapText(pTester, 'Streaming test');
    await tapTip(pTester, 'Modifier');
    await tapText(pTester, 'Enregistrer');

    expect(vStore.saved.single.pausedUntil, DateTime(2027, 1, 6));
  });

  testWidgets('un modèle d\'abonnement remplit le nom, le rythme et le préavis', (pTester) async {
    final (_, vStore) = await open(pTester);

    await startAdd(pTester, 'Abonnement');
    await tapText(pTester, 'Assurance habitation');
    await pTester.enterText(find.byType(TextFormField).at(1), '45');
    await tapText(pTester, 'Enregistrer');

    final vSaved = vStore.saved.single;
    expect(vSaved.name, 'Assurance habitation');
    expect(vSaved.period, BillingPeriod.yearly);
    expect(vSaved.noticeDays, 60);
  });

  testWidgets('un modèle d\'entretien remplit le rythme en mois et en kilomètres', (pTester) async {
    final (_, vStore) = await open(pTester);

    await startAdd(pTester, 'Entretien');
    await tapText(pTester, 'Vidange');
    await tapText(pTester, 'Enregistrer');

    final vSaved = vStore.saved.single;
    expect(vSaved.name, 'Vidange');
    expect(vSaved.everyMonths, 12);
    expect(vSaved.everyKm, 15000);
  });

  testWidgets('un modèle de garantie remplit la durée légale de 24 mois', (pTester) async {
    final (_, vStore) = await open(pTester);

    await startAdd(pTester, 'Garantie');
    await tapText(pTester, 'Électroménager');
    await tapText(pTester, 'Enregistrer');

    expect(vStore.saved.single.warrantyMonths, 24);
  });

  testWidgets('la modification ne propose pas de modèles', (pTester) async {
    await open(pTester, [sampleUpkeep()]);

    await tapText(pTester, 'Chaudière test');
    await tapTip(pTester, 'Modifier');

    expect(find.text('Partir d\'un modèle'), findsNothing);
  });

  testWidgets('la saisie rapide remplit le nom, le montant, le rythme et le jour', (pTester) async {
    final (_, vStore) = await open(pTester);

    await startAdd(pTester, 'Abonnement');
    await pTester.enterText(find.byKey(const Key('quick-line')), 'Salle test 29,90 par mois le 20');
    await pTester.tap(find.byKey(const Key('quick-apply')));
    await pTester.pumpAndSettle();
    await tapText(pTester, 'Enregistrer');

    final vSaved = vStore.saved.single;
    expect(vSaved.name, 'Salle test');
    expect(vSaved.amountCents, 2990);
    expect(vSaved.period, BillingPeriod.monthly);
    expect(vSaved.renewal, DateTime(2026, 12, 20));
  });

  testWidgets('le numéro de contrat et l\'interlocuteur sont rangés et montrés sur la fiche', (
    pTester,
  ) async {
    final (_, vStore) = await open(pTester);

    await startAdd(pTester, 'Abonnement');
    await pTester.enterText(find.byType(TextFormField).at(0), 'Contrat test');
    await pTester.enterText(find.byType(TextFormField).at(1), '10');
    await pTester.enterText(find.byKey(const Key('field-reference')), 'REF-42');
    await pTester.enterText(find.byKey(const Key('field-contact')), 'Service test');
    await tapText(pTester, 'Enregistrer');

    expect(vStore.saved.single.reference, 'REF-42');
    expect(vStore.saved.single.contact, 'Service test');
  });

  testWidgets('le prix d\'achat d\'une garantie est rangé', (pTester) async {
    final (_, vStore) = await open(pTester);

    await startAdd(pTester, 'Garantie');
    await pTester.enterText(find.byType(TextFormField).at(0), 'Lave-linge test');
    await pTester.enterText(find.byType(TextFormField).at(1), '24');
    await pTester.enterText(find.byKey(const Key('field-price')), '450');
    await tapText(pTester, 'Enregistrer');

    expect(vStore.saved.single.amountCents, 45000);
  });

  testWidgets('la fiche d\'un abonnement a un en-tête et une rangée d\'icônes', (pTester) async {
    await open(pTester, [sampleSubscription(pNoticeDays: 10)]);

    await tapText(pTester, 'Streaming test');

    expect(find.byKey(const Key('item-header')), findsOneWidget);
    expect(find.byKey(const Key('item-header-days')), findsOneWidget);
    expect(find.textContaining('Résilier avant le'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Le prix a changé'), findsNothing);
    for (final vTip in ['Le prix a changé', 'Noter une promotion', 'Modifier', 'Supprimer']) {
      expect(find.byTooltip(vTip), findsOneWidget);
    }
  });
}
