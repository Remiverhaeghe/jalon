/// Dossier de candidature à une location : les pièces qu'un propriétaire demande d'ordinaire, et ce
/// qu'un dossier de papiers en contient déjà. Une aide de rangement, pas la liste légale.
library;

import 'papers.dart';

/// Pièces demandées.
enum TenantPiece { identity, payslips, taxNotice, rentReceipts, insurance }

/// État d'une pièce : [have] exemplaires trouvés sur [need] attendus.
class TenantPieceStatus {
  const TenantPieceStatus({required this.piece, required this.have, required this.need});

  final TenantPiece piece;
  final int have;
  final int need;

  bool get complete => have >= need;
}

/// Nombre de mois récents demandés pour les fiches de paie et les quittances.
const tenantFileMonths = 3;

/// Pièces du dossier de candidature trouvées dans [pPapers] (un dossier de la personne), à la date
/// [pNow] : les trois derniers mois de fiches de paie et de quittances, un avis d'imposition des
/// deux dernières années, une pièce d'identité, une attestation d'assurance.
List<TenantPieceStatus> tenantFile(Iterable<Paper> pPapers, DateTime pNow) {
  final vPapers = pPapers.where((pPaper) => !pPaper.archived).toList();
  final vFirstMonth = DateTime(pNow.year, pNow.month - tenantFileMonths);
  final vFirstYear = pNow.year - 2;

  int months(PaperKind pKind) => {
    for (final vPaper in vPapers)
      if (vPaper.kind == pKind && !vPaper.period.isBefore(vFirstMonth))
        DateTime(vPaper.period.year, vPaper.period.month),
  }.length;

  return [
    TenantPieceStatus(
      piece: TenantPiece.identity,
      have: vPapers.where((pPaper) => pPaper.kind == PaperKind.identity).length,
      need: 1,
    ),
    TenantPieceStatus(
      piece: TenantPiece.payslips,
      have: months(PaperKind.payslip),
      need: tenantFileMonths,
    ),
    TenantPieceStatus(
      piece: TenantPiece.taxNotice,
      have: vPapers
          .where((pPaper) => pPaper.kind == PaperKind.taxNotice && pPaper.period.year >= vFirstYear)
          .length,
      need: 1,
    ),
    TenantPieceStatus(
      piece: TenantPiece.rentReceipts,
      have: months(PaperKind.rentReceipt),
      need: tenantFileMonths,
    ),
    TenantPieceStatus(
      piece: TenantPiece.insurance,
      have: vPapers.where((pPaper) => pPaper.kind == PaperKind.insuranceCertificate).length,
      need: 1,
    ),
  ];
}
