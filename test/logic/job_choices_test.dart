import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/job_choices.dart';

void main() {
  test('la famille se lit sur le nom ou le numéro', () {
    expect(conventionFamily('Syntec (1486)'), ConventionFamily.syntec);
    expect(conventionFamily('Convention de la métallurgie'), ConventionFamily.metallurgy);
    expect(conventionFamily('Métallurgie (3248)'), ConventionFamily.metallurgy);
    expect(conventionFamily('Commerce de gros (573)'), ConventionFamily.other);
    expect(conventionFamily(null), ConventionFamily.other);
  });

  test('les conventions proposées se reconnaissent elles-mêmes', () {
    expect(conventionFamily(knownConventions.first), ConventionFamily.syntec);
    expect(conventionFamily(knownConventions[1]), ConventionFamily.metallurgy);
    expect(knownConventions.toSet().length, knownConventions.length);
  });

  test('Syntec : niveaux de la grille, ETAM puis cadres', () {
    final vLevels = levelChoices('Syntec');
    expect(vLevels.first.kind, LevelKind.etam);
    expect(vLevels.any((pOne) => pOne.value == '170' || pOne.value == '130'), isTrue);
    final vManager = vLevels.firstWhere((pOne) => pOne.kind == LevelKind.manager);
    expect(vManager.position, isNotNull);
    expect(vLevels.map((pOne) => pOne.value).toSet().length, vLevels.length);
  });

  test('Métallurgie : groupes A à I, cadres à partir de F', () {
    final vLevels = levelChoices('Métallurgie');
    expect(vLevels.map((pOne) => pOne.value).toList(), [
      'Groupe A',
      'Groupe B',
      'Groupe C',
      'Groupe D',
      'Groupe E',
      'Groupe F',
      'Groupe G',
      'Groupe H',
      'Groupe I',
    ]);
    expect(vLevels[4].kind, LevelKind.group);
    expect(vLevels[5].kind, LevelKind.groupManager);
    expect(vLevels.first.position, isNull);
  });

  test('autre convention : pas de liste, saisie libre', () {
    expect(levelChoices('Commerce de gros'), isEmpty);
    expect(levelChoices(null), isEmpty);
  });

  test('un niveau va avec sa convention, ou pas', () {
    expect(levelFits('Syntec', '240'), isTrue);
    expect(levelFits('Syntec', '999'), isFalse);
    expect(levelFits('Syntec', 'Groupe C'), isFalse);
    expect(levelFits('Métallurgie', 'Groupe C'), isTrue);
    expect(levelFits('Métallurgie', '240'), isFalse);
    expect(levelFits('Commerce de gros', 'Niveau 3'), isTrue);
    expect(levelFits('Syntec', ''), isTrue);
    expect(levelFits('Syntec', null), isTrue);
  });
}
