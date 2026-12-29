import '../logic/payslip_job.dart';
import 'settings_controller.dart';

/// Le poste de chaque personne, lu sur ses bulletins, sous la clé `jobs` (profil → poste).
extension JobSettings on SettingsController {
  /// Le poste de la personne [pOwnerId] (vide pour « moi »), ou null tant qu'aucun bulletin n'en dit.
  JobFacts? jobOf(String pOwnerId) {
    final vRaw = rawSetting('jobs');
    final vOne = vRaw is Map<String, Object?> ? vRaw[pOwnerId] : null;

    return vOne is Map<String, Object?> ? JobFacts.fromJson(vOne) : null;
  }

  /// Range le poste lu sur un bulletin ; un bulletin plus ancien que celui déjà lu ne remplace rien.
  /// Renvoie vrai quand le poste a changé.
  Future<bool> setJob(String pOwnerId, JobFacts pJob) async {
    final vOld = jobOf(pOwnerId);
    if (vOld != null && pJob.asOf.isBefore(vOld.asOf)) {
      return false;
    }
    if (vOld != null && pJob.changesFrom(vOld).isNotEmpty) {
      final vPrevRaw = rawSetting('jobsPrev');
      final vPrev = <String, Object?>{if (vPrevRaw is Map<String, Object?>) ...vPrevRaw};
      vPrev[pOwnerId] = vOld.toJson();
      await setRawSetting('jobsPrev', vPrev);
    }
    final vRaw = rawSetting('jobs');
    final vAll = <String, Object?>{if (vRaw is Map<String, Object?>) ...vRaw};
    vAll[pOwnerId] = pJob.toJson();
    await setRawSetting('jobs', vAll);

    return true;
  }

  /// Le poste d'avant le dernier changement (coefficient, statut, emploi…) ; null sans changement.
  JobFacts? previousJobOf(String pOwnerId) {
    final vRaw = rawSetting('jobsPrev');
    final vOne = vRaw is Map<String, Object?> ? vRaw[pOwnerId] : null;

    return vOne is Map<String, Object?> ? JobFacts.fromJson(vOne) : null;
  }
}
