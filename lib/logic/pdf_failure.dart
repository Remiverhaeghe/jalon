/// Pourquoi un PDF n'a pas pu être lu, d'après l'erreur de l'extracteur : de quoi dire à la personne
/// quoi faire plutôt qu'un message unique. Seul le type d'échec est gardé, jamais le texte de
/// l'erreur.
library;

enum PdfFailure { protectedByPassword, unknownStructure, unreadable }

/// Classe l'échec [pError] : un mot de passe demandé, une structure que l'extracteur ne connaît
/// pas (erreur de type), ou une autre cause.
PdfFailure classifyPdfError(Object pError) {
  final vText = pError.toString().toLowerCase();
  if (vText.contains('password') || vText.contains('encrypt') || vText.contains('mot de passe')) {
    return PdfFailure.protectedByPassword;
  }
  if (pError is TypeError) {
    return PdfFailure.unknownStructure;
  }

  return PdfFailure.unreadable;
}
