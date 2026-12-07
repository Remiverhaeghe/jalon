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

/// Un abonnement, un contrat, un entretien ou une garantie. Les champs propres à une famille
/// restent vides pour les autres.
class JalonItem {
  const JalonItem({
    required this.id,
    required this.family,
    required this.name,
    this.note = '',
    this.stopped = false,
    this.remindDays = defaultRemindDays,
    this.amountCents,
    this.period,
    this.renewal,
    this.noticeDays,
  });

  /// Rappels de départ : 14 jours et 3 jours avant l'échéance.
  static const defaultRemindDays = [14, 3];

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

  JalonItem copyWith({bool? stopped}) => JalonItem(
    id: id,
    family: family,
    name: name,
    note: note,
    stopped: stopped ?? this.stopped,
    remindDays: remindDays,
    amountCents: amountCents,
    period: period,
    renewal: renewal,
    noticeDays: noticeDays,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'family': family.name,
    'name': name,
    if (note.isNotEmpty) 'note': note,
    if (stopped) 'stopped': true,
    'remind': remindDays,
    if (amountCents != null) 'amount': amountCents,
    if (period != null) 'period': period!.name,
    if (renewal != null) 'renewal': dateToJson(renewal!),
    if (noticeDays != null) 'notice': noticeDays,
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

    return JalonItem(
      id: vId,
      family: vFamily,
      name: vName,
      note: vNote is String ? vNote : '',
      stopped: pJson['stopped'] == true,
      remindDays: vRemind is List ? vRemind.whereType<int>().toList() : defaultRemindDays,
      amountCents: vAmount is int ? vAmount : null,
      period: _byName(BillingPeriod.values, pJson['period']),
      renewal: dateFromJson(pJson['renewal']),
      noticeDays: vNotice is int ? vNotice : null,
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
