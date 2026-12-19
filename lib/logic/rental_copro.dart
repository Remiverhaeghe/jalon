/// Copropriété d'un logement loué : appels de fonds du syndic et assemblées générales. Un appel
/// payé devient une charge de copropriété de l'année (ligne 229 de la déclaration) ; l'assemblée
/// garde sa date et ses décisions pour ne pas les retrouver trop tard.
library;

import 'due.dart' show daysUntil;
import 'item.dart';

/// Un appel de fonds du syndic : montant, date d'exigibilité, payé ou non.
class CoproCall {
  const CoproCall({
    required this.id,
    required this.unitId,
    required this.dueOn,
    required this.amountCents,
    this.label = '',
    this.paidOn,
  });

  final String id;
  final String unitId;
  final DateTime dueOn;
  final int amountCents;
  final String label;
  final DateTime? paidOn;

  bool get isPaid => paidOn != null;

  /// Vrai quand l'appel n'est pas payé et que sa date est passée (ou est aujourd'hui).
  bool isLate(DateTime pNow) => !isPaid && daysUntil(dueOn, pNow) <= 0;

  /// Identifiant de la charge de copropriété créée quand l'appel est payé.
  String get expenseId => 'copro-$id';

  CoproCall copyWith({DateTime? paidOn, bool clearPaid = false}) => CoproCall(
    id: id,
    unitId: unitId,
    dueOn: dueOn,
    amountCents: amountCents,
    label: label,
    paidOn: clearPaid ? null : (paidOn ?? this.paidOn),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'unit': unitId,
    'due': dateToJson(dueOn),
    'amount': amountCents,
    if (label.isNotEmpty) 'label': label,
    if (paidOn != null) 'paid': dateToJson(paidOn!),
  };

  static CoproCall? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vUnit = pJson['unit'];
    final vDue = dateFromJson(pJson['due']);
    final vAmount = pJson['amount'];
    final vLabel = pJson['label'];
    if (vId is! String || vUnit is! String || vDue == null || vAmount is! int) {
      return null;
    }

    return CoproCall(
      id: vId,
      unitId: vUnit,
      dueOn: vDue,
      amountCents: vAmount,
      label: vLabel is String ? vLabel : '',
      paidOn: dateFromJson(pJson['paid']),
    );
  }
}

/// Une assemblée générale de copropriété : sa date et ce qui s'y décide.
class CoproMeeting {
  const CoproMeeting({
    required this.id,
    required this.unitId,
    required this.date,
    this.note = '',
  });

  final String id;
  final String unitId;
  final DateTime date;
  final String note;

  Map<String, Object?> toJson() => {
    'id': id,
    'unit': unitId,
    'date': dateToJson(date),
    if (note.isNotEmpty) 'note': note,
  };

  static CoproMeeting? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vUnit = pJson['unit'];
    final vDate = dateFromJson(pJson['date']);
    final vNote = pJson['note'];
    if (vId is! String || vUnit is! String || vDate == null) {
      return null;
    }

    return CoproMeeting(id: vId, unitId: vUnit, date: vDate, note: vNote is String ? vNote : '');
  }
}

/// Prochaine assemblée à venir (aujourd'hui compris) ; null quand aucune n'est prévue.
CoproMeeting? nextMeeting(Iterable<CoproMeeting> pMeetings, DateTime pNow) {
  CoproMeeting? rBest;
  for (final vOne in pMeetings) {
    if (daysUntil(vOne.date, pNow) < 0) {
      continue;
    }
    if (rBest == null || vOne.date.isBefore(rBest.date)) {
      rBest = vOne;
    }
  }

  return rBest;
}

/// Total des appels de fonds d'une année (par date d'exigibilité), payés ou non.
int coproYearTotal(Iterable<CoproCall> pCalls, int pYear) =>
    pCalls.where((pCall) => pCall.dueOn.year == pYear).fold(0, (pSum, pCall) => pSum + pCall.amountCents);
