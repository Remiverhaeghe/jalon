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

  test(
    'les modèles de santé et d\'animaux reviennent à leur rythme, rappels plus tôt si besoin',
    () {
      ItemTemplate of(TemplateId pId) =>
          itemTemplates.singleWhere((pTemplate) => pTemplate.id == pId);

      expect(of(TemplateId.dentist).everyMonths, 12);
      expect(of(TemplateId.eyeExam).everyMonths, 24);
      expect(of(TemplateId.healthCheckup).everyMonths, 12);
      expect(of(TemplateId.prescriptionRenewal).everyMonths, 3);
      expect(of(TemplateId.prescriptionRenewal).remindDays, [14, 7, 3]);
      expect(of(TemplateId.petVaccine).everyMonths, 12);
      expect(of(TemplateId.petVaccine).remindDays, [30, 7]);
      expect(of(TemplateId.petDewormer).everyMonths, 3);
      expect(of(TemplateId.petFleaTick).everyMonths, 1);
      expect(of(TemplateId.vetCheckup).everyMonths, 12);
      for (final vId in [
        TemplateId.dentist,
        TemplateId.eyeExam,
        TemplateId.healthCheckup,
        TemplateId.prescriptionRenewal,
        TemplateId.petVaccine,
        TemplateId.petDewormer,
        TemplateId.petFleaTick,
        TemplateId.vetCheckup,
      ]) {
        expect(of(vId).family, DueFamily.upkeep, reason: '$vId');
      }
    },
  );
}
