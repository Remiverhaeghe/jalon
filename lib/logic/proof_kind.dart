import 'dart:typed_data';

/// Extension du fichier rangé d'après ses premiers octets : `pdf`, `jpg` ou `png` ; null pour tout
/// autre fichier. Sert à trier ce que l'on récupère sur le PC sans se fier au nom.
String? proofExtensionOf(Uint8List pBytes) {
  if (pBytes.length > 4 &&
      pBytes[0] == 0x25 &&
      pBytes[1] == 0x50 &&
      pBytes[2] == 0x44 &&
      pBytes[3] == 0x46) {
    return 'pdf';
  }
  if (pBytes.length > 3 && pBytes[0] == 0xFF && pBytes[1] == 0xD8 && pBytes[2] == 0xFF) {
    return 'jpg';
  }
  if (pBytes.length > 8 &&
      pBytes[0] == 0x89 &&
      pBytes[1] == 0x50 &&
      pBytes[2] == 0x4E &&
      pBytes[3] == 0x47) {
    return 'png';
  }

  return null;
}
