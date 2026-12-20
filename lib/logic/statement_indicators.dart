/// Indicateurs d'un coup d'œil sur les relevés : un niveau (bon, à surveiller, mauvais) par repère,
/// pour ne pas avoir à lire toute l'analyse.
library;

import 'key_figures.dart';
import 'statement_insights.dart';

enum IndicatorLevel { good, warn, bad }

enum IndicatorKind { kept, fixed, unusual, balance }

class StatementIndicator {
  const StatementIndicator({required this.kind, required this.level, required this.value});

  final IndicatorKind kind;
  final IndicatorLevel level;

  /// Pourcentage, nombre de paiements ou centimes selon [kind].
  final int value;
}

IndicatorLevel _byThresholds(num pValue, {required num pGood, required num pWarn}) =>
    pValue >= pGood
    ? IndicatorLevel.good
    : pValue >= pWarn
    ? IndicatorLevel.warn
    : IndicatorLevel.bad;

/// Indicateurs de [pFigures] (solde de la période) et de [pInsights] (dernier mois) ; ceux qu'on
/// ne peut pas calculer sont absents.
List<StatementIndicator> statementIndicators(
  StatementFigures? pFigures,
  StatementInsights? pInsights,
) => [
  if (pInsights?.keptPercent case final int vKept)
    StatementIndicator(
      kind: IndicatorKind.kept,
      level: _byThresholds(vKept, pGood: 10, pWarn: 0),
      value: vKept,
    ),
  if (pInsights?.fixedPercent case final int vFixed)
    StatementIndicator(
      kind: IndicatorKind.fixed,
      level: _byThresholds(-vFixed, pGood: -49, pWarn: -69),
      value: vFixed,
    ),
  if (pInsights case final StatementInsights vInsights)
    StatementIndicator(
      kind: IndicatorKind.unusual,
      level: _byThresholds(-vInsights.unusual.length, pGood: 0, pWarn: -2),
      value: vInsights.unusual.length,
    ),
  if (pFigures != null)
    StatementIndicator(
      kind: IndicatorKind.balance,
      level: pFigures.balance >= 0 ? IndicatorLevel.good : IndicatorLevel.bad,
      value: pFigures.balance,
    ),
];
