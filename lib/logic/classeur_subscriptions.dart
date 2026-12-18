/// Montants et émetteurs du Classeur repris dans les abonnements : la dernière facture d'énergie ou
/// de téléphone d'un émetteur met à jour le montant de l'abonnement qui porte son nom, avec un
/// changement de prix daté. Un émetteur sans abonnement est seulement signalé : un abonnement se
/// crée avec son échéance, que la facture ne donne pas.
library;

import 'classeur_import.dart';
import 'due.dart';
import 'item.dart';
import 'papers.dart';

/// Factures dont le montant est celui d'un abonnement payé chaque mois.
const _billKinds = {PaperKind.energyBill, PaperKind.phoneBill};

/// Une mise à jour proposée : l'abonnement, et le montant lu sur la facture de [since].
class SubscriptionUpdate {
  const SubscriptionUpdate({required this.item, required this.amountCents, required this.since});

  final JalonItem item;
  final int amountCents;
  final DateTime since;

  /// L'abonnement avec son nouveau montant ; un changement de prix est noté quand il en avait un.
  JalonItem apply() {
    final vOld = item.amountCents;

    return item.copyWith(
      amountCents: amountCents,
      priceChanges: vOld == null
          ? null
          : [
              ...item.priceChanges,
              PriceChange(date: since, fromCents: vOld, toCents: amountCents),
            ],
    );
  }
}

class ClasseurSubscriptionPlan {
  const ClasseurSubscriptionPlan({this.updates = const [], this.unmatched = const []});

  final List<SubscriptionUpdate> updates;

  /// Émetteurs de factures sans abonnement à leur nom.
  final List<String> unmatched;

  bool get isEmpty => updates.isEmpty && unmatched.isEmpty;
}

/// Rapproche les factures du Classeur des abonnements mensuels en cours : un émetteur se retrouve
/// dans le nom, le contact ou la référence de l'abonnement, sans tenir compte des accents ni des
/// majuscules. Seule la facture la plus récente de chaque émetteur compte ; un montant déjà juste ne
/// propose rien.
ClasseurSubscriptionPlan planClasseurSubscriptions(
  ClasseurExchange pExchange,
  List<JalonItem> pItems,
) {
  final vLatest = <String, ClasseurDocument>{};
  final vNames = <String, String>{};
  for (final vDocument in pExchange.documents) {
    final vIssuer = vDocument.issuer?.trim() ?? '';
    final vKey = simpleName(vIssuer);
    if (!_billKinds.contains(vDocument.kind) ||
        vKey.length < 2 ||
        vDocument.amountCents == null ||
        vDocument.amountCents! <= 0) {
      continue;
    }
    final vKnown = vLatest[vKey];
    if (vKnown == null || vDocument.period.isAfter(vKnown.period)) {
      vLatest[vKey] = vDocument;
      vNames[vKey] = vIssuer;
    }
  }
  final vSubscriptions = [
    for (final vItem in pItems)
      if (vItem.family == DueFamily.subscription &&
          !vItem.stopped &&
          (vItem.period ?? BillingPeriod.monthly) == BillingPeriod.monthly)
        vItem,
  ];
  final rUpdates = <SubscriptionUpdate>[];
  final rUnmatched = <String>[];
  for (final vEntry in vLatest.entries) {
    final vItem = vSubscriptions
        .where((pItem) => _matches(pItem, vEntry.key))
        .firstOrNull;
    if (vItem == null) {
      rUnmatched.add(vNames[vEntry.key]!);
      continue;
    }
    final vAmount = vEntry.value.amountCents!;
    if (vItem.amountCents != vAmount) {
      rUpdates.add(SubscriptionUpdate(item: vItem, amountCents: vAmount, since: vEntry.value.period));
    }
  }
  rUnmatched.sort();

  return ClasseurSubscriptionPlan(updates: rUpdates, unmatched: rUnmatched);
}

bool _matches(JalonItem pItem, String pIssuer) {
  for (final vText in [pItem.name, pItem.contact, pItem.reference]) {
    final vSimple = simpleName(vText);
    if (vSimple.length >= 2 && (vSimple.contains(pIssuer) || pIssuer.contains(vSimple))) {
      return true;
    }
  }

  return false;
}
