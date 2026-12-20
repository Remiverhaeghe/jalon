/// Bail d'un logement loué : locataire, loyer et provisions de charges du mois, dépôt de garantie,
/// indice de référence des loyers (IRL) de la dernière révision. De là : la quittance d'un mois, la
/// révision du loyer à la date anniversaire, la régularisation des charges de l'année et la date
/// limite de restitution du dépôt.
///
/// Révision : nouveau loyer = loyer × IRL du même trimestre de l'année / IRL de la dernière
/// révision (loi du 6 juillet 1989, art. 17-1). L'indice se lit sur le site de l'Insee ; Jalon ne le
/// devine pas. Dépôt : à rendre dans un mois après la remise des clés quand l'état des lieux de
/// sortie est conforme à celui d'entrée, deux mois sinon (art. 22).
library;

import 'agenda.dart';
import 'due.dart';
import 'item.dart';
import 'rental.dart';

/// Le bailleur, tel qu'il figure sur les quittances.
class Landlord {
  const Landlord({this.name = '', this.address = ''});

  final String name;
  final String address;

  bool get isEmpty => name.trim().isEmpty;

  Map<String, Object?> toJson() => {'name': name, 'address': address};

  static Landlord fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return const Landlord();
    }
    final vName = pJson['name'];
    final vAddress = pJson['address'];

    return Landlord(
      name: vName is String ? vName : '',
      address: vAddress is String ? vAddress : '',
    );
  }
}

class RentalLease {
  const RentalLease({
    required this.unitId,
    required this.tenant,
    required this.start,
    required this.rentCents,
    this.address = '',
    this.chargesCents = 0,
    this.depositCents = 0,
    this.irl,
    this.end,
    this.tenantInsuranceUntil,
  });

  final String unitId;
  final String tenant;

  /// Adresse du logement, pour la quittance.
  final String address;
  final DateTime start;

  /// Fin du bail (remise des clés) ; null tant que le locataire est là.
  final DateTime? end;

  /// Loyer du mois, charges non comprises.
  final int rentCents;

  /// Provisions pour charges du mois.
  final int chargesCents;
  final int depositCents;

  /// IRL de la dernière révision (ou du bail) ; null sans révision prévue.
  final double? irl;

  /// Attestation d'assurance du locataire valable jusqu'à cette date.
  final DateTime? tenantInsuranceUntil;

  int get totalCents => rentCents + chargesCents;

  RentalLease copyWith({int? rentCents, double? irl, DateTime? end, bool clearEnd = false}) =>
      RentalLease(
        unitId: unitId,
        tenant: tenant,
        address: address,
        start: start,
        end: clearEnd ? null : end ?? this.end,
        rentCents: rentCents ?? this.rentCents,
        chargesCents: chargesCents,
        depositCents: depositCents,
        irl: irl ?? this.irl,
        tenantInsuranceUntil: tenantInsuranceUntil,
      );

  Map<String, Object?> toJson() => {
    'unit': unitId,
    'tenant': tenant,
    if (address.isNotEmpty) 'address': address,
    'start': dateToJson(start),
    if (end != null) 'end': dateToJson(end!),
    'rent': rentCents,
    if (chargesCents != 0) 'charges': chargesCents,
    if (depositCents != 0) 'deposit': depositCents,
    if (irl != null) 'irl': irl,
    if (tenantInsuranceUntil != null) 'insurance': dateToJson(tenantInsuranceUntil!),
  };

  static RentalLease? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vUnit = pJson['unit'];
    final vTenant = pJson['tenant'];
    final vStart = dateFromJson(pJson['start']);
    final vRent = pJson['rent'];
    final vAddress = pJson['address'];
    final vCharges = pJson['charges'];
    final vDeposit = pJson['deposit'];
    final vIrl = pJson['irl'];
    if (vUnit is! String || vTenant is! String || vStart == null || vRent is! int) {
      return null;
    }

    return RentalLease(
      unitId: vUnit,
      tenant: vTenant,
      address: vAddress is String ? vAddress : '',
      start: vStart,
      end: dateFromJson(pJson['end']),
      rentCents: vRent,
      chargesCents: vCharges is int ? vCharges : 0,
      depositCents: vDeposit is int ? vDeposit : 0,
      irl: vIrl is num ? vIrl.toDouble() : null,
      tenantInsuranceUntil: dateFromJson(pJson['insurance']),
    );
  }
}

