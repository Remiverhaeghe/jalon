import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/biometrics.dart';
import 'package:jalon/storage/settings_store.dart';

void main() {
  Future<SettingsController> make(
    FakeBiometrics pReader, {
    MemorySettingsStore? pStore,
    bool pPin = true,
  }) async {
    final vSettings = SettingsController(
      pStore ?? MemorySettingsStore(),
      pinIterations: 1000,
      biometrics: pReader,
    );
    await vSettings.load();
    if (pPin) {
      await vSettings.setPin('4821');
    }

    return vSettings;
  }

  test('sans lecteur, l\'empreinte n\'est pas proposée ni activable', () async {
    final vSettings = await make(FakeBiometrics(present: false));

    expect(vSettings.fingerprintAvailable, isFalse);
    expect(await vSettings.setFingerprint(true, 'raison'), isFalse);
    expect(vSettings.fingerprintOn, isFalse);
    expect(await vSettings.tryFingerprint('raison'), isFalse);
  });

  test('sans code, l\'empreinte ne s\'active pas : elle s\'ajoute au code', () async {
    final vReader = FakeBiometrics();
    final vSettings = await make(vReader, pPin: false);

    expect(await vSettings.setFingerprint(true, 'raison'), isFalse);
    expect(vReader.asked, isEmpty);
  });

  test('l\'activer demande une vérification, et un échec la laisse coupée', () async {
    final vReader = FakeBiometrics(ok: false);
    final vSettings = await make(vReader);

    expect(await vSettings.setFingerprint(true, 'Ouvrir'), isFalse);
    expect(vReader.asked, ['Ouvrir']);
    expect(vSettings.fingerprintOn, isFalse);
  });

  test('activée, elle ouvre l\'appli et se garde après un redémarrage', () async {
    final vStore = MemorySettingsStore();
    final vReader = FakeBiometrics();
    final vSettings = await make(vReader, pStore: vStore);

    expect(await vSettings.setFingerprint(true, 'raison'), isTrue);
    expect(vSettings.fingerprintOn, isTrue);
    expect(await vSettings.tryFingerprint('raison'), isTrue);

    final vAgain = SettingsController(vStore, pinIterations: 1000, biometrics: vReader);
    await vAgain.load();
    expect(vAgain.fingerprintOn, isTrue);

    vReader.ok = false;
    expect(await vAgain.tryFingerprint('raison'), isFalse);
  });

  test('la couper ou retirer le code la retire', () async {
    final vSettings = await make(FakeBiometrics());
    await vSettings.setFingerprint(true, 'raison');

    expect(await vSettings.setFingerprint(false, 'raison'), isTrue);
    expect(vSettings.fingerprintOn, isFalse);

    await vSettings.setFingerprint(true, 'raison');
    await vSettings.clearPin();
    await vSettings.setPin('1234');
    expect(vSettings.fingerprintOn, isFalse);
  });
}
