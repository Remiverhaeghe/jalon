/// Ce qu'une autre appli a partagé avec Jalon : un texte, un PDF ou une image. Le téléphone le
/// range dans un petit fichier que l'appli reprend à son ouverture ; ici, seulement sa lecture.
library;

import 'dart:convert';

enum SharedKind {
  text,
  pdf,
  image,

  /// Demande d'ajout venue du raccourci d'écran d'accueil : rien à lire, seulement le formulaire.
  add,

  /// Demande de la tuile des réglages rapides : masquer ou montrer les montants.
  hide;

  static SharedKind? fromName(Object? pName) =>
      values.where((pKind) => pKind.name == pName).firstOrNull;
}

class SharedPayload {
  const SharedPayload({required this.kind, this.text, this.path, this.hidden = false});

  final SharedKind kind;

  /// Le texte partagé, pour [SharedKind.text].
  final String? text;

  /// Le fichier copié sur le téléphone, pour un PDF ou une image.
  final String? path;

  /// Pour [SharedKind.hide] : les montants doivent-ils être masqués ?
  final bool hidden;

  /// Lit la note laissée par le téléphone ; null quand elle est illisible ou incomplète.
  static SharedPayload? parse(String pJson) {
    final Object? vDecoded;
    try {
      vDecoded = jsonDecode(pJson);
    } on FormatException {
      return null;
    }
    if (vDecoded is! Map<String, Object?>) {
      return null;
    }
    final vKind = SharedKind.fromName(vDecoded['kind']);
    final vText = vDecoded['text'];
    final vPath = vDecoded['path'];
    if (vKind == null) {
      return null;
    }
    if (vKind == SharedKind.hide) {
      return SharedPayload(kind: vKind, hidden: vDecoded['hidden'] == true);
    }
    if (vKind == SharedKind.add) {
      return const SharedPayload(kind: SharedKind.add);
    }
    if (vKind == SharedKind.text) {
      return vText is String && vText.trim().isNotEmpty
          ? SharedPayload(kind: vKind, text: vText)
          : null;
    }

    return vPath is String && vPath.isNotEmpty ? SharedPayload(kind: vKind, path: vPath) : null;
  }
}
