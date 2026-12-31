import 'profiles.dart';

/// À qui revient un nom lu sur un papier.
enum OwnerKind { me, relative, unknown }

/// Résultat de la reconnaissance d'un nom : [ownerId] vaut `Profile.meId` pour « moi », l'identifiant
/// du proche reconnu, ou reste vide quand le nom est inconnu.
class OwnerMatch {
  const OwnerMatch(this.kind, this.ownerId);

  final OwnerKind kind;
  final String ownerId;
}

const _accents = {
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'ô': 'o',
  'ö': 'o',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ÿ': 'y',
  'ñ': 'n',
};

/// Les mots d'un nom, sans accent ni majuscule ni ponctuation : « DUPONT Jean-Marc » et
/// « jean marc dupont » donnent les mêmes mots.
Set<String> nameWords(String pName) {
  final vBuffer = StringBuffer();
  for (final vRune in pName.toLowerCase().runes) {
    final vChar = String.fromCharCode(vRune);
    vBuffer.write(_accents[vChar] ?? vChar);
  }

  return {
    for (final vWord in vBuffer.toString().split(RegExp(r'[^a-z0-9]+')))
      if (vWord.isNotEmpty) vWord,
  };
}

/// Vrai quand [pA] et [pB] désignent la même personne : mêmes mots, ou tous les mots du plus court
/// (au moins deux) contenus dans l'autre (un deuxième prénom, un nom d'usage de plus).
bool sameName(String pA, String pB) {
  final vA = nameWords(pA);
  final vB = nameWords(pB);
  if (vA.isEmpty || vB.isEmpty) {
    return false;
  }
  if (vA.length == vB.length) {
    return vA.containsAll(vB);
  }
  final (vShort, vLong) = vA.length < vB.length ? (vA, vB) : (vB, vA);

  return vShort.length >= 2 && vLong.containsAll(vShort);
}

/// Reconnaît [pName] parmi « moi » ([pMyName]) et les proches [pProfiles].
OwnerMatch matchOwner(String pName, String? pMyName, List<Profile> pProfiles) {
  if (pMyName != null && sameName(pName, pMyName)) {
    return const OwnerMatch(OwnerKind.me, Profile.meId);
  }
  for (final vProfile in pProfiles) {
    if (sameName(pName, vProfile.name)) {
      return OwnerMatch(OwnerKind.relative, vProfile.id);
    }
  }

  return const OwnerMatch(OwnerKind.unknown, '');
}
