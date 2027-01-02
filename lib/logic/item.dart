import 'due.dart';

/// Périodicité du paiement d'un abonnement.
enum BillingPeriod {
  monthly(1),
  quarterly(3),
  yearly(12);

  const BillingPeriod(this.months);

  /// Nombre de mois entre deux paiements.
  final int months;
}

/// Un passage d'entretien fait : sa date, ce qu'il a coûté et le kilométrage relevé, quand on les
/// a notés.
class DoneEntry {
  const DoneEntry({required this.date, this.costCents, this.km});

  final DateTime date;
  final int? costCents;
  final int? km;

  Map<String, Object?> toJson() => {
    'date': dateToJson(date),
    if (costCents != null) 'cost': costCents,
    if (km != null) 'km': km,
  };

  static DoneEntry? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vDate = dateFromJson(pJson['date']);
    if (vDate == null) {
      return null;
    }
    final vCost = pJson['cost'];
    final vKm = pJson['km'];

    return DoneEntry(
      date: vDate,
      costCents: vCost is int ? vCost : null,
      km: vKm is int ? vKm : null,
    );
  }
}

/// Un changement de prix d'un abonnement : le jour, l'ancien et le nouveau montant d'un paiement.
class PriceChange {
  const PriceChange({required this.date, required this.fromCents, required this.toCents});

  final DateTime date;
  final int fromCents;
  final int toCents;

  /// Écart d'un paiement : positif pour une hausse, négatif pour une baisse.
  int get deltaCents => toCents - fromCents;

  Map<String, Object?> toJson() => {'date': dateToJson(date), 'from': fromCents, 'to': toCents};

  static PriceChange? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vDate = dateFromJson(pJson['date']);
    final vFrom = pJson['from'];
    final vTo = pJson['to'];
    if (vDate == null || vFrom is! int || vTo is! int) {
      return null;
    }

    return PriceChange(date: vDate, fromCents: vFrom, toCents: vTo);
  }
}

/// Ce qui a changé sur un élément, pour le journal de sa fiche.
enum ItemChangeKind {
  name,
  amount,
  period,
  renewal,
  notice,
  everyMonths,
  everyKm,
  stopped,
  paused,
  done,
}

/// Une modification d'un élément : le jour, ce qui a changé, l'ancienne et la nouvelle valeur en
/// texte brut (centimes, date `AAAA-MM-JJ`, nombre, nom d'une période, `true` ou `false`) ; une
/// valeur vide est null.
class ItemChange {
  const ItemChange({required this.date, required this.kind, this.from, this.to});

  final DateTime date;
  final ItemChangeKind kind;
  final String? from;
  final String? to;

  Map<String, Object?> toJson() => {
    'date': dateToJson(date),
    'kind': kind.name,
    if (from != null) 'from': from,
    if (to != null) 'to': to,
  };

  static ItemChange? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vDate = dateFromJson(pJson['date']);
    final vKind = _byName(ItemChangeKind.values, pJson['kind']);
    if (vDate == null || vKind == null) {
      return null;
    }
    final vFrom = pJson['from'];
    final vTo = pJson['to'];

    return ItemChange(
      date: vDate,
      kind: vKind,
      from: vFrom is String ? vFrom : null,
      to: vTo is String ? vTo : null,
    );
  }
}

/// Un abonnement, un contrat, un entretien ou une garantie. Les champs propres à une famille
/// restent vides pour les autres.
class JalonItem {
  const JalonItem({
    required this.id,
    required this.family,
    required this.name,
    this.note = '',
    this.group = '',
    this.stopped = false,
    this.remindDays = defaultRemindDays,
    this.amountCents,
    this.period,
    this.renewal,
    this.noticeDays,
    this.everyMonths,
    this.everyKm,
    this.history = const [],
    this.purchased,
    this.warrantyMonths,
    this.lifeYears,
    this.pausedUntil,
    this.snoozedUntil,
    this.remindHour,
    this.proof,
    this.odometerKm,
    this.odometerOn,
    this.priceChanges = const [],
    this.reference = '',
    this.contact = '',
    this.supplies = '',
    this.ownerId = '',
    this.promoUntil,
    this.promoNextCents,
    this.changes = const [],
    this.updatedAt,
  });

  /// Rappels de départ : 14 jours et 3 jours avant l'échéance.
  static const defaultRemindDays = [14, 3];

  /// Rappels de départ d'une garantie, qu'on veut voir venir plus tôt : 30 et 7 jours.
  static const warrantyRemindDays = [30, 7];

