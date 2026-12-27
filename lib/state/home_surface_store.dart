import 'settings_controller.dart';

/// Surface de la maison en mètres carrés, gardée dans les réglages du téléphone ; 0 sans surface.
extension HomeSurfaceSettings on SettingsController {
  int get homeSurfaceM2 {
    final vValue = rawSetting('homeSurfaceM2');

    return vValue is int && vValue > 0 ? vValue : 0;
  }

  Future<void> setHomeSurface(int? pSquareMeters) => setRawSetting(
    'homeSurfaceM2',
    pSquareMeters == null || pSquareMeters <= 0 ? null : pSquareMeters,
  );
}
