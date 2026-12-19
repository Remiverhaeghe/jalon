import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/app_version.dart';

void main() {
  test('la version affichée est celle de pubspec.yaml', () {
    final vLine = File(
      'pubspec.yaml',
    ).readAsLinesSync().firstWhere((pLine) => pLine.startsWith('version:'));

    expect(vLine.split(':').last.trim().split('+').first, appVersion);
  });

  test('un journal exporté commence par la version complète', () {
    expect(withVersionHeader('ligne'), startsWith('Jalon $appVersion (build '));
    expect(withVersionHeader('ligne'), endsWith('\nligne'));
  });
}
