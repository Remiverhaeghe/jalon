import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/l10n/gen/app_localizations.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/emergency_sheet.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/people.dart';
import 'package:jalon/ui/emergency_sheet_share.dart';

import '../support/localized.dart';

void main() {
  testWidgets('les lignes de la fiche listent proches puis contrats', (pTester) async {
    late List<String> vLines;
    await pTester.pumpWidget(
      localized(
        Builder(
          builder: (pContext) {
            vLines = emergencySheetLines(
              AppLocalizations.of(pContext),
              buildEmergencySheet(
                const [
                  JalonItem(
                    id: '1',
                    family: DueFamily.subscription,
                    name: 'Assurance',
                    reference: 'N-42',
                    contact: '0100000000',
                  ),
                ],
                const [
                  Person(id: 'a', role: PersonRole.spouse, firstName: 'Alex', mobile: '0600000000'),
                ],
              ),
              '18/12/2026',
            );

            return const SizedBox();
          },
        ),
      ),
    );

    expect(vLines.first, 'Établie le 18/12/2026');
    expect(vLines, contains('# Personnes à joindre'));
    expect(vLines, contains('  0600000000'));
    expect(vLines, contains('# Contrats et abonnements'));
    expect(vLines, contains('  Référence : N-42'));
    expect(vLines, contains('  Contact : 0100000000'));
  });
}
