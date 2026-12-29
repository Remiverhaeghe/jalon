import '../logic/setup_guide.dart';
import 'holdings_store.dart';
import 'loans_store.dart';
import 'papers_controller.dart';
import 'settings_controller.dart';

/// Les étapes du guide de démarrage laissées de côté, par personne, sous la clé `guideSkipped`.
extension SetupGuideSettings on SettingsController {
  /// Les étapes « pas concernées » de la personne du dossier [pFolderId].
  Set<GuideStep> guideSkipped(String pFolderId) {
    final vRaw = rawSetting('guideSkipped');
    final vList = vRaw is List<Object?> ? vRaw : const <Object?>[];

    return {
      for (final vOne in vList)
        if (vOne is String && vOne.startsWith('$pFolderId:'))
          ...GuideStep.values.where((pStep) => pStep.name == vOne.substring(pFolderId.length + 1)),
    };
  }

  Future<void> setGuideSkipped(String pFolderId, GuideStep pStep, {required bool pSkipped}) {
    final vRaw = rawSetting('guideSkipped');
    final vKey = '$pFolderId:${pStep.name}';
    final vList = <String>{
      if (vRaw is List<Object?>)
        for (final vOne in vRaw)
          if (vOne is String) vOne,
    };
    if (pSkipped) {
      vList.add(vKey);
    } else {
      vList.remove(vKey);
    }

    return setRawSetting('guideSkipped', vList.toList()..sort());
  }
}

/// Ce que le guide sait de la personne du dossier [pFolderId] (le premier dossier à défaut) au jour
/// [pNow] : son dossier, ses faits et les étapes laissées de côté.
({String folderId, String name, GuideFacts facts, Set<GuideStep> skipped}) guideSnapshot(
  SettingsController pSettings,
  PapersController pPapers,
  DateTime pNow,
  String? pFolderId,
) {
  final vFolders = pPapers.folders;
  final vFolder =
      vFolders.where((pOne) => pOne.id == pFolderId).firstOrNull ?? vFolders.firstOrNull;
  final vId = vFolder?.id ?? '';
  final vOwner = vFolder?.ownerId ?? '';
  final vPaper = guidePaperFacts(pPapers.data.papers, vId, pNow);

  return (
    folderId: vId,
    name: vFolder?.name ?? '',
    facts: GuideFacts(
      paperKinds: vPaper.kinds,
      statementMonths: vPaper.statementMonths,
      loans: pSettings.loans.where((pOne) => pOne.ownerId == vOwner).length,
      holdings: pSettings.holdings.where((pOne) => pOne.ownerId == vOwner).length,
      rentalUnits: pSettings.rental.units.length,
      cars: pSettings.cars.length,
    ),
    skipped: pSettings.guideSkipped(vId),
  );
}
