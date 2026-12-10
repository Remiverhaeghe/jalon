import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:image_picker/image_picker.dart';

/// D'où vient la photo d'une facture ou d'une notice.
enum ProofSource { camera, gallery }

/// Photo d'une facture ou d'une notice, rangée dans le dossier de l'appli, sur le téléphone ;
/// remplacé par une version en mémoire dans les tests.
abstract interface class ProofStore {
  /// Prend ou choisit une photo pour l'élément [pItemId], la copie chez l'appli et rend son nom de
  /// fichier ; null quand l'utilisateur renonce.
  Future<String?> add(String pItemId, ProofSource pSource);

  /// Image du fichier [pName] ; null quand il n'existe plus.
  ImageProvider? image(String pName);

  /// Efface le fichier [pName] ; sans effet s'il n'existe pas.
  Future<void> remove(String pName);
}

/// Choix d'une photo : rend le chemin du fichier, ou null quand on renonce.
typedef PhotoPicker = Future<String?> Function(ProofSource pSource);

/// Appareil photo et galerie du système : l'appli ne demande aucune permission, c'est l'application
/// du système qui prend ou donne la photo. Redimensionnée et compressée pour rester légère.
Future<String?> pickSystemPhoto(ProofSource pSource) async {
  final vPhoto = await ImagePicker().pickImage(
    source: pSource == ProofSource.camera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 1600,
    imageQuality: 80,
  );

  return vPhoto?.path;
}

/// Photos dans le dossier `proofs` de l'appli.
class FileProofStore implements ProofStore {
  FileProofStore(this.folder, {this.picker = pickSystemPhoto, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Directory folder;
  final PhotoPicker picker;
  final DateTime Function() _clock;

  @override
  Future<String?> add(String pItemId, ProofSource pSource) async {
    final vPicked = await picker(pSource);
    if (vPicked == null) {
      return null;
    }
    await folder.create(recursive: true);
    final rName = '$pItemId-${_clock().millisecondsSinceEpoch}.jpg';
    await File(vPicked).copy('${folder.path}/$rName');

    return rName;
  }

  @override
  ImageProvider? image(String pName) {
    final vFile = _file(pName);

    return vFile != null && vFile.existsSync() ? FileImage(vFile) : null;
  }

  @override
  Future<void> remove(String pName) async {
    final vFile = _file(pName);
    try {
      if (vFile != null && await vFile.exists()) {
        await vFile.delete();
      }
    } on FileSystemException catch (pError) {
      developer.log('Photo non effacée : $pError', name: 'jalon.photos');
    }
  }

  /// Fichier du dossier de l'appli ; null pour un nom qui en sortirait (sauvegarde trafiquée).
  File? _file(String pName) {
    if (pName.isEmpty || pName.contains('/') || pName.contains(r'\') || pName.contains('..')) {
      return null;
    }

    return File('${folder.path}/$pName');
  }
}
