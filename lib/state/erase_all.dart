import '../storage/paper_store.dart';
import '../storage/proof_store.dart';
import 'items_controller.dart';
import 'papers_controller.dart';
import 'settings_controller.dart';

/// Réglages gardés par « Tout effacer » : l'affichage, la langue, le verrou et les préférences de
/// rappel. Tout le reste est une saisie et part.
const settingsKeptOnErase = {
  'theme',
  'language',
  'textScale',
  'hideAmounts',
  'detailedLog',
  'helpSeen',
  'reminderHour',
  'followUpDays',
  'followUpNotify',
  'pin',
  'pinFails',
  'fingerprint',
  'lockMinutes',
};

/// Efface les éléments, les papiers, leurs pièces jointes et les réglages saisis de ce téléphone.
/// Les rappels programmés tombent avec les éléments. Ne touche ni au verrou, ni à l'affichage, ni
/// au réglage du pont PC. Rien ne part vers l'extérieur.
Future<void> eraseAllData({
  required ItemsController items,
  required SettingsController settings,
  PapersController? papers,
}) async {
  final vNames = <String>{
    for (final vItem in items.allItems)
      if (vItem.proof case final String vProof) vProof,
    if (papers != null)
      for (final vPaper in papers.data.papers)
        if (vPaper.proof case final String vProof) vProof,
  };
  await items.replaceAll(const []);
  await papers?.replaceAll(const PaperData());
  await settings.eraseData();
  for (final vStore in [items.proofs, papers?.proofs]) {
    if (vStore == null) {
      continue;
    }
    for (final vName in vNames) {
      await vStore.remove(vName);
    }
    if (vStore is FileProofStore) {
      await vStore.removeAll();
    }
  }
}
