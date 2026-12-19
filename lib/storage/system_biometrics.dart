import 'dart:developer' as developer;

import 'package:local_auth/local_auth.dart';

import 'biometrics.dart';
import '../logic/activity_log.dart';

/// Empreinte du téléphone par `local_auth`. Toute erreur du système (pas de lecteur, trop
/// d'essais, activité non prête) vaut un refus : le code d'ouverture reste toujours possible.
class SystemBiometrics implements Biometrics {
  SystemBiometrics([LocalAuthentication? pAuth]) : _auth = pAuth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> available() async {
    try {
      return await _auth.canCheckBiometrics && (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on Object catch (pError) {
      developer.log('Empreinte indisponible : $pError', name: 'jalon.empreinte');
      noteActivity(
        'empreinte',
        'Empreinte indisponible : ${pError.runtimeType}',
        pLevel: LogLevel.error,
      );

      return false;
    }
  }

  @override
  Future<bool> authenticate(String pReason) async {
    try {
      return await _auth.authenticate(
        localizedReason: pReason,
        options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
      );
    } on Object catch (pError) {
      developer.log('Empreinte refusée : $pError', name: 'jalon.empreinte');
      noteActivity(
        'empreinte',
        'Empreinte refusée : ${pError.runtimeType}',
        pLevel: LogLevel.error,
      );

      return false;
    }
  }
}
