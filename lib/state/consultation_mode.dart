import 'package:flutter/foundation.dart';

/// Mode consultation : tant qu'il est actif, rien n'est écrit (éléments, papiers, réglages), pour
/// montrer l'appli à un proche sans risque de la changer. Il n'est pas gardé : il est coupé à
/// chaque lancement, on ne peut donc pas se retrouver bloqué.
class ConsultationMode {
  const ConsultationMode._();

  static final _active = ValueNotifier<bool>(false);

  /// Pour que l'écran suive l'état du mode.
  static ValueListenable<bool> get listenable => _active;

  static bool get active => _active.value;

  static set active(bool pValue) => _active.value = pValue;
}
