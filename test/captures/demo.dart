import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';

/// Jour fixe des captures : le 6 décembre 2026.
final demoNow = DateTime(2026, 12, 6, 10);

/// Éléments fictifs des captures : aucun nom ni montant réel.
List<JalonItem> demoItems() => [
  JalonItem(
    id: 'streaming',
    family: DueFamily.subscription,
    name: 'Streaming vidéo',
    amountCents: 1399,
    period: BillingPeriod.monthly,
    renewal: DateTime(2026, 12, 20),
    noticeDays: 10,
    history: [DoneEntry(date: DateTime(2026, 11, 20), costCents: 1299)],
    priceChanges: [
      PriceChange(date: DateTime(2026, 12, 1), fromCents: 1299, toCents: 1399),
    ],
  ),
  JalonItem(
    id: 'mobile',
    family: DueFamily.subscription,
    name: 'Forfait mobile',
    amountCents: 1299,
    period: BillingPeriod.monthly,
    renewal: DateTime(2026, 12, 12),
  ),
  JalonItem(
    id: 'assurance',
    family: DueFamily.subscription,
    name: 'Assurance habitation',
    amountCents: 38400,
    period: BillingPeriod.yearly,
    renewal: DateTime(2027, 2, 15),
    noticeDays: 60,
  ),
  JalonItem(
    id: 'ancien',
    family: DueFamily.subscription,
    name: 'Abonnement de sport',
    amountCents: 2990,
    period: BillingPeriod.monthly,
    renewal: DateTime(2026, 9, 5),
    stopped: true,
  ),
  JalonItem(
    id: 'chaudiere',
    family: DueFamily.upkeep,
    name: 'Chaudière',
    everyMonths: 12,
    history: [DoneEntry(date: DateTime(2025, 12, 14), costCents: 12000)],
  ),
  JalonItem(
    id: 'vidange',
    family: DueFamily.upkeep,
    name: 'Vidange',
    everyMonths: 12,
    everyKm: 15000,
    history: [DoneEntry(date: DateTime(2026, 3, 2), costCents: 8900, km: 62000)],
    odometerKm: 76500,
    odometerOn: DateTime(2026, 12, 1),
  ),
  JalonItem(
    id: 'lave-linge',
    family: DueFamily.warranty,
    name: 'Lave-linge',
    purchased: DateTime(2025, 1, 10),
    warrantyMonths: 24,
  ),
];
