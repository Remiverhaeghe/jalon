import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers.dart';

String paperKindLabel(AppLocalizations pTexts, PaperKind pKind) => switch (pKind) {
  PaperKind.payslip => pTexts.paperKindPayslip,
  PaperKind.rentReceipt => pTexts.paperKindRentReceipt,
  PaperKind.energyBill => pTexts.paperKindEnergyBill,
  PaperKind.phoneBill => pTexts.paperKindPhoneBill,
  PaperKind.bankStatement => pTexts.paperKindBankStatement,
  PaperKind.taxNotice => pTexts.paperKindTaxNotice,
  PaperKind.insuranceCertificate => pTexts.paperKindInsuranceCertificate,
  PaperKind.energyCheque => pTexts.paperKindEnergyCheque,
  PaperKind.identity => pTexts.paperKindIdentity,
  PaperKind.other => pTexts.paperKindOther,
};

String todoKindLabel(AppLocalizations pTexts, TodoKind pKind) => switch (pKind) {
  TodoKind.ask => pTexts.todoKindAsk,
  TodoKind.pay => pTexts.todoKindPay,
  TodoKind.appointment => pTexts.todoKindAppointment,
  TodoKind.improve => pTexts.todoKindImprove,
  TodoKind.other => pTexts.todoKindOther,
};

/// « novembre 2014 » pour un papier mensuel, « 2025 » pour un papier annuel.
String periodText(String pLocale, DateTime pPeriod, PaperCadence pCadence) {
  if (pCadence == PaperCadence.yearly) {
    return pPeriod.year.toString();
  }

  return DateFormat.yMMMM(pLocale).format(pPeriod);
}
