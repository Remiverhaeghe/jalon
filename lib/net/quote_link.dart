import '../logic/quotes.dart';

/// Lecture d'un cours ; remplacée par une fausse dans les tests. La clé du service reste dans un
/// fichier du téléphone, hors sauvegarde.
abstract interface class QuoteLink {
  /// Vrai quand une clé est enregistrée.
  Future<bool> hasKey();

  Future<void> saveKey(String pKey);

  /// Dernier cours du titre [pTicker], ou null quand le service ne le donne pas.
  Future<Quote?> fetch(String pTicker);
}