  /// Rappels de départ selon la famille.
  static List<int> remindDaysFor(DueFamily pFamily) =>
      pFamily == DueFamily.warranty ? warrantyRemindDays : defaultRemindDays;

  final String id;
  final DueFamily family;
  final String name;
  final String note;

  /// Abonnement résilié ou suspendu : plus d'échéance, plus de rappel, plus dans les totaux.
  final bool stopped;

  /// Combien de jours avant l'échéance prévenir.
  final List<int> remindDays;

  /// Abonnement : montant d'un paiement, en centimes.
  final int? amountCents;

  /// Abonnement : rythme des paiements.
  final BillingPeriod? period;

  /// Abonnement : date d'un renouvellement connu, ancre des suivants.
  final DateTime? renewal;

  /// Abonnement : nombre de jours de préavis avant le renouvellement.
  final int? noticeDays;

  /// Entretien : nombre de mois entre deux passages.
  final int? everyMonths;

  /// Entretien : kilomètres entre deux passages, quand le rythme se compte aussi en route.
  final int? everyKm;

  /// Entretien : passages faits, du plus ancien au plus récent.
  final List<DoneEntry> history;

  /// Garantie : jour de l'achat.
  final DateTime? purchased;

  /// Garantie : durée en mois à partir de l'achat.
  final int? warrantyMonths;

  /// Durée de vie attendue d'un équipement, en années depuis l'achat.
  final int? lifeYears;

  /// Abonnement suspendu : jour de reprise des paiements, qui ne comptent pas d'ici là.
  final DateTime? pausedUntil;

  /// Les rappels de cet élément sont reportés jusqu'à ce jour (compris) : l'échéance, elle, ne
  /// bouge pas.
  final DateTime? snoozedUntil;

  /// Heure du rappel propre à cet élément ; nul : l'heure commune des réglages.
  final int? remindHour;

  /// Facture ou notice : nom du fichier photo rangé sur le téléphone.
  final String? proof;

  /// Entretien : dernier kilométrage relevé au compteur, et le jour du relevé.
  final int? odometerKm;
  final DateTime? odometerOn;

  /// Abonnement : changements de prix notés, du plus ancien au plus récent.
  final List<PriceChange> priceChanges;

  /// Contrat : numéro de contrat ou de client, pour le retrouver au téléphone ; vide sans numéro.
  final String reference;

  /// Contrat : interlocuteur ou service à joindre (nom, téléphone, adresse mail) ; vide sans contact.
  final String contact;

  /// Entretien : fournitures à avoir pour le passage (filtre, ampoule, produit), une par ligne ; vide
  /// sans fourniture.
  final String supplies;

  /// Profil à qui appartient l'élément (moi, un proche) ; vide pour « moi », ce qui rattache sans
  /// migration tout ce qui existait avant les profils.
  final String ownerId;

  /// Abonnement en promotion : dernier jour du tarif actuel, après lequel le prix passe à
  /// [promoNextCents].
  final DateTime? promoUntil;

  /// Abonnement en promotion : montant d'un paiement une fois la promotion finie, en centimes.
  final int? promoNextCents;

  /// Regroupement libre (une voiture, la maison) pour chiffrer ce que coûte chacun ; vide sans groupe.
  final String group;

  /// Journal des modifications, les plus anciennes d'abord ; tenu par `withChanges`.
  final List<ItemChange> changes;

  /// Dernier enregistrement, à la minute près ; sert à la synchronisation (le plus récent gagne).
  final DateTime? updatedAt;

  /// Vrai quand l'abonnement est suspendu à la date [pNow].
  bool isPaused(DateTime pNow) {
    final vUntil = pausedUntil;

    return vUntil != null && daysUntil(vUntil, pNow) > 0;
  }

  /// Vrai quand les rappels sont reportés à la date [pNow] : le report va jusqu'au jour choisi,
  /// ce jour-là compris.
  bool isSnoozed(DateTime pNow) {
    final vUntil = snoozedUntil;

    return vUntil != null && daysUntil(vUntil, pNow) >= 0;
  }

  /// Entretien : dernier passage, d'après l'historique.
  DateTime? get lastDone => history.isEmpty ? null : history.last.date;

  /// Entretien : dernier kilométrage relevé.
  int? get lastKm {
    for (final vEntry in history.reversed) {
      if (vEntry.km != null) {
        return vEntry.km;
      }
    }

    return null;
  }

