import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:jalon/storage/photo_enhance.dart';

void main() {
  late Directory vDir;
  late String vPath;

  setUp(() async {
    vDir = await Directory.systemTemp.createTemp('jalon-photo');
    vPath = '${vDir.path}/page.jpg';
    final vImage = img.Image(width: 40, height: 20);
    img.fill(vImage, color: img.ColorRgb8(200, 200, 200));
    await File(vPath).writeAsBytes(img.encodeJpg(vImage));
  });

  tearDown(() async {
    await vDir.delete(recursive: true);
  });

  test('sans quart de tour, la copie garde le sens de la photo', () async {
    final vCopy = await enhancePhoto(vPath);

    final vImage = img.decodeJpg(await File(vCopy!).readAsBytes())!;
    expect((vImage.width, vImage.height), (40, 20));
  });

  test('un quart de tour échange la largeur et la hauteur', () async {
    final vCopy = await enhancePhoto(vPath, pQuarterTurns: 1);

    final vImage = img.decodeJpg(await File(vCopy!).readAsBytes())!;
    expect((vImage.width, vImage.height), (20, 40));
  });

  test('une image qui ne se décode pas ne donne rien', () async {
    await File(vPath).writeAsBytes([1, 2, 3]);

    expect(await enhancePhoto(vPath), isNull);
  });
}
