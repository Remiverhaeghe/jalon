/// Le contrat d'un abonnement lu sur son texte : le fournisseur et ce que le contrat dit du préavis,
/// du rythme de paiement et de l'engagement. Ce ne sont que des propositions.
library;

import 'contract_reader.dart';
import 'invoice_reader.dart';

class SubscriptionContract {
  const SubscriptionContract({required this.vendor, required this.guess});

  /// Le fournisseur, tel qu'il s'écrit en tête du contrat.
  final String vendor;
  final ContractGuess guess;
}

/// Le contrat d'abonnement de [pText] ; null sans fournisseur lisible ou sans rien d'utile à
/// reporter (préavis, rythme ou référence).
SubscriptionContract? readSubscriptionContract(String pText) {
  final vVendor = readInvoice(pText, DateTime(2100)).vendor;
  final vGuess = readContract(pText);
  if (vVendor == null ||
      (vGuess.noticeDays == null && vGuess.periodMonths == null && vGuess.reference == null)) {
    return null;
  }

  return SubscriptionContract(vendor: vVendor, guess: vGuess);
}
