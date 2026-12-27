import 'dart:convert';

import '../logic/cap_widget.dart';
import '../logic/month_cap.dart';
import '../storage/widget_store.dart';
import 'settings_controller.dart';

/// Tient `cap.json` à jour : écrit le cap du mois au départ puis à chaque changement des réglages
/// (nouveau cap calculé, montants masqués ou non). N'écrit que si le contenu a changé. Une erreur
/// d'écriture n'arrête rien : le widget garde alors sa dernière ligne.
void syncCapWidget(
  SettingsController pSettings,
  WidgetStore pStore, {
  DateTime Function()? pClock,
}) {
  String? vLast;

  Future<void> write() async {
    final vPayload = capWidgetPayload(
      MonthCap.fromJson(pSettings.rawSetting(monthCapKey)),
      (pClock ?? DateTime.now)(),
      pHidden: pSettings.amountsHidden,
    );
    final vText = jsonEncode(vPayload);
    if (vText == vLast) {
      return;
    }
    vLast = vText;
    try {
      await pStore.write(vPayload);
    } on Object {
      vLast = null;
    }
  }

  pSettings.addListener(write);
  write();
}
