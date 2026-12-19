/// Réglages d'apparence : taille du texte et langue de l'appli.
library;

/// Tailles de texte proposées, en multiple de celle du téléphone.
const textScales = <double>[0.9, 1.0, 1.15, 1.3];

/// Langues proposées : celle du téléphone, ou une langue imposée.
const appLanguages = <String>['system', 'fr', 'en'];

/// Taille de texte valide la plus proche de [pSaved] ; 1,0 pour une valeur absente ou absurde.
double normalizeTextScale(Object? pSaved) {
  if (pSaved is! num || !pSaved.isFinite) {
    return 1;
  }
  var rBest = 1.0;
  var vGap = double.infinity;
  for (final vScale in textScales) {
    final vDistance = (vScale - pSaved).abs();
    if (vDistance < vGap) {
      vGap = vDistance;
      rBest = vScale;
    }
  }

  return rBest;
}

/// Langue valide : « system » quand [pSaved] n'en est pas une.
String normalizeLanguage(Object? pSaved) {
  return appLanguages.contains(pSaved) ? pSaved! as String : 'system';
}
