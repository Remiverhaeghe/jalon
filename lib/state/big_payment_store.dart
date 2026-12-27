import 'settings_controller.dart';

/// Seuils proposés pour prévenir avant un gros paiement, en centimes ; 0 : jamais.
const bigPaymentChoices = [0, 5000, 10000, 20000, 50000];

/// Montant à partir duquel un abonnement prévient aussi trois jours avant, gardé dans les réglages
/// du téléphone ; 0 quand la fonction est coupée (départ).
extension BigPaymentSettings on SettingsController {
  int get bigPaymentCents {
    final vValue = rawSetting('bigPaymentCents');

    return vValue is int && vValue > 0 ? vValue : 0;
  }

  Future<void> setBigPaymentCents(int pCents) =>
      setRawSetting('bigPaymentCents', pCents <= 0 ? null : pCents);
}
