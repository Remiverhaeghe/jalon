import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/declaration_checklist.dart';

void main() {
  test('cocher puis décocher une étape garde les années séparées', () {
    var vJson = withStep(null, 2026, DeclarationStep.receipts, pChecked: true);
    vJson = withStep(vJson, 2026, DeclarationStep.rents, pChecked: true);
    vJson = withStep(vJson, 2025, DeclarationStep.notice, pChecked: true);

    expect(checkedSteps(vJson, 2026), {DeclarationStep.rents, DeclarationStep.receipts});
    expect(vJson['2026'], ['rents', 'receipts']);
    expect(checkedSteps(vJson, 2025), {DeclarationStep.notice});

    vJson = withStep(vJson, 2025, DeclarationStep.notice, pChecked: false);

    expect(vJson.containsKey('2025'), isFalse);
    expect(checkedSteps(vJson, 2027), isEmpty);
  });

  test('un contenu illisible ou inconnu est ignoré', () {
    expect(checkedSteps('x', 2026), isEmpty);
    expect(checkedSteps({'2026': 'rents'}, 2026), isEmpty);
    expect(
      checkedSteps({
        '2026': ['rents', 'zzz', 3],
      }, 2026),
      {DeclarationStep.rents},
    );
  });
}
