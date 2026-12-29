/// Les droits d'un poste, pour la convention que dit son bulletin : Syntec ou Métallurgie.
library;

import 'convention_rights.dart';
import 'convention_rights_metal.dart';
import 'payslip_job.dart';

/// Les droits du poste [pJob] au jour [pNow], ou null quand sa convention n'est pas connue ou que
/// son niveau (coefficient Syntec, groupe de la Métallurgie) ne se lit pas.
List<ConventionRight>? rightsForJob(JobFacts pJob, DateTime pNow) {
  final vMonths = pJob.seniorityMonths(pNow);
  final vSyntec = syntecProfile(pJob.convention, pJob.coefficient, vMonths);
  if (vSyntec != null) {
    return syntecRights(vSyntec);
  }
  if (isMetallurgy(pJob.convention)) {
    final vGroup = metallurgyGroup(pJob.coefficient, pJob.position);

    return vGroup == null ? null : metallurgyRights(vGroup, vMonths);
  }

  return null;
}
