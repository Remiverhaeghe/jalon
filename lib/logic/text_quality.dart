/// Contrôles simples sur un texte lu dans un document, pour savoir s'il est exploitable.
library;

/// Vrai quand [pText] est long et presque sans espace : un PDF dont les mots ne sont séparés que
/// par des décalages de lettres donne parfois « RELEVÉDECOMPTE ». Un texte français courant compte
/// un espace pour six caractères ; en dessous d'un pour vingt, les espaces manquent.
bool looksSpaceless(String pText) {
  var vSpaces = 0;
  var vOthers = 0;
  for (final vUnit in pText.codeUnits) {
    if (vUnit == 0x20 || vUnit == 0x09 || vUnit == 0xA0) {
      vSpaces++;
    } else if (vUnit != 0x0A && vUnit != 0x0D) {
      vOthers++;
    }
  }

  return vOthers >= 200 && vSpaces * 20 < vOthers;
}