/// Loyer révisé d'après le nouvel IRL, arrondi au centime ; le loyer reste le même si l'indice de
/// départ manque ou si l'indice baisse et qu'on choisit de ne pas le suivre.
int revisedRent(int pRentCents, double? pOldIrl, double pNewIrl) =>
    pOldIrl == null || pOldIrl <= 0 ? pRentCents : (pRentCents * pNewIrl / pOldIrl).round();

/// Prochaine date anniversaire du bail à partir de [pNow] (aujourd'hui compris).
DateTime nextAnniversary(RentalLease pLease, DateTime pNow) {
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);
  var rYears = 1;
  while (addMonths(pLease.start, 12 * rYears).isBefore(vToday)) {
    rYears++;
  }

  return addMonths(pLease.start, 12 * rYears);
}

/// Mois de l'année [pYear] couverts par le bail, un mois commencé comptant pour un mois.
int leaseMonths(RentalLease pLease, int pYear) {
  var rMonths = 0;
  for (var vMonth = 1; vMonth <= 12; vMonth++) {
    final vFirst = DateTime(pYear, vMonth);
    final vLast = DateTime(pYear, vMonth + 1, 0);
    final vEnd = pLease.end;
    if (!pLease.start.isAfter(vLast) && (vEnd == null || !vEnd.isBefore(vFirst))) {
      rMonths++;
    }
  }

  return rMonths;
}

/// Régularisation des charges d'une année : provisions versées par le locataire contre charges
/// récupérables payées ; [balance] positif = le locataire doit ce montant, négatif = à lui rendre.
({int provisions, int actual, int balance}) chargesRegularization(
  RentalData pData,
  RentalLease pLease,
  int pYear,
) {
  final vProvisions = pLease.chargesCents * leaseMonths(pLease, pYear);
  final vActual = pData
      .expensesOf(pLease.unitId, pYear)
      .where((pExpense) => pExpense.kind == RentalExpenseKind.recoverable)
      .fold(0, (pSum, pExpense) => pSum + pExpense.amountCents);

  return (provisions: vProvisions, actual: vActual, balance: vActual - vProvisions);
}

/// Rappel annuel de la révision du loyer : un entretien tous les 12 mois dont le dernier passage est
/// placé un an avant la prochaine date anniversaire du bail, pour que l'échéance tombe dessus ;
/// prévenu 30 et 7 jours avant. Marquer « fait » après la révision le recale sur l'année suivante.
JalonItem leaseRevisionReminder({
  required String pId,
  required String pName,
  required String pNote,
  required RentalLease pLease,
  required DateTime pNow,
}) {
  final vNext = nextAnniversary(pLease, pNow);
  final vPrevious = addMonths(vNext, -12);

  return JalonItem(
    id: pId,
    family: DueFamily.upkeep,
    name: pName,
    note: pNote,
    everyMonths: 12,
    remindDays: const [30, 7],
    history: [DoneEntry(date: vPrevious)],
  );
}

/// Date limite de restitution du dépôt : un mois après la fin du bail si l'état des lieux de sortie
/// est conforme, deux mois sinon ; null tant que le bail court.
DateTime? depositDeadline(RentalLease pLease, {required bool pConforming}) {
  final vEnd = pLease.end;

  return vEnd == null ? null : addMonths(vEnd, pConforming ? 1 : 2);
}

/// L'attestation d'assurance du locataire est à redemander : absente ou expirée à [pNow].
bool insuranceDue(RentalLease pLease, DateTime pNow) {
  final vUntil = pLease.tenantInsuranceUntil;

  return vUntil == null || vUntil.isBefore(DateTime(pNow.year, pNow.month, pNow.day));
}

/// Bail en cours d'un logement à [pNow] : le dernier commencé, sans fin passée ; null sinon.
RentalLease? currentLease(List<RentalLease> pLeases, String pUnitId, DateTime pNow) {
  RentalLease? rLease;
  for (final vLease in pLeases.where((pLease) => pLease.unitId == pUnitId)) {
    final vEnd = vLease.end;
    final vOngoing = !vLease.start.isAfter(pNow) && (vEnd == null || !vEnd.isBefore(pNow));
    if (vOngoing && (rLease == null || vLease.start.isAfter(rLease.start))) {
      rLease = vLease;
    }
  }

  return rLease;
}
