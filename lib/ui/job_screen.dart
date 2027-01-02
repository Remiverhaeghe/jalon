import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers.dart';
import '../logic/profiles.dart';
import '../state/job_store.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/pc_bridge_store.dart';
import 'job_overview_card.dart';
import 'paper_shelf.dart';

/// « Mon emploi » : la carte du poste et des bulletins, à un appui depuis l'onglet Argent. Elle se
/// remet à jour dès qu'un bulletin est importé.
class JobScreen extends StatelessWidget {
  const JobScreen({
    super.key,
    required this.settings,
    required this.now,
    this.papers,
    this.pcBridge,
  });

  final SettingsController settings;
  final DateTime now;
  final PapersController? papers;
  final PcBridgeStore? pcBridge;

  @override
  Widget build(BuildContext pContext) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(pContext).jobOverviewTitle)),
    body: ListenableBuilder(
      listenable: settings,
      builder: (pContext, _) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (papers != null) ...[
            PaperShelf(
              papers: papers!,
              view: settings.profileView,
              kinds: const {PaperKind.payslip, PaperKind.employmentContract},
            ),
            const SizedBox(height: 12),
          ],
          JobOverviewCard(
            settings: settings,
            ownerId: ownerForNew(settings.profileView),
            slips: inView(settings.payslips, settings.profileView, (pSlip) => pSlip.ownerId),
            now: now,
            job: settings.jobOf(ownerForNew(settings.profileView)),
            papers: papers,
            pcBridge: pcBridge,
          ),
        ],
      ),
    ),
  );
}