  JalonItem copyWith({
    bool? stopped,
    List<DoneEntry>? history,
    DateTime? pausedUntil,
    bool clearPause = false,
    DateTime? snoozedUntil,
    bool clearSnooze = false,
    String? proof,
    bool clearProof = false,
    int? odometerKm,
    DateTime? odometerOn,
    int? amountCents,
    BillingPeriod? period,
    DateTime? renewal,
    int? noticeDays,
    List<PriceChange>? priceChanges,
    DateTime? purchased,
    String? note,
    String? reference,
    DateTime? promoUntil,
    int? promoNextCents,
    bool clearPromo = false,
    List<ItemChange>? changes,
    DateTime? updatedAt,
    String? ownerId,
  }) => JalonItem(
    id: id,
    family: family,
    name: name,
    note: note ?? this.note,
    stopped: stopped ?? this.stopped,
    remindDays: remindDays,
    amountCents: amountCents ?? this.amountCents,
    period: period ?? this.period,
    renewal: renewal ?? this.renewal,
    noticeDays: noticeDays ?? this.noticeDays,
    everyMonths: everyMonths,
    everyKm: everyKm,
    history: history ?? this.history,
    purchased: purchased ?? this.purchased,
    warrantyMonths: warrantyMonths,
    lifeYears: lifeYears,
    pausedUntil: clearPause ? null : (pausedUntil ?? this.pausedUntil),
    snoozedUntil: clearSnooze ? null : (snoozedUntil ?? this.snoozedUntil),
    remindHour: remindHour,
    proof: clearProof ? null : (proof ?? this.proof),
    odometerKm: odometerKm ?? this.odometerKm,
    odometerOn: odometerOn ?? this.odometerOn,
    priceChanges: priceChanges ?? this.priceChanges,
    group: group,
    reference: reference ?? this.reference,
    contact: contact,
    supplies: supplies,
    ownerId: ownerId ?? this.ownerId,
    promoUntil: clearPromo ? null : (promoUntil ?? this.promoUntil),
    promoNextCents: clearPromo ? null : (promoNextCents ?? this.promoNextCents),
    changes: changes ?? this.changes,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'family': family.name,
    'name': name,
    if (note.isNotEmpty) 'note': note,
    if (group.isNotEmpty) 'group': group,
    if (reference.isNotEmpty) 'reference': reference,
    if (contact.isNotEmpty) 'contact': contact,
    if (supplies.isNotEmpty) 'supplies': supplies,
    if (ownerId.isNotEmpty) 'owner': ownerId,
    if (stopped) 'stopped': true,
    'remind': remindDays,
    if (amountCents != null) 'amount': amountCents,
    if (period != null) 'period': period!.name,
    if (renewal != null) 'renewal': dateToJson(renewal!),
    if (noticeDays != null) 'notice': noticeDays,
    if (everyMonths != null) 'everyMonths': everyMonths,
    if (everyKm != null) 'everyKm': everyKm,
    if (history.isNotEmpty) 'history': [for (final vEntry in history) vEntry.toJson()],
    if (purchased != null) 'purchased': dateToJson(purchased!),
    if (warrantyMonths != null) 'warrantyMonths': warrantyMonths,
    if (lifeYears != null) 'lifeYears': lifeYears,
    if (pausedUntil != null) 'pausedUntil': dateToJson(pausedUntil!),
    if (snoozedUntil != null) 'snoozedUntil': dateToJson(snoozedUntil!),
    if (remindHour != null) 'remindHour': remindHour,
    if (proof != null) 'proof': proof,
    if (odometerKm != null) 'odometerKm': odometerKm,
    if (odometerOn != null) 'odometerOn': dateToJson(odometerOn!),
    if (promoUntil != null) 'promoUntil': dateToJson(promoUntil!),
    if (promoNextCents != null) 'promoNext': promoNextCents,
    if (priceChanges.isNotEmpty)
      'priceChanges': [for (final vChange in priceChanges) vChange.toJson()],
    if (updatedAt != null) 'updated': updatedAt!.toUtc().toIso8601String(),
    if (changes.isNotEmpty) 'changes': [for (final vChange in changes) vChange.toJson()],
  };

  /// Relit un élément rangé par [toJson] ; null quand l'entrée est inutilisable.
  static JalonItem? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vName = pJson['name'];
    final vFamily = _byName(DueFamily.values, pJson['family']);
    if (vId is! String || vName is! String || vFamily == null) {
      return null;
    }
    final vRemind = pJson['remind'];
    final vNote = pJson['note'];
    final vAmount = pJson['amount'];
    final vNotice = pJson['notice'];
    final vEveryMonths = pJson['everyMonths'];
    final vEveryKm = pJson['everyKm'];
    final vHistory = pJson['history'];
    final vWarranty = pJson['warrantyMonths'];
    final vLife = pJson['lifeYears'];
    final vProof = pJson['proof'];
    final vOdometer = pJson['odometerKm'];
    final vChanges = pJson['priceChanges'];
    final vPromoNext = pJson['promoNext'];
    final vJournal = pJson['changes'];

