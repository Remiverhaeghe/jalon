/// Un foyer fictif pour la démonstration : des échéances, des papiers, un poste et ses bulletins,
/// un crédit. Rien n'est réel et rien n'en part ni n'en reste : la démonstration vit en mémoire,
/// à côté des vraies données, et s'efface quand on la ferme.
library;

import 'demo_data.dart';
import 'item.dart';
import 'loans.dart';
import 'papers.dart';
import 'payslip_job.dart';
import 'payslips.dart';

const demoPersonName = 'Alex Exemple';

class DemoHousehold {
  const DemoHousehold({
    required this.items,
    required this.folders,
    required this.papers,
    required this.job,
    required this.payslips,
    required this.loan,
  });

  final List<JalonItem> items;
  final List<PaperFolder> folders;
  final List<Paper> papers;
  final JobFacts job;
  final List<PayslipFacts> payslips;
  final Loan loan;
}

/// Le foyer fictif au jour [pNow] : six bulletins, des papiers de quelques sortes (avec des
/// trous, pour que les rappels aient quelque chose à dire) et un crédit en cours.
DemoHousehold demoHousehold(DateTime pNow) {
  final vMonth = DateTime(pNow.year, pNow.month);
  DateTime monthsAgo(int pCount) => DateTime(vMonth.year, vMonth.month - pCount);
  const vFolder = 'demo-dossier';

  return DemoHousehold(
    items: demoItems(pNow),
    folders: const [PaperFolder(id: vFolder, name: demoPersonName)],
    papers: [
        for (var vAgo = 1; vAgo <= 6; vAgo++)
          Paper(
            id: '${demoIdPrefix}bulletin-$vAgo',
            folderId: vFolder,
            kind: PaperKind.payslip,
            period: monthsAgo(vAgo),
          ),
        for (final vAgo in [1, 2, 4])
          Paper(
            id: '${demoIdPrefix}loyer-$vAgo',
            folderId: vFolder,
            kind: PaperKind.rentReceipt,
            period: monthsAgo(vAgo),
          ),
        Paper(
          id: '${demoIdPrefix}impots',
          folderId: vFolder,
          kind: PaperKind.taxNotice,
          period: DateTime(pNow.year - 3),
        ),
        Paper(
          id: '${demoIdPrefix}identite',
          folderId: vFolder,
          kind: PaperKind.identity,
          period: DateTime(pNow.year - 2),
        ),
    ],
    job: JobFacts(
      asOf: monthsAgo(1),
      employer: 'Société Exemple',
      title: 'Ingénieur d\'études',
      status: 'Cadre',
      position: '3.1',
      coefficient: '170',
      convention: 'Syntec (IDCC 1486)',
      enteredOn: DateTime(pNow.year - 3, 9),
    ),
    payslips: [
      for (var vAgo = 6; vAgo >= 1; vAgo--)
        PayslipFacts(
          period: monthsAgo(vAgo),
          grossCents: 410000,
          taxableCents: 318000,
          netCents: 321000,
          employerCostCents: 585000,
        ),
    ],
    loan: Loan(
      id: '${demoIdPrefix}credit',
      name: 'Crédit exemple',
      principalCents: 18000000,
      rateBp: 320,
      months: 240,
      firstPayment: DateTime(pNow.year - 2, 3, 5),
    ),
  );
}
