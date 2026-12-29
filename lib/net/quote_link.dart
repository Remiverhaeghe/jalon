import '../logic/quotes.dart';

/// Lecture d'un cours ; remplacée par une fausse dans les tests.
abstract interface class QuoteLink {
  /// Dernier cours du titre [pTicker], ou null quand le service ne le donne pas.
  Future<Quote?> fetch(String pTicker);
}
