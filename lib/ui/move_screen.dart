import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/move_checklist.dart';
import '../state/move_store.dart';
import '../state/settings_controller.dart';

/// Déménagement : les démarches à faire, cochées au fur et à mesure, avec le compte en haut.
class MoveScreen extends StatelessWidget {
  const MoveScreen({super.key, required this.settings});

  final SettingsController settings;

  String _label(AppLocalizations pTexts, MoveStep pStep) => switch (pStep) {
    MoveStep.mailForward => pTexts.moveMailForward,
    MoveStep.bank => pTexts.moveBank,
    MoveStep.homeInsurance => pTexts.moveHomeInsurance,
    MoveStep.energy => pTexts.moveEnergy,
    MoveStep.internet => pTexts.moveInternet,
    MoveStep.tax => pTexts.moveTax,
    MoveStep.employer => pTexts.moveEmployer,
    MoveStep.family => pTexts.moveFamily,
    MoveStep.healthInsurance => pTexts.moveHealthInsurance,
    MoveStep.carRegistration => pTexts.moveCarRegistration,
    MoveStep.school => pTexts.moveSchool,
    MoveStep.subscriptions => pTexts.moveSubscriptions,
  };

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.moveTitle)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pBuilder, _) {
          final vDone = settings.movesDone;

          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              ListTile(
                key: const Key('move-count'),
                leading: Icon(
                  vDone.length == MoveStep.values.length
                      ? Icons.check_circle
                      : Icons.local_shipping_outlined,
                ),
                title: Text(vTexts.moveCount(vDone.length, MoveStep.values.length)),
              ),
              for (final vStep in MoveStep.values)
                CheckboxListTile(
                  key: Key('move-${vStep.name}'),
                  value: vDone.contains(vStep),
                  title: Text(_label(vTexts, vStep)),
                  onChanged: (_) => settings.toggleMoveStep(vStep),
                ),
            ],
          );
        },
      ),
    );
  }
}
