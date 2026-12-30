/// Ce qu'une lecture a vraiment trouvé sur un papier, champ par champ, pour l'afficher en pastilles
/// et dire si la lecture est sûre. Que des valeurs lues : jamais de numéro ni d'identité.
library;

import 'invoice_reader.dart';
import 'paper_reader.dart';
import 'work_contract.dart';

enum ReadingField {
  person,
  payslipGross,
  payslipNet,
  payslipTaxable,
  payslipBonus,
  payslipProfitShare,
  jobEmployer,
  jobTitle,
  jobCoefficient,
  jobConvention,
  jobEntered,
  contractType,
  contractTrial,
  contractNotice,
  contractSalary,
  contractHours,
  taxIncome,
  taxAmount,
  settlement,
  identityExpires,
  invoiceVendor,
  invoiceAmount,
  invoiceDate,
  rentRent,
  rentCharges,
  pensionMonthly,
  pensionDepart,
  chequeAmount,
  chequeDeadline,
  holdingValue,
  lifeInvested,
  propertyTax,
  loanPrincipal,
  loanMonthly,
  homeInsurance,
  statementDebits,
}

/// Une valeur lue : un montant en centimes, une date, un texte ou un nombre selon le champ.
class ReadingFinding {
  const ReadingFinding(this.field, {this.cents, this.date, this.text, this.number});

  final ReadingField field;
  final int? cents;
  final DateTime? date;
  final String? text;
  final int? number;
}

enum Reliability { sure, partial, none }

/// Les valeurs trouvées par [pReading] (et [pInvoice] pour fournisseur, montant et date).
List<ReadingFinding> readingFindings(PaperReading pReading, InvoiceGuess pInvoice) {
  final vSlip = pReading.payslip;
  final vJob = pReading.payslipJob;
  final vContract = pReading.workContract;
  final vTax = pReading.tax;
  final vIdentity = pReading.identity;
  final vRent = pReading.rentReceipt;
  final vPension = pReading.pension;
  final vCheque = pReading.energyCheque;
  final vLife = pReading.lifeInsurance;
  final vCosts = pReading.lifeCosts;
  final vProperty = pReading.propertyTax;
  final vLoan = pReading.loan;
  final vLoanContract = pReading.loanContract;
  final vHome = pReading.homeInsurance;
  final vSettlement = pReading.settlement;

  return [
    if (pReading.person != null) ReadingFinding(ReadingField.person, text: pReading.person),
    if (vSlip?.grossCents != null)
      ReadingFinding(ReadingField.payslipGross, cents: vSlip!.grossCents),
    if (vSlip?.netCents != null) ReadingFinding(ReadingField.payslipNet, cents: vSlip!.netCents),
    if (vSlip?.taxableCents != null)
      ReadingFinding(ReadingField.payslipTaxable, cents: vSlip!.taxableCents),
    if (vSlip != null && vSlip.bonusCents > 0)
      ReadingFinding(ReadingField.payslipBonus, cents: vSlip.bonusCents),
    if (vSlip != null && vSlip.profitShareCents > 0)
      ReadingFinding(ReadingField.payslipProfitShare, cents: vSlip.profitShareCents),
    if (vJob?.employer != null) ReadingFinding(ReadingField.jobEmployer, text: vJob!.employer),
    if (vJob?.title != null) ReadingFinding(ReadingField.jobTitle, text: vJob!.title),
    if (vJob?.coefficient != null)
      ReadingFinding(ReadingField.jobCoefficient, text: vJob!.coefficient),
    if (vJob?.convention != null)
      ReadingFinding(ReadingField.jobConvention, text: vJob!.convention),
    if (vJob?.enteredOn != null) ReadingFinding(ReadingField.jobEntered, date: vJob!.enteredOn),
    if (vContract?.type != null)
      ReadingFinding(
        ReadingField.contractType,
        text: vContract!.type == ContractType.cdi ? 'CDI' : 'CDD',
      ),
    if (vContract?.trialMonths != null)
      ReadingFinding(ReadingField.contractTrial, number: vContract!.trialMonths),
    if (vContract?.noticeMonths != null)
      ReadingFinding(ReadingField.contractNotice, number: vContract!.noticeMonths),
    if (vContract?.monthlyGrossCents != null)
      ReadingFinding(ReadingField.contractSalary, cents: vContract!.monthlyGrossCents),
    if (vContract?.weeklyHours != null)
      ReadingFinding(ReadingField.contractHours, number: vContract!.weeklyHours),
    if (vTax?.taxableIncomeCents != null || vTax?.referenceIncomeCents != null)
      ReadingFinding(
        ReadingField.taxIncome,
        cents: vTax!.taxableIncomeCents ?? vTax.referenceIncomeCents,
      ),
    if (vTax?.netTaxCents != null) ReadingFinding(ReadingField.taxAmount, cents: vTax!.netTaxCents),
    if (vSettlement != null) ReadingFinding(ReadingField.settlement, cents: vSettlement.cents),
    if (vIdentity?.expires != null)
      ReadingFinding(ReadingField.identityExpires, date: vIdentity!.expires),
    if (pInvoice.vendor != null) ReadingFinding(ReadingField.invoiceVendor, text: pInvoice.vendor),
    if (pInvoice.amountCents != null)
      ReadingFinding(ReadingField.invoiceAmount, cents: pInvoice.amountCents),
    if (pInvoice.date != null) ReadingFinding(ReadingField.invoiceDate, date: pInvoice.date),
    if (vRent != null) ReadingFinding(ReadingField.rentRent, cents: vRent.rentCents),
    if (vRent != null && vRent.chargesCents > 0)
      ReadingFinding(ReadingField.rentCharges, cents: vRent.chargesCents),
    if (vPension?.monthlyCents != null)
      ReadingFinding(ReadingField.pensionMonthly, cents: vPension!.monthlyCents),
    if (vPension?.departYear != null)
      ReadingFinding(ReadingField.pensionDepart, number: vPension!.departYear),
    if (vCheque != null) ReadingFinding(ReadingField.chequeAmount, cents: vCheque.amountCents),
    if (vCheque?.deadline != null)
      ReadingFinding(ReadingField.chequeDeadline, date: vCheque!.deadline),
    if (vLife != null) ReadingFinding(ReadingField.holdingValue, cents: vLife.cents),
    if (vCosts?.investedCents != null)
      ReadingFinding(ReadingField.lifeInvested, cents: vCosts!.investedCents),
    if (vProperty != null) ReadingFinding(ReadingField.propertyTax, cents: vProperty.cents),
    if (vLoanContract?.principalCents != null)
      ReadingFinding(ReadingField.loanPrincipal, cents: vLoanContract!.principalCents),
    if (vLoan != null) ReadingFinding(ReadingField.loanMonthly, cents: vLoan.monthlyCents),
    if (vHome != null) ReadingFinding(ReadingField.homeInsurance, cents: vHome.annualCents),
    if (pReading.statement != null && pReading.statement!.debits.isNotEmpty)
      ReadingFinding(ReadingField.statementDebits, number: pReading.statement!.debits.length),
  ];
}

/// Sûre quand la sorte est reconnue et qu'au moins une valeur est lue ; partielle quand il manque
/// l'un des deux ; aucune quand rien n'est reconnu.
Reliability readingReliability(PaperReading pReading, List<ReadingFinding> pFindings) {
  if (pReading.kind == null && pFindings.isEmpty) {
    return Reliability.none;
  }

  return pReading.kind != null && pFindings.isNotEmpty ? Reliability.sure : Reliability.partial;
}
