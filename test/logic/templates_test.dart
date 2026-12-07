import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/templates.dart';

void main() {
  test('chaque modèle existe une fois et porte les valeurs de sa famille', () {
    expect(
      itemTemplates.map((pTemplate) => pTemplate.id).toSet(),
      hasLength(TemplateId.values.length),
    );
    for (final vTemplate in itemTemplates) {
      switch (vTemplate.family) {
        case DueFamily.subscription:
          expect(vTemplate.period, isNotNull, reason: '${vTemplate.id}');
        case DueFamily.upkeep:
          expect(vTemplate.everyMonths, isNotNull, reason: '${vTemplate.id}');
        case DueFamily.warranty:
          expect(vTemplate.warrantyMonths, isNotNull, reason: '${vTemplate.id}');
      }
    }
  });

  test('templatesFor ne rend que les modèles de la famille, et chaque famille en a', () {
    for (final vFamily in DueFamily.values) {
      final vList = templatesFor(vFamily);

      expect(vList, isNotEmpty);
      expect(vList.every((pTemplate) => pTemplate.family == vFamily), isTrue);
    }
  });
}
