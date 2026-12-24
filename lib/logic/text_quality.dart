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

final _readable = RegExp("[A-Za-z0-9\u00C0-\u00FF.,;:'\\-/\u20AC%()]");

/// Vrai quand [pText] est long et que moins des trois quarts de ses signes sont des lettres, des
/// chiffres ou une ponctuation courante : un PDF aux polices sans table de correspondance (type 3)
/// livre des caractères cassés. Un tel texte ne se lit pas : la reconnaissance de texte prend le
/// relais.
bool looksGarbled(String pText) {
  var vSigns = 0;
  var vReadable = 0;
  for (final vChar in pText.split('')) {
    if (vChar.trim().isEmpty) {
      continue;
    }
    vSigns++;
    if (_readable.hasMatch(vChar)) {
      vReadable++;
    }
  }

  return vSigns >= 200 && vReadable * 4 < vSigns * 3;
}
