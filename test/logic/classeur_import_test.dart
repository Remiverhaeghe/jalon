import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/classeur_import.dart';
import 'package:jalon/logic/papers.dart';

String exchange({
  Object format = classeurFormat,
  Object version = classeurVersion,
  List<Object?> documents = const [],
  List<Object?> missing = const [],
}) => jsonEncode({
  'format': format,
  'version': version,
  'genere': '2026-12-16T08:00:00',
  'documents': documents,
  'manquants': missing,
});

Map<String, Object?> document(String pPerson, String pKind, String pPeriod) => {
  'chemin': 'papiers/$pPerson/x.pdf',
  'personne': pPerson,
  'type': pKind,
  'periode': pPeriod,
  'emetteur': 'Employeur fictif',
  'montant': 182050,
  'range': '2026-12-16',
};

void main() {
  test('un point du Classeur se relit, période mensuelle ou annuelle', () {
    final vExchange = ClasseurExchange.parse(
      exchange(
        documents: [document('remi', 'payslip', '2026-03'), document('remi', 'taxNotice', '2025')],
        missing: [
          {'personne': 'remi', 'type': 'payslip', 'periode': '2026-04'},
        ],
      ),
    )!;

    expect(vExchange.generated, DateTime(2026, 12, 16, 8));
    expect(vExchange.documents.first.period, DateTime(2026, 3));
    expect(vExchange.documents.first.issuer, 'Employeur fictif');
    expect(vExchange.documents.first.amountCents, 182050);
    expect(vExchange.documents.last.period, DateTime(2025));
    expect(vExchange.missing.single.period, DateTime(2026, 4));
  });

  test('un autre fichier, une autre version ou un texte abîmé ne sont pas lus', () {
    expect(ClasseurExchange.parse('pas du json'), isNull);
    expect(ClasseurExchange.parse('[]'), isNull);
    expect(ClasseurExchange.parse(exchange(format: 'autre')), isNull);
    expect(ClasseurExchange.parse(exchange(version: 2)), isNull);
  });

  test('un document sans type connu, sans personne ou sans période est laissé de côté', () {
    final vExchange = ClasseurExchange.parse(
      exchange(
        documents: [
          document('remi', 'inconnu', '2026-03'),
          document('remi', 'payslip', '2026-13'),
          document('remi', 'payslip', 'mars'),
          {'type': 'payslip', 'periode': '2026-03'},
          'pas un document',
          document('remi', 'payslip', '2026-02'),
        ],
        missing: [
          {'personne': 'remi', 'type': 'payslip'},
        ],
      ),
    )!;

    expect(vExchange.documents.length, 1);
    expect(vExchange.missing, isEmpty);
  });

  test('les noms se retrouvent sans accent ni majuscule', () {
    expect(simpleName('Rémi Dupont-Œuvre'), 'remidupontoeuvre');
    expect(simpleName('remi'), simpleName('Rémi'));
  });

  test('le rapprochement ajoute les nouveaux papiers, compte les doublons et les inconnus', () {
    final vExchange = ClasseurExchange.parse(
      exchange(
        documents: [
          document('remi', 'payslip', '2026-03'),
          document('remi', 'payslip', '2026-02'),
          document('remi', 'payslip', '2026-02'),
          document('lea', 'energyBill', '2026-01'),
        ],
        missing: [
          {'personne': 'remi', 'type': 'payslip', 'periode': '2026-04'},
          {'personne': 'lea', 'type': 'payslip', 'periode': '2026-04'},
        ],
      ),
    )!;
    var vNext = 0;

    final vPlan = planClasseurImport(
      vExchange,
      const [PaperFolder(id: 'f', name: 'Rémi')],
      [Paper(id: 'p', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2026, 3))],
      () => 'n${vNext++}',
    );

    expect(vPlan.added.map((pPaper) => pPaper.id), ['n0']);
    expect(vPlan.added.single.period, DateTime(2026, 2));
    expect(vPlan.added.single.folderId, 'f');
    expect(vPlan.alreadyHeld, 2);
    expect(vPlan.unknownPeople, ['lea']);
    expect(vPlan.missing.single.person, 'remi');
    expect(vPlan.isEmpty, isFalse);
    expect(const ClasseurImport().isEmpty, isTrue);
  });
}
