import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/disk_space.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/money.dart';
import 'package:jalon/logic/wheel.dart';
import 'package:jalon/state/consultation_mode.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/state/tax_notice_settings.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/home_cards.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/ui/home_screen.dart';
import 'package:jalon/ui/theme.dart';
import 'package:jalon/ui/wheel_painter.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<ItemsController> open(WidgetTester pTester, MemoryItemStore pStore) async {
  final vItems = ItemsController(pStore, clock: () => fixedNow);
  await vItems.load();
  // Écran haut : toutes les lignes sont construites, sans défilement
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(HomeScreen(items: vItems)));

  return vItems;
}

void main() {
  testWidgets('sans échéance, le cadran vide et le message d\'accueil s\'affichent', (
    pTester,
  ) async {
    await open(pTester, MemoryItemStore());

    expect(find.text('Jalon'), findsOneWidget);
    expect(find.text('Rien à venir'), findsOneWidget);
    expect(find.text('aucune échéance'), findsOneWidget);
    const vLabel = 'Cadran des 60 prochains jours';
    expect(
      find.byWidgetPredicate((pItem) => pItem is Semantics && pItem.properties.label == vLabel),
      findsOneWidget,
    );
  });

  testWidgets('un abonnement apparaît avec son écart en jours, et les totaux se calculent', (
    pTester,
  ) async {
    await open(pTester, MemoryItemStore([sampleSubscription()]));

    expect(find.text('Streaming test'), findsOneWidget);
    expect(find.text('J-14'), findsOneWidget);
    expect(find.text('1 échéance'), findsOneWidget);
    expect(find.text('Abonnement · ${formatMoney(1399)}'), findsOneWidget);
    expect(find.text('${formatMoney(1399)} par mois'), findsOneWidget);
    expect(find.text('${formatMoney(16788)} par an'), findsOneWidget);
    expect(find.text('Rien à venir'), findsNothing);
  });

  testWidgets('la fin du préavis s\'affiche comme une échéance à part', (pTester) async {
    await open(pTester, MemoryItemStore([sampleSubscription(pNoticeDays: 10)]));

    expect(find.text('J-14'), findsOneWidget);
    expect(find.text('J-4'), findsOneWidget);
    expect(find.text('Abonnement · fin du préavis'), findsOneWidget);
  });

  testWidgets('un abonnement résilié est rangé sous « Résiliés » et sort des totaux', (
    pTester,
  ) async {
    await open(pTester, MemoryItemStore([sampleSubscription(pStopped: true)]));

    expect(find.text('Arrêtés'), findsOneWidget);
    expect(find.text('Résilié'), findsOneWidget);
    expect(find.textContaining('par mois'), findsNothing);
    expect(find.text('J-14'), findsNothing);
  });

  testWidgets('la légende nomme les trois familles', (pTester) async {
    await open(pTester, MemoryItemStore());

    expect(find.text('Abonnement'), findsOneWidget);
    expect(find.text('Entretien'), findsOneWidget);
    expect(find.text('Garantie'), findsOneWidget);
  });

  test(
    'le cadran se redessine seulement quand ses couleurs, ses points ou son épaisseur changent',
    () {
      const vColors = JalonColors.night;
      const vDot = WheelDot(family: DueFamily.upkeep, fraction: 0.25, layer: 0);
      const vBase = WheelPainter(colors: vColors, dots: [vDot]);

      expect(vBase.shouldRepaint(const WheelPainter(colors: vColors, dots: [vDot])), isFalse);
      expect(
        vBase.shouldRepaint(
          WheelPainter(
            colors: vColors.copyWith(track: const Color(0xFF000000)),
            dots: const [vDot],
          ),
        ),
        isTrue,
      );
      expect(vBase.shouldRepaint(const WheelPainter(colors: vColors)), isTrue);
      expect(
        vBase.shouldRepaint(const WheelPainter(colors: vColors, dots: [vDot], strokeWidth: 20)),
        isTrue,
      );
    },
  );

  test('le thème porte la palette de Jalon et sait la mélanger', () {
    final vTheme = buildTheme();
    final vColors = vTheme.extension<JalonColors>()!;
    final vHalf = JalonColors.night.lerp(
      JalonColors.night.copyWith(ground: const Color(0xFF000000)),
      0.5,
    );

    expect(vColors.subscription, const Color(0xFFE0B24A));
    expect(vHalf.ground, isNot(JalonColors.night.ground));
    expect(JalonColors.night.lerp(null, 0.5), JalonColors.night);
  });

  testWidgets('le coût moyen annuel des entretiens s\'affiche quand des coûts sont notés', (
    pTester,
  ) async {
    final vUpkeep = sampleUpkeep().copyWith(
      history: [DoneEntry(date: DateTime(2025, 12, 1), costCents: 9000)],
    );
    await open(pTester, MemoryItemStore([vUpkeep]));

    expect(find.text('${formatMoney(9000)} d\'entretien par an, en moyenne'), findsOneWidget);
  });

  testWidgets('un abonnement suspendu sort des totaux', (pTester) async {
    final vPaused = sampleSubscription().copyWith(pausedUntil: DateTime(2027, 1, 6));
    await open(pTester, MemoryItemStore([vPaused]));

    expect(find.textContaining('par mois'), findsNothing);
  });

  test('le thème clair a ses propres couleurs et un fond clair', () {
    final vLight = buildTheme(pBrightness: Brightness.light);
    final vColors = vLight.extension<JalonColors>()!;

    expect(vLight.brightness, Brightness.light);
    expect(vColors.ground, JalonColors.day.ground);
    expect(vColors.text, isNot(JalonColors.night.text));
    expect(buildTheme().brightness, Brightness.dark);
  });

  testWidgets('la recherche et les filtres n\'apparaissent qu\'à partir de trois éléments', (
    pTester,
  ) async {
    await open(pTester, MemoryItemStore([sampleSubscription()]));
    expect(find.byType(ChoiceChip), findsNothing);

    await open(pTester, MemoryItemStore([sampleSubscription(), sampleUpkeep(), sampleWarranty()]));
    expect(find.byType(ChoiceChip), findsNWidgets(4));
  });

  testWidgets('choisir une famille ne garde que ses échéances', (pTester) async {
    await open(pTester, MemoryItemStore([sampleSubscription(), sampleUpkeep(), sampleWarranty()]));

    await pTester.tap(find.widgetWithText(ChoiceChip, 'Entretiens'));
    await pTester.pumpAndSettle();

    expect(find.text('Chaudière test'), findsOneWidget);
    expect(find.text('Streaming test'), findsNothing);
    expect(find.text('Lave-linge test'), findsNothing);

    await pTester.tap(find.widgetWithText(ChoiceChip, 'Tout'));
    await pTester.pumpAndSettle();
    expect(find.text('Streaming test'), findsOneWidget);
  });

  testWidgets('la recherche filtre par nom, et dit quand rien ne correspond', (pTester) async {
    await open(pTester, MemoryItemStore([sampleSubscription(), sampleUpkeep(), sampleWarranty()]));

    await pTester.enterText(find.byType(TextField), 'lave');
    await pTester.pumpAndSettle();
    expect(find.text('Lave-linge test'), findsOneWidget);
    expect(find.text('Streaming test'), findsNothing);

    await pTester.enterText(find.byType(TextField), 'zzz');
    await pTester.pumpAndSettle();
    expect(find.text('Aucun résultat'), findsOneWidget);
  });

  testWidgets('un élément arrêté suit aussi le filtre', (pTester) async {
    await open(
      pTester,
      MemoryItemStore([sampleSubscription(pStopped: true), sampleUpkeep(), sampleWarranty()]),
    );
    expect(find.text('Streaming test'), findsOneWidget);

    await pTester.tap(find.widgetWithText(ChoiceChip, 'Garanties'));
    await pTester.pumpAndSettle();

    expect(find.text('Streaming test'), findsNothing);
    expect(find.text('Arrêtés'), findsNothing);
  });

  testWidgets('le coût sur 10 ans s\'affiche, et les résiliations montrent l\'économie', (
    pTester,
  ) async {
    await open(
      pTester,
      MemoryItemStore([
        sampleSubscription(),
        sampleSubscription(pId: 'b', pName: 'Ancien', pStopped: true),
      ]),
    );

    expect(find.text('${formatMoney(167880)} sur 10 ans'), findsOneWidget);
    expect(
      find.text(
        'Résiliations : ${formatMoney(16788)} économisés par an, ${formatMoney(167880)} sur 10 ans',
      ),
      findsOneWidget,
    );
  });

  testWidgets('sans résiliation, aucune ligne d\'économie', (pTester) async {
    await open(pTester, MemoryItemStore([sampleSubscription()]));

    expect(find.textContaining('Résiliations'), findsNothing);
  });

  testWidgets('le bouton des papiers n\'apparaît qu\'avec des dossiers de papiers', (
    pTester,
  ) async {
    await open(pTester, MemoryItemStore());
    expect(find.byKey(const Key('open-papers')), findsNothing);

    final vPapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    await pTester.pumpWidget(localized(HomeScreen(items: vItems, papers: vPapers)));

    await pTester.tap(find.byKey(const Key('open-papers')));
    await pTester.pumpAndSettle();

    expect(find.text('Papiers'), findsWidgets);
    expect(find.textContaining('Aucun dossier'), findsOneWidget);
  });

  testWidgets('l\'accueil range les échéances en niveaux', (pTester) async {
    await open(pTester, MemoryItemStore([sampleSubscription(), sampleWarranty(), sampleUpkeep()]));

    expect(find.byKey(const Key('home-next')), findsOneWidget);
    expect(find.text('À faire maintenant'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (pItem) =>
            pItem.key is ValueKey<String> &&
            (pItem.key! as ValueKey<String>).value.startsWith('level-'),
      ),
      findsWidgets,
    );
  });

  testWidgets('le mot de bienvenue se ferme et ne revient pas', (pTester) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    final vSettings = SettingsController(MemorySettingsStore());
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(HomeScreen(items: vItems, settings: vSettings)));

    expect(find.byKey(const Key('help-card')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('help-dismiss')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('help-card')), findsNothing);
    expect(vSettings.helpSeen, isTrue);
  });

  testWidgets('un bailleur voit les étapes restantes avant de déclarer', (pTester) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(HomeScreen(items: vItems, settings: vSettings)));

    expect(find.byKey(const Key('home-tax-card')), findsNothing);

    await vSettings.setRental(
      const RentalData(
        units: [RentalUnit(id: 'v', name: 'Studio fictif')],
      ),
    );
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('home-tax-card')), findsOneWidget);
    expect(find.textContaining('5 étapes avant de déclarer'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('home-tax-card')));
    await pTester.pumpAndSettle();

    expect(find.text('Avant de déclarer ${fixedNow.year}'), findsOneWidget);
  });

  testWidgets('un acompte trop bas par rapport à l\'estimation est signalé', (pTester) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRental(
      const RentalData(
        units: [RentalUnit(id: 'v', name: 'Studio fictif')],
      ).withRent('v', 2025, 1200000),
    );
    await vSettings.setTaxRatePercent(10);
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(HomeScreen(items: vItems, settings: vSettings)));

    expect(find.textContaining('Vérifiez-le sur impots.gouv.fr'), findsOneWidget);

    await vSettings.setTaxInstallmentCents(7000);
    await pTester.pumpAndSettle();

    expect(find.textContaining('impots.gouv.fr'), findsNothing);
  });

  testWidgets('une grosse dépense à venir donne la mise de côté du mois', (pTester) async {
    await open(pTester, MemoryItemStore([sampleSubscription()]));

    expect(find.byKey(const Key('home-budget-card')), findsNothing);

    final vInsurance = JalonItem(
      id: 'ins',
      family: DueFamily.subscription,
      name: 'Assurance habitation',
      amountCents: 60000,
      period: BillingPeriod.yearly,
      renewal: DateTime(2026, 12, 20),
    );
    await open(pTester, MemoryItemStore([vInsurance]));

    expect(find.byKey(const Key('home-budget-card')), findsOneWidget);
    expect(find.textContaining('600,00'), findsWidgets);

    await pTester.tap(find.byKey(const Key('home-budget-card')));
    await pTester.pumpAndSettle();

    expect(find.text('Année 2026'), findsOneWidget);
  });

  testWidgets('le mot de bienvenue ouvre la visite guidée', (pTester) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    final vSettings = SettingsController(MemorySettingsStore());
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(HomeScreen(items: vItems, settings: vSettings)));

    await pTester.tap(find.byKey(const Key('help-tour')));
    await pTester.pumpAndSettle();

    expect(find.text('Ajouter un élément'), findsOneWidget);
  });

  testWidgets('les papiers attendus depuis longtemps sont signalés sur l\'accueil', (
    pTester,
  ) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
          rules: [
            PaperRule(id: 'r', folderId: 'f', kind: PaperKind.payslip, from: DateTime(2026, 9)),
          ],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(HomeScreen(items: vItems, papers: vPapers)));

    expect(find.byKey(const Key('late-papers')), findsOneWidget);
    expect(find.textContaining('attendu depuis 3 mois'), findsOneWidget);
  });

  testWidgets('la semaine à venir résume les échéances et les paiements', (pTester) async {
    final vSoon = JalonItem(
      id: 'soon',
      family: DueFamily.subscription,
      name: 'Forfait fictif',
      amountCents: 2500,
      period: BillingPeriod.monthly,
      renewal: DateTime(2026, 12, 8),
    );
    await open(pTester, MemoryItemStore([sampleSubscription()]));

    expect(find.byKey(const Key('home-week-card')), findsNothing);

    await open(pTester, MemoryItemStore([vSoon]));

    expect(find.byKey(const Key('home-week-card')), findsOneWidget);
    expect(find.textContaining('1 échéance cette semaine'), findsOneWidget);
    expect(find.textContaining('d\'abord Forfait fictif'), findsOneWidget);
    expect(find.textContaining('à payer'), findsOneWidget);
  });

  testWidgets('un bailleur voit les loyers de l\'année et le rendement net', (pTester) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(HomeScreen(items: vItems, settings: vSettings)));

    expect(find.byKey(const Key('home-rental-card')), findsNothing);

    await vSettings.setRental(
      const RentalData(
        units: [RentalUnit(id: 'v', name: 'Studio fictif', priceCents: 12000000)],
      ).withRent('v', 2026, 720000),
    );
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('home-rental-card')), findsOneWidget);
    expect(find.textContaining('de loyers en 2026'), findsOneWidget);
    expect(find.textContaining('rendement net 6,0 %'), findsOneWidget);
  });

  testWidgets('les papiers dont le délai est passé se retirent depuis l\'accueil', (pTester) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
          papers: [
            Paper(id: 'old', folderId: 'f', kind: PaperKind.phoneBill, period: DateTime(2020, 3)),
            Paper(id: 'new', folderId: 'f', kind: PaperKind.phoneBill, period: DateTime(2026, 11)),
          ],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(HomeScreen(items: vItems, papers: vPapers)));

    expect(find.byKey(const Key('retention-open')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('retention-open')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('retention-remove')));
    await pTester.pumpAndSettle();

    expect(vPapers.data.papers.map((pPaper) => pPaper.id), ['new']);
    expect(find.byKey(const Key('retention-open')), findsNothing);
  });

  testWidgets('les cartes de l\'accueil se masquent et se rangent depuis la feuille', (
    pTester,
  ) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRental(
      const RentalData(
        units: [RentalUnit(id: 'v', name: 'Studio fictif')],
      ),
    );
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(HomeScreen(items: vItems, settings: vSettings)));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('home-rental-card')), findsOneWidget);

    await pTester.ensureVisible(find.byKey(const Key('home-cards-edit')));
    await pTester.tap(find.byKey(const Key('home-cards-edit')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('home-card-rental')));
    await pTester.pumpAndSettle();

    expect(vSettings.hiddenHomeCards, {HomeCard.rental});
    expect(vSettings.homeCards, HomeCard.values);
    expect(SettingsController.backupKeys, containsAll(['homeCards', 'homeHidden']));

    await vSettings.setHomeCards([
      HomeCard.budget,
      ...HomeCard.values.where((pOne) => pOne != HomeCard.budget),
    ], {});

    expect(vSettings.homeCards.first, HomeCard.budget);
  });

  testWidgets('le bouton de l\'accueil bascule le mode consultation', (pTester) async {
    addTearDown(() => ConsultationMode.active = false);
    await open(pTester, MemoryItemStore());

    expect(ConsultationMode.active, isFalse);

    await pTester.tap(find.byKey(const Key('home-consultation')));
    await pTester.pump();

    expect(ConsultationMode.active, isTrue);

    await pTester.tap(find.byKey(const Key('home-consultation')));
    await pTester.pump();

    expect(ConsultationMode.active, isFalse);
  });

  testWidgets('le bandeau d\'état de l\'accueil donne un feu et quatre repères chiffrés', (
    pTester,
  ) async {
    await open(pTester, MemoryItemStore());

    expect(find.byKey(const Key('home-status')), findsOneWidget);
    expect(find.byKey(const Key('status-word')), findsOneWidget);
    expect(find.byKey(const Key('status-urgent')), findsOneWidget);
    expect(find.byKey(const Key('status-budget')), findsOneWidget);
    expect(find.byKey(const Key('status-warranties')), findsOneWidget);
  });

  testWidgets('l\'accueil montre l\'espace utilisé quand une mesure existe', (pTester) async {
    DiskProbe.current = const _HomeProbe();
    addTearDown(() => DiskProbe.current = null);
    await open(pTester, MemoryItemStore());
    await pTester.pump();

    expect(find.byKey(const Key('storage-indicator')), findsOneWidget);
    expect(find.text('2,0 Mo utilisés · 8,0 Go libres'), findsOneWidget);
  });

  testWidgets('sans mesure, l\'accueil n\'a pas l\'indicateur', (pTester) async {
    await open(pTester, MemoryItemStore());

    expect(find.byKey(const Key('storage-indicator')), findsNothing);
  });
}

class _HomeProbe implements DiskProbe {
  const _HomeProbe();

  @override
  Future<DiskSpace> read() async =>
      const DiskSpace(usedBytes: 2 * 1024 * 1024, freeBytes: 8 * 1024 * 1024 * 1024);
}
