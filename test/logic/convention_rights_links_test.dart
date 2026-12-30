import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/convention_rights.dart';
import 'package:jalon/logic/convention_rights_job.dart';
import 'package:jalon/logic/convention_rights_links.dart';
import 'package:jalon/logic/payslip_job.dart';

String? _page(String? pConvention, {String? pStatus}) =>
    linkedConventionPage(pConvention, pStatus: pStatus)?.pathSegments.last;

void main() {
  test('les cinq conventions se reconnaissent à leur nom ou à leur numéro', () {
    expect(_page('Branche ferroviaire'), '3217-branche-ferroviaire');
    expect(_page('IDCC 3217'), '3217-branche-ferroviaire');
    expect(_page('Industries chimiques et connexes'), '44-industries-chimiques-et-connexes');
    expect(_page('Convention IDCC 44'), '44-industries-chimiques-et-connexes');
    expect(_page('Plasturgie'), '292-plasturgie');
    expect(_page('IDCC 292'), '292-plasturgie');
    expect(_page('Industrie pharmaceutique'), '176-industrie-pharmaceutique');
    expect(_page('IDCC 176'), '176-industrie-pharmaceutique');
  });

  test('le Bâtiment se distingue par son numéro ou par le statut et la taille', () {
    expect(_page('IDCC 2609'), '2609-batiment-etam');
    expect(_page('IDCC 2420'), '2420-batiment-cadres');
    expect(_page('IDCC 1596'), startsWith('1596-batiment-ouvriers'));
    expect(_page('IDCC 1597'), startsWith('1597-batiment-ouvriers'));
    expect(_page('Bâtiment', pStatus: 'ETAM'), '2609-batiment-etam');
    expect(_page('Bâtiment', pStatus: 'Cadre'), '2420-batiment-cadres');
    expect(
      _page('Bâtiment ouvriers jusqu\'à 10 salariés', pStatus: 'Ouvrier'),
      startsWith('1596-batiment-ouvriers'),
    );
    expect(
      _page('Bâtiment ouvriers plus de 10 salariés'),
      startsWith('1597-batiment-ouvriers'),
    );
  });

  test('une convention inconnue, vide, ou un Bâtiment sans précision ne donne rien', () {
    expect(_page(null), isNull);
    expect(_page('  '), isNull);
    expect(_page('Bureaux d\'études fictifs'), isNull);
    expect(_page('Bâtiment'), isNull);
    expect(_page('Bâtiment ouvriers', pStatus: 'Ouvrier'), isNull);
  });

  test('les droits donnent la loi en lien et la convention sur sa page', () {
    final vPage = linkedConventionPage('Plasturgie')!;
    final vRights = linkedConventionRights(vPage);

    expect(vRights.map((pRight) => pRight.key), containsAll([RightKey.notice, RightKey.sickPay]));
    expect(vRights.every((pRight) => pRight.conventionUrl == vPage), isTrue);
    expect(vRights.every((pRight) => pRight.convention == null), isTrue);
    expect(vRights.every((pRight) => pRight.verdict == RightVerdict.lawLink), isTrue);
  });

  test('rightsForJob rend ces droits pour une convention reconnue', () {
    final vJob = JobFacts(asOf: DateTime(2026, 11), convention: 'Branche ferroviaire');

    expect(rightsForJob(vJob, DateTime(2026, 12)), isNotEmpty);
    expect(rightsForJob(JobFacts(asOf: DateTime(2026, 11)), DateTime(2026, 12)), isNull);
  });
}
