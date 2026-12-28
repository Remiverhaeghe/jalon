import '../logic/pension_reader.dart';
import 'settings_controller.dart';

/// Les départs de la dernière estimation retraite lue, sous la clé `retirementScenarios`.
extension PensionSettings on SettingsController {
  List<PensionScenario> get pensionScenarios {
    final vRaw = rawSetting('retirementScenarios');
    if (vRaw is! List) {
      return const [];
    }

    return [
      for (final vOne in vRaw)
        if (vOne is Map && vOne['age'] is int && vOne['gross'] is int)
          (
            age: vOne['age']! as int,
            quarters: vOne['quarters'] is int ? vOne['quarters']! as int : null,
            grossCents: vOne['gross']! as int,
            yearsLeft: vOne['years'] is int ? vOne['years']! as int : null,
          ),
    ];
  }

  Future<void> setPensionScenarios(List<PensionScenario> pScenarios) => setRawSetting(
    'retirementScenarios',
    pScenarios.isEmpty
        ? null
        : [
            for (final vOne in pScenarios)
              {
                'age': vOne.age,
                if (vOne.quarters != null) 'quarters': vOne.quarters,
                'gross': vOne.grossCents,
                if (vOne.yearsLeft != null) 'years': vOne.yearsLeft,
              },
          ],
  );
}
