/// Empreinte ou visage du téléphone, derrière une interface pour que les tests n'aient pas besoin
/// du système.
abstract interface class Biometrics {
  /// Vrai quand le téléphone a une empreinte (ou un visage) enregistrée.
  Future<bool> available();

  /// Demande la vérification ; faux quand elle échoue, est annulée ou n'est pas possible.
  Future<bool> authenticate(String pReason);
}

/// Aucun lecteur : le code reste le seul moyen (version web, tests sans lecteur).
class NoBiometrics implements Biometrics {
  const NoBiometrics();

  @override
  Future<bool> available() async => false;

  @override
  Future<bool> authenticate(String pReason) async => false;
}

/// Lecteur simulé : [ok] décide du résultat, [asked] garde les demandes.
class FakeBiometrics implements Biometrics {
  FakeBiometrics({this.present = true, this.ok = true});

  bool present;
  bool ok;
  final asked = <String>[];

  @override
  Future<bool> available() async => present;

  @override
  Future<bool> authenticate(String pReason) async {
    asked.add(pReason);

    return present && ok;
  }
}
