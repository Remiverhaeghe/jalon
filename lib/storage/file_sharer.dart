import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

/// Envoie un fichier texte construit en mémoire vers une autre appli (agenda, messagerie, notes) ;
/// remplacé par un faux dans les tests.
abstract interface class FileSharer {
  Future<void> shareText(String pName, String pContent, {required String pMime});

  /// Envoie un fichier binaire (un PDF joint à un élément) vers une appli qui sait l'ouvrir.
  Future<void> shareBytes(String pName, Uint8List pBytes, {required String pMime});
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

  @override
  Future<void> shareBytes(String pName, Uint8List pBytes, {required String pMime}) =>
      SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(pBytes, name: pName, mimeType: pMime)],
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

  final sharedBytes = <({String name, int length, String mime})>[];

  @override
  Future<void> shareBytes(String pName, Uint8List pBytes, {required String pMime}) async {
    sharedBytes.add((name: pName, length: pBytes.length, mime: pMime));
  }
}

/// Lit le texte d'un fichier que l'utilisateur choisit ; null quand il renonce.
typedef TextFilePicker = Future<String?> Function();

/// Sélecteur de fichiers d'Android, sans autorisation de stockage.
Future<String?> pickTextFile() async {
  final vFile = await FilePicker.pickFile();

  return vFile == null ? null : utf8.decode(await vFile.readAsBytes(), allowMalformed: true);
}

/// Lit les octets d'un fichier que l'utilisateur choisit ; null quand il renonce.
typedef BytesFilePicker = Future<Uint8List?> Function();

/// Lit les octets de plusieurs fichiers choisis d'un coup ; liste vide quand l'utilisateur renonce.
typedef BytesFilesPicker = Future<List<Uint8List>> Function();

/// Sélecteur de plusieurs fichiers, qui rend le contenu brut de chacun.
Future<List<Uint8List>> pickBytesFiles() async {
  final vFiles = await FilePicker.pickFiles();

  return [for (final vFile in vFiles) await vFile.readAsBytes()];
}

/// Galerie du téléphone : toutes les photos se cochent d'un coup (sélecteur de photos du système,
/// sans permission), redimensionnées et compressées ; liste vide quand on renonce.
Future<List<Uint8List>> pickGalleryBytes() async {
  final vPhotos = await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 80);

  return [for (final vPhoto in vPhotos) await vPhoto.readAsBytes()];
}

/// Sélecteur de fichiers qui rend le contenu brut (un PDF ne se lit pas comme du texte).
Future<Uint8List?> pickBytesFile() async {
  final vFile = await FilePicker.pickFile();

  return vFile == null ? null : await vFile.readAsBytes();
}
