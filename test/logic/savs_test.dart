import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/people.dart';
import 'package:jalon/logic/savs_form.dart';
import 'package:jalon/logic/savs_pdf.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

void main() {
  test('les identifiants de champs sont uniques', () {
    final vIds = [
      for (final vSection in savsSections)
        for (final vField in vSection.fields) vField.id,
    ];

    expect(vIds.toSet().length, vIds.length);
  });

  test('une fiche remplit les champs que la rubrique possède, pas les choix', () {
    final vSection = savsSections.firstWhere((pSection) => pSection.id == 'person');
    final vFilled = fillFromPerson(
      vSection,
      Person(
        id: 'a',
        role: PersonRole.concerned,
        lastName: 'Exemple',
        firstName: 'Camille',
        birthDate: DateTime(1990, 3, 4),
        mobile: '06 00 00 00 00',
      ),
    );

    expect(vFilled['person.last'], 'EXEMPLE');
    expect(vFilled['person.first'], 'Camille');
    expect(vFilled['person.birth'], '04/03/1990');
    expect(vFilled['person.mobile'], '06 00 00 00 00');
    expect(vFilled.containsKey('person.civility'), isFalse);
    expect(vFilled.containsKey('person.address'), isFalse);
  });

  test('une rubrique à nom unique reçoit « NOM Prénom »', () {
    final vSection = savsSections.firstWhere((pSection) => pSection.id == 'father');
    final vFilled = fillFromPerson(
      vSection,
      const Person(id: 'p', role: PersonRole.parent, lastName: 'Exemple', firstName: 'Alex'),
    );

    expect(vFilled['father.name'], 'EXEMPLE Alex');
  });

  test('l\'avancement compte les champs répondus', () {
    final vEmpty = savsProgress({});

    expect(vEmpty.done, 0);
    expect(savsProgress({'person.last': 'X', 'person.first': '  '}).done, 1);
    expect(selectedOptions('Salaire|PCH'), {'Salaire', 'PCH'});
    expect(selectedOptions(null), isEmpty);
  });

  test('le PDF contient des champs remplissables et les réponses données', () async {
    final vBytes = await buildSavsPdf({
      'person.last': 'EXEMPLE',
      'income.sources': 'Salaire|PCH',
      'family.status': 'Célibataire',
    });
    final vDocument = PdfDocument(inputBytes: vBytes);
    final vNames = <String>[];
    String? vLast;
    for (var vIndex = 0; vIndex < vDocument.form.fields.count; vIndex++) {
      final vField = vDocument.form.fields[vIndex];
      vNames.add(vField.name ?? '');
      if (vField.name == 'person.last') {
        vLast = (vField as PdfTextBoxField).text;
      }
    }
    vDocument.dispose();

    expect(vBytes.take(4), [0x25, 0x50, 0x44, 0x46]);
    expect(vNames, contains('person.last'));
    expect(vNames, contains('income.sources.0'));
    expect(vLast, 'EXEMPLE');
  });

  test('un caractère hors latin de base ne casse pas le PDF', () async {
    expect(pdfSafe('œuvre €'), '?uvre ?');
    final vBytes = await buildSavsPdf({'wishes.person': 'Rendez-vous à 9 h — œil'});

    expect(vBytes, isNotEmpty);
  });

  test('le formulaire MDPH a des champs uniques et un PDF aux champs remplis', () async {
    final vIds = [
      for (final vSection in mdphSections)
        for (final vField in vSection.fields) vField.id,
    ];
    expect(vIds.toSet().length, vIds.length);

    final vBytes = await buildSavsPdf({'applicant.last': 'EXEMPLE'}, pSpec: mdphSpec);
    final vDocument = PdfDocument(inputBytes: vBytes);
    final vNames = <String>[];
    for (var vIndex = 0; vIndex < vDocument.form.fields.count; vIndex++) {
      vNames.add(vDocument.form.fields[vIndex].name ?? '');
    }
    vDocument.dispose();

    expect(vNames, contains('applicant.last'));
    expect(vNames, contains('request.kind.0'));
    expect(savsProgress({'applicant.last': 'X'}, pSections: mdphSections).done, 1);
  });
}
