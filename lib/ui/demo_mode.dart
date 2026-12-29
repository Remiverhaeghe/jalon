import 'package:flutter/material.dart';

import '../app.dart';
import '../l10n/gen/app_localizations.dart';
import '../logic/demo_household.dart';
import '../state/items_controller.dart';
import '../state/loans_store.dart';
import '../state/job_store.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/item_store.dart';
import '../storage/paper_store.dart';
import '../storage/settings_store.dart';

/// Ouvre la démonstration : le foyer fictif, dans une appli à part qui vit en mémoire. Elle ne lit
/// ni n'écrit aucune vraie donnée, n'envoie rien, ne programme aucun rappel et disparaît à la
/// fermeture.
Future<void> openDemo(BuildContext pContext, {DateTime Function()? clock}) async {
  final vNavigator = Navigator.of(pContext);
  final vNow = (clock ?? DateTime.now)();
  final vHome = demoHousehold(vNow);
  final vItems = ItemsController(MemoryItemStore(vHome.items), clock: clock);
  await vItems.load();
  final vSettings = SettingsController(MemorySettingsStore(), clock: clock);
  await vSettings.load();
  for (final vSlip in vHome.payslips) {
    await vSettings.setPayslip(vSlip);
  }
  await vSettings.setJob('', vHome.job);
  await vSettings.setLoan(vHome.loan);
  final vPapers = PapersController(
    MemoryPaperStore(PaperData(folders: vHome.folders, papers: vHome.papers)),
    clock: clock,
  );
  await vPapers.load();

  await vNavigator.push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => DemoFrame(
        onClose: () => vNavigator.pop(),
        child: JalonApp(items: vItems, settings: vSettings, papers: vPapers),
      ),
    ),
  );
}

/// L'appli de démonstration, surmontée d'un bandeau qui dit qu'elle est fictive, et d'un bouton
/// pour la fermer.
class DemoFrame extends StatelessWidget {
  const DemoFrame({super.key, required this.child, required this.onClose});

  final Widget child;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Directionality(
      textDirection: Directionality.of(pContext),
      child: Column(
        children: [
          Material(
            key: const Key('demo-banner'),
            color: Theme.of(pContext).colorScheme.tertiaryContainer,
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: 36,
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('demo-close'),
                      iconSize: 18,
                      tooltip: vTexts.demoClose,
                      icon: const Icon(Icons.close),
                      onPressed: onClose,
                    ),
                    Expanded(
                      child: Text(
                        vTexts.demoBanner,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(pContext).textTheme.labelLarge,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Le bandeau porte déjà la zone de la barre d'état : l'appli en dessous n'en remet pas
          Expanded(
            child: MediaQuery.removePadding(context: pContext, removeTop: true, child: child),
          ),
        ],
      ),
    );
  }
}
