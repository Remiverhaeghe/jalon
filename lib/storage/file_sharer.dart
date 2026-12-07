import 'dart:convert';

import 'package:share_plus/share_plus.dart';

/// Envoie un fichier texte construit en mémoire vers une autre appli (agenda, messagerie, notes) ;
/// remplacé par un faux dans les tests.
abstract interface class FileSharer {
  Future<void> shareText(String pName, String pContent, {required String pMime});
}

/// Feuille de partage d'Android : aucun réseau, aucune autorisation, le fichier n'est pas écrit sur
/// le téléphone.
class SystemFileSharer implements FileSharer {
  const SystemFileSharer();

  @override
  Future<void> shareText(String pName, String pContent, {required String pMime}) =>
      SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(utf8.encode(pContent), name: pName, mimeType: pMime)],
          fileNameOverrides: [pName],
        ),
      );
}

/// Partage en mémoire, pour les tests.
class MemoryFileSharer implements FileSharer {
  final shared = <({String name, String content, String mime})>[];

  @override
  Future<void> shareText(String pName, String pContent, {required String pMime}) async {
    shared.add((name: pName, content: pContent, mime: pMime));
  }
}
