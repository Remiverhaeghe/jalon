/// Jugement sur une lecture de photo : faut-il retenter sur une image éclaircie, laquelle garder.
library;

/// En dessous de ce nombre de lettres et de chiffres, la lecture est jugée trop maigre.
const photoMinUsefulChars = 120;

final _usefulChar = RegExp(r'[\p{L}\p{N}]', unicode: true);

int _useful(String? pText) => pText == null ? 0 : _usefulChar.allMatches(pText).length;

/// Vrai quand [pText] est absent ou trop court pour être celui d'un papier.
bool needsEnhancement(String? pText) => _useful(pText) < photoMinUsefulChars;

/// La lecture qui compte le plus de lettres et de chiffres ; la première à égalité.
String? betterReading(String? pFirst, String? pSecond) =>
    _useful(pSecond) > _useful(pFirst) ? pSecond : pFirst;
