import 'package:flutter/material.dart';

import '../logic/statement_categories.dart';

/// Le dessin d'une famille de dépenses : le même partout où la famille apparaît (budgets, alertes,
/// répartition, choix d'une famille). Les familles créées par l'utilisateur ont une étiquette.
IconData categoryIcon(StatementCategory pCategory) => switch (pCategory) {
  StatementCategory.income => Icons.payments_outlined,
  StatementCategory.housing => Icons.home_outlined,
  StatementCategory.bills => Icons.receipt_long_outlined,
  StatementCategory.groceries => Icons.shopping_basket_outlined,
  StatementCategory.transport => Icons.directions_car_outlined,
  StatementCategory.health => Icons.favorite_border,
  StatementCategory.leisure => Icons.theater_comedy_outlined,
  StatementCategory.shopping => Icons.shopping_bag_outlined,
  StatementCategory.cash => Icons.money_outlined,
  StatementCategory.savings => Icons.savings_outlined,
  StatementCategory.transfer => Icons.swap_horiz,
  StatementCategory.fees => Icons.account_balance_outlined,
  StatementCategory.other => Icons.category_outlined,
  _ => Icons.label_outline,
};