    return JalonItem(
      id: vId,
      family: vFamily,
      name: vName,
      note: vNote is String ? vNote : '',
      group: pJson['group'] is String ? (pJson['group']! as String) : '',
      reference: pJson['reference'] is String ? (pJson['reference']! as String) : '',
      contact: pJson['contact'] is String ? (pJson['contact']! as String) : '',
      supplies: pJson['supplies'] is String ? (pJson['supplies']! as String) : '',
      ownerId: pJson['owner'] is String ? (pJson['owner']! as String) : '',
      stopped: pJson['stopped'] == true,
      remindDays: vRemind is List ? vRemind.whereType<int>().toList() : defaultRemindDays,
      amountCents: vAmount is int ? vAmount : null,
      period: _byName(BillingPeriod.values, pJson['period']),
      renewal: dateFromJson(pJson['renewal']),
      noticeDays: vNotice is int ? vNotice : null,
      everyMonths: vEveryMonths is int ? vEveryMonths : null,
      everyKm: vEveryKm is int ? vEveryKm : null,
      history: vHistory is List
          ? vHistory.map(DoneEntry.fromJson).whereType<DoneEntry>().toList()
          : const [],
      purchased: dateFromJson(pJson['purchased']),
      warrantyMonths: vWarranty is int ? vWarranty : null,
      lifeYears: vLife is int && vLife > 0 ? vLife : null,
      pausedUntil: dateFromJson(pJson['pausedUntil']),
      snoozedUntil: dateFromJson(pJson['snoozedUntil']),
      remindHour:
          pJson['remindHour'] is int &&
              (pJson['remindHour'] as int) >= 0 &&
              (pJson['remindHour'] as int) < 24
          ? pJson['remindHour'] as int
          : null,
      proof: vProof is String && vProof.isNotEmpty ? vProof : null,
      odometerKm: vOdometer is int ? vOdometer : null,
      odometerOn: dateFromJson(pJson['odometerOn']),
      priceChanges: vChanges is List
          ? vChanges.map(PriceChange.fromJson).whereType<PriceChange>().toList()
          : const [],
      promoUntil: dateFromJson(pJson['promoUntil']),
      promoNextCents: vPromoNext is int ? vPromoNext : null,
      updatedAt: pJson['updated'] is String ? DateTime.tryParse(pJson['updated']! as String) : null,
      changes: vJournal is List
          ? vJournal.map(ItemChange.fromJson).whereType<ItemChange>().toList()
          : const [],
    );
  }
}

/// Date sans heure, au format `2026-12-06`.
String dateToJson(DateTime pDate) {
  final vYear = pDate.year.toString().padLeft(4, '0');
  final vMonth = pDate.month.toString().padLeft(2, '0');
  final vDay = pDate.day.toString().padLeft(2, '0');

  return '$vYear-$vMonth-$vDay';
}

/// Relit une date écrite par [dateToJson] ; null quand le texte n'en est pas une.
DateTime? dateFromJson(Object? pValue) {
  if (pValue is! String) {
    return null;
  }
  final vMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(pValue);
  if (vMatch == null) {
    return null;
  }

  return DateTime(int.parse(vMatch[1]!), int.parse(vMatch[2]!), int.parse(vMatch[3]!));
}

T? _byName<T extends Enum>(List<T> pValues, Object? pName) {
  for (final vValue in pValues) {
    if (vValue.name == pName) {
      return vValue;
    }
  }

  return null;
}

/// Lit des jours de rappel saisis (« 14, 3 », « 30 7 1 ») : entiers de 0 à 365, sans doublon, du plus
/// lointain au plus proche. Null quand la saisie est vide ou invalide.
List<int>? parseRemindDays(String pText) {
  final vParts = pText.split(RegExp(r'[\s,;]+')).where((pPart) => pPart.isNotEmpty).toList();
  if (vParts.isEmpty) {
    return null;
  }
  final rDays = <int>{};
  for (final vPart in vParts) {
    final vDays = int.tryParse(vPart);
    if (vDays == null || vDays < 0 || vDays > 365) {
      return null;
    }
    rDays.add(vDays);
  }

  return rDays.toList()..sort((pA, pB) => pB.compareTo(pA));
}
