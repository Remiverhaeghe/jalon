import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/ui/category_icon.dart';

void main() {
  test('chaque famille a son dessin, les familles de l\'utilisateur ont l\'étiquette', () {
    final vBuilt = [
      for (final vCategory in StatementCategory.values)
        if (!vCategory.isCustom) categoryIcon(vCategory),
    ];

    expect(vBuilt.toSet().length, vBuilt.length);
    expect(categoryIcon(StatementCategory.groceries), Icons.shopping_basket_outlined);
    expect(categoryIcon(StatementCategory.custom1), Icons.label_outline);
    expect(categoryIcon(StatementCategory.custom6), Icons.label_outline);
  });
}
