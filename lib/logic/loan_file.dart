/// Dossier de demande de prêt immobilier : les pièces qu'une banque demande d'ordinaire et ce qu'un
/// dossier de papiers en contient déjà. Une aide de rangement, pas la liste de la banque.
library;

import 'papers.dart';

enum LoanPiece { identity, payslips, taxNotices, statements, proofOfAddress }

class LoanPieceStatus {
  const LoanPieceStatus({required this.piece, required this.have, required this.need});

  final LoanPiece piece;
  final int have;
  final int need;

  bool get complete => have >= need;
}

/// Mois récents de bulletins et de relevés demandés.
const loanFileMonths = 3;

/// Avis d'imposition demandés : les deux dernières années.
const loanFileTaxYears = 2;

/// Pièces du dossier de prêt trouvées dans [pPapers] à la date [pNow] : trois mois de bulletins et de
/// relevés, deux avis d'imposition, une pièce d'identité, un justificatif de domicile (facture
/// d'énergie ou de téléphone) de moins de trois mois.
List<LoanPieceStatus> loanFile(Iterable<Paper> pPapers, DateTime pNow) {
  final vPapers = pPapers.where((pPaper) => !pPaper.archived).toList();
  final vFirstMonth = DateTime(pNow.year, pNow.month - loanFileMonths);

  int months(bool Function(PaperKind) pTest) => {
    for (final vPaper in vPapers)
      if (pTest(vPaper.kind) && !vPaper.period.isBefore(vFirstMonth))
        DateTime(vPaper.period.year, vPaper.period.month),
  }.length;

  return [
    LoanPieceStatus(
      piece: LoanPiece.identity,
      have: vPapers.where((pPaper) => pPaper.kind == PaperKind.identity).length,
      need: 1,
    ),
    LoanPieceStatus(
      piece: LoanPiece.payslips,
      have: months((pKind) => pKind == PaperKind.payslip),
      need: loanFileMonths,
    ),
    LoanPieceStatus(
      piece: LoanPiece.taxNotices,
      have: {
        for (final vPaper in vPapers)
          if (vPaper.kind == PaperKind.taxNotice &&
              vPaper.period.year >= pNow.year - loanFileTaxYears)
            vPaper.period.year,
      }.length,
      need: loanFileTaxYears,
    ),
    LoanPieceStatus(
      piece: LoanPiece.statements,
      have: months((pKind) => pKind == PaperKind.bankStatement),
      need: loanFileMonths,
    ),
    LoanPieceStatus(
      piece: LoanPiece.proofOfAddress,
      have: months((pKind) => pKind == PaperKind.energyBill || pKind == PaperKind.phoneBill) > 0
          ? 1
          : 0,
      need: 1,
    ),
  ];
}
