import '../logic/job_offers.dart';
import 'settings_controller.dart';

/// Les offres gardées de chaque personne, sous la clé `jobOffers` (profil → liste d'offres).
extension JobOffersSettings on SettingsController {
  List<JobOffer> offersOf(String pOwnerId) {
    final vRaw = rawSetting('jobOffers');

    return offersFromJson(vRaw is Map<String, Object?> ? vRaw[pOwnerId] : null);
  }

  Future<void> saveOffer(String pOwnerId, JobOffer pOffer) =>
      _store(pOwnerId, withOffer(offersOf(pOwnerId), pOffer));

  Future<void> removeOffer(String pOwnerId, String pId) =>
      _store(pOwnerId, withoutOffer(offersOf(pOwnerId), pId));

  Future<void> _store(String pOwnerId, List<JobOffer> pOffers) {
    final vRaw = rawSetting('jobOffers');
    final vAll = <String, Object?>{if (vRaw is Map<String, Object?>) ...vRaw};
    vAll[pOwnerId] = offersToJson(pOffers);

    return setRawSetting('jobOffers', vAll);
  }
}
