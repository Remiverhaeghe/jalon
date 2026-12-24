import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/custom_categories.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_categories.dart';

void main() {
  tearDown(() => applyCustomCategories(const []));

  test('les mots saisis sont ramenés à la forme comparée, sans doublon ni vide', () {
    expect(parseCategoryWords('Véto, CROQUETTES ;\nvéto,, '), ['veto', 'croquettes']);
    expect(parseCategoryWords('  '), isEmpty);
  });

  test('une ligne dont le libellé porte un mot de la famille y est rangée', () {
    applyCustomCategories(const [
      CustomCategory(slot: StatementCategory.custom1, name: 'Chat', words: ['veto']),
    ]);

    expect(categorize('CB CLINIQUE VETO DEMO', -4500), StatementCategory.custom1);
    expect(customCategoryName(StatementCategory.custom1), 'Chat');
    expect(customCategoryName(StatementCategory.custom2), isNull);
    // Un choix fait pour ce commerçant passe avant les mots de la famille
    expect(
      categorize(
        'CB CLINIQUE VETO DEMO',
        -4500,
        pOverrides: {merchantKey('CB CLINIQUE VETO DEMO'): StatementCategory.health},
      ),
      StatementCategory.health,
    );
  });

  test('sans famille, rien ne change', () {
    expect(categorize('CB CLINIQUE VETO DEMO', -4500), StatementCategory.other);
  });

  test('les familles se relisent et une place ne sert qu\'une fois', () {
    final vJson = customCategoriesToJson(const [
      CustomCategory(slot: StatementCategory.custom2, name: 'Jardin', words: ['gamm']),
      CustomCategory(slot: StatementCategory.custom2, name: 'Doublon'),
    ]);
    final vBack = customCategoriesFromJson([
      ...vJson,
      {'slot': 'other', 'name': 'Faux'},
      {'slot': 'custom3', 'name': ' '},
      'x',
    ]);

    expect(vBack.length, 1);
    expect(vBack.single.name, 'Jardin');
    expect(vBack.single.words, ['gamm']);
    expect(customCategoriesFromJson(null), isEmpty);
  });

  test('la première place libre est donnée, null quand les six sont prises', () {
    expect(freeCustomSlot(const []), StatementCategory.custom1);
    final vFull = [
      for (final vSlot in StatementCategory.values)
        if (vSlot.isCustom) CustomCategory(slot: vSlot, name: vSlot.name),
    ];
    expect(freeCustomSlot(vFull), isNull);
    expect(freeCustomSlot([vFull.first]), StatementCategory.custom2);
  });
}
