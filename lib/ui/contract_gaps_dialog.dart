import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/contract_check.dart';

/// Les écarts relevés entre le contrat, les bulletins et la grille de la convention, un par ligne.
Future<void> showContractGaps(BuildContext pContext, List<ContractGap> pGaps) {
  final vTexts = AppLocalizations.of(pContext);
  String label(ContractGap pGap) => switch (pGap) {
    ContractGap.salaryBelow => vTexts.jobGapSalaryBelow,
    ContractGap.salaryAbove => vTexts.jobGapSalaryAbove,
    ContractGap.belowMinimum => vTexts.jobGapBelowMinimum,
    ContractGap.hoursDiffer => vTexts.jobGapHours,
  };
  IconData icon(ContractGap pGap) => switch (pGap) {
    ContractGap.salaryBelow => Icons.south_east,
    ContractGap.salaryAbove => Icons.north_east,
    ContractGap.belowMinimum => Icons.vertical_align_bottom,
    ContractGap.hoursDiffer => Icons.schedule,
  };

  return showDialog<void>(
    context: pContext,
    builder: (pBuilt) => AlertDialog(
      key: const Key('contract-gaps'),
      title: Text(vTexts.jobCapCheck),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final vGap in pGaps)
            ListTile(
              key: Key('contract-gap-${vGap.name}'),
              leading: Icon(icon(vGap), color: Colors.orange),
              title: Text(label(vGap)),
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pBuilt).pop(), child: Text(vTexts.papersClose)),
      ],
    ),
  );
}
