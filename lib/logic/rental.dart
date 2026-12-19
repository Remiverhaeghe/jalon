/// Logements loués : chaque logement (vide ou meublé), ses loyers de l'année et ses dépenses
/// payées, rangées par nature pour savoir ce qui se déduit des revenus.
library;

import 'item.dart';
import 'rental_copro.dart';
import 'rental_inspection.dart';
import 'rental_lease.dart';
import 'rental_payments.dart';

/// Location vide (revenus fonciers, déclaration 2044) ou meublée (BIC, LMNP).
enum RentalKind {
  unfurnished,
  furnished;

  static RentalKind? fromName(Object? pName) =>
      values.where((pKind) => pKind.name == pName).firstOrNull;
}

/// Nature d'une dépense : elle décide de la ligne de la 2044 et de ce qui se déduit.
enum RentalExpenseKind {
  /// Entretien et réparation : remettre en état sans changer la consistance (toiture, électricité).
  repair,

  /// Amélioration : un confort nouveau sans toucher au gros œuvre (chauffage, salle d'eau, cuisine).
  improvement,

  /// Rénovation énergétique qui fait passer le logement de E, F ou G à A, B, C ou D (DPE avant et
  /// après à garder) : déficit imputable jusqu'à 21 400 € au lieu de 10 700 €.
  energyRenovation,

  /// Construction, reconstruction, agrandissement : jamais déductible.
  enlargement,

  /// Réparation ou entretien à la charge du locataire : pas déductible, même non remboursé.
  tenantCharge,

  /// Assurance du propriétaire (ligne 223).
  insurance,

  /// Taxe foncière et taxes annexes (ligne 227).
  propertyTax,

  /// Frais d'administration et de gestion : agence, syndic, comptable (ligne 221).
  management,

  /// Provisions pour charges de copropriété (ligne 229).
  coproProvision,

  /// Intérêts d'emprunt (ligne 250).
  loanInterest,

  /// Charges récupérables payées pour le locataire (eau, ordures ménagères, parties communes) :
  /// remboursées par ses provisions, ni déductibles ni imposables ; elles servent à la
  /// régularisation annuelle des charges.
  recoverable;

  static RentalExpenseKind? fromName(Object? pName) =>
      values.where((pKind) => pKind.name == pName).firstOrNull;

  /// Travaux, par opposition aux charges courantes.
  bool get isWork =>
      this == repair ||
      this == improvement ||
      this == energyRenovation ||
      this == enlargement ||
      this == tenantCharge;
}

class RentalUnit {
  const RentalUnit({
    required this.id,
    required this.name,
    this.kind = RentalKind.unfurnished,
    this.priceCents = 0,
  });

  final String id;
  final String name;
  final RentalKind kind;

  /// Prix de revient du logement (achat, frais de notaire et d'agence, gros travaux) pour le
  /// rendement ; 0 quand il n'est pas saisi.
  final int priceCents;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    if (priceCents > 0) 'price': priceCents,
  };

  static RentalUnit? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vName = pJson['name'];
    if (vId is! String || vName is! String) {
      return null;
    }

    final vPrice = pJson['price'];

    return RentalUnit(
      id: vId,
      name: vName,
      kind: RentalKind.fromName(pJson['kind']) ?? RentalKind.unfurnished,
      priceCents: vPrice is int ? vPrice : 0,
    );
  }
}

/// Une dépense payée pour un logement : c'est la date du paiement qui décide de l'année.
class RentalExpense {
  const RentalExpense({
    required this.id,
    required this.unitId,
    required this.kind,
    required this.amountCents,
    required this.paidOn,
    this.label = '',
    this.proof,
  });

  final String id;
  final String unitId;
  final RentalExpenseKind kind;
  final int amountCents;
  final DateTime paidOn;
  final String label;

  /// Facture jointe : nom du fichier chiffré dans les pièces jointes de l'appli.
  final String? proof;

  Map<String, Object?> toJson() => {
    'id': id,
    'unit': unitId,
    'kind': kind.name,
    'amount': amountCents,
    'paid': dateToJson(paidOn),
    if (label.isNotEmpty) 'label': label,
    if (proof != null) 'proof': proof,
  };

  static RentalExpense? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vUnit = pJson['unit'];
    final vKind = RentalExpenseKind.fromName(pJson['kind']);
    final vAmount = pJson['amount'];
    final vPaid = dateFromJson(pJson['paid']);
    final vLabel = pJson['label'];
    final vProof = pJson['proof'];
    if (vId is! String || vUnit is! String || vKind == null || vAmount is! int || vPaid == null) {
      return null;
    }

    return RentalExpense(
      id: vId,
      unitId: vUnit,
      kind: vKind,
      amountCents: vAmount,
      paidOn: vPaid,
      label: vLabel is String ? vLabel : '',
      proof: vProof is String && vProof.isNotEmpty ? vProof : null,
    );
  }
}

/// Loyers encaissés pour un logement sur une année, charges non comprises.
class RentalRent {
  const RentalRent({required this.unitId, required this.year, required this.cents});

  final String unitId;
  final int year;
  final int cents;

  Map<String, Object?> toJson() => {'unit': unitId, 'year': year, 'cents': cents};

  static RentalRent? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vUnit = pJson['unit'];
    final vYear = pJson['year'];
    final vCents = pJson['cents'];
    if (vUnit is! String || vYear is! int || vCents is! int) {
      return null;
    }

    return RentalRent(unitId: vUnit, year: vYear, cents: vCents);
  }
}

class RentalData {
  const RentalData({
    this.units = const [],
    this.expenses = const [],
    this.rents = const [],
    this.leases = const [],
    this.landlord = const Landlord(),
    this.payments = const [],
    this.inspections = const [],
    this.coproCalls = const [],
    this.coproMeetings = const [],
  });

  final List<RentalUnit> units;
  final List<RentalExpense> expenses;
  final List<RentalRent> rents;

  /// Baux, en cours ou finis : un logement peut en avoir eu plusieurs.
  final List<RentalLease> leases;

  /// Le bailleur, pour les quittances.
  final Landlord landlord;

  /// Loyers reçus mois par mois.
  final List<RentPayment> payments;

  /// États des lieux d'entrée et de sortie.
  final List<RentalInspection> inspections;

  /// Appels de fonds du syndic et assemblées générales de copropriété.
  final List<CoproCall> coproCalls;
  final List<CoproMeeting> coproMeetings;

  /// Loyers d'un logement pour une année ; 0 quand rien n'est saisi.
  int rentOf(String pUnitId, int pYear) => rents
      .where((pRent) => pRent.unitId == pUnitId && pRent.year == pYear)
      .fold(0, (pSum, pRent) => pSum + pRent.cents);

  /// Dépenses d'un logement payées pendant l'année, de la plus ancienne à la plus récente.
  List<RentalExpense> expensesOf(String pUnitId, int pYear) =>
      expenses
          .where((pExpense) => pExpense.unitId == pUnitId && pExpense.paidOn.year == pYear)
          .toList()
        ..sort((pA, pB) => pA.paidOn.compareTo(pB.paidOn));

  /// Années où quelque chose est saisi, de la plus récente à la plus ancienne.
  List<int> get years => {
    for (final vRent in rents) vRent.year,
    for (final vExpense in expenses) vExpense.paidOn.year,
  }.toList()..sort((pA, pB) => pB.compareTo(pA));

  RentalData copyWith({
    List<RentalUnit>? units,
    List<RentalExpense>? expenses,
    List<RentalRent>? rents,
    List<RentalLease>? leases,
    Landlord? landlord,
    List<RentPayment>? payments,
    List<RentalInspection>? inspections,
    List<CoproCall>? coproCalls,
    List<CoproMeeting>? coproMeetings,
  }) => RentalData(
    units: units ?? this.units,
    expenses: expenses ?? this.expenses,
    rents: rents ?? this.rents,
    leases: leases ?? this.leases,
    landlord: landlord ?? this.landlord,
    payments: payments ?? this.payments,
    inspections: inspections ?? this.inspections,
    coproCalls: coproCalls ?? this.coproCalls,
    coproMeetings: coproMeetings ?? this.coproMeetings,
  );

  /// Note le loyer d'un mois reçu, ou l'efface ([pPayment] avec [pRemove]) ; les loyers de l'année
  /// du logement deviennent la somme des loyers reçus, pour la 2044.
  RentalData withPayment(RentPayment pPayment, {bool pRemove = false}) {
    final vPayments = [
      for (final vPay in payments)
        if (vPay.unitId != pPayment.unitId || vPay.month != pPayment.month) vPay,
      if (!pRemove) pPayment,
    ];
    final vYear = pPayment.month.year;

    return copyWith(
      payments: vPayments,
    ).withRent(pPayment.unitId, vYear, rentsReceived(vPayments, pPayment.unitId, vYear) ?? 0);
  }

  /// Ajoute ou remplace un bail, reconnu à son logement et à sa date d'entrée.
  RentalData withLease(RentalLease pLease) => copyWith(
    leases: [
      for (final vLease in leases)
        if (vLease.unitId != pLease.unitId || vLease.start != pLease.start) vLease,
      pLease,
    ],
  );

  RentalData withoutLease(RentalLease pLease) => copyWith(
    leases: [
      for (final vLease in leases)
        if (vLease.unitId != pLease.unitId || vLease.start != pLease.start) vLease,
    ],
  );

  /// Ajoute ou remplace un logement.
  RentalData withUnit(RentalUnit pUnit) => copyWith(
    units: [
      for (final vUnit in units)
        if (vUnit.id != pUnit.id) vUnit,
      pUnit,
    ],
  );

  /// Retire un logement avec ses loyers, ses dépenses et ses baux.
  RentalData withoutUnit(String pUnitId) => RentalData(
    landlord: landlord,
    coproCalls: [
      for (final vCall in coproCalls)
        if (vCall.unitId != pUnitId) vCall,
    ],
    coproMeetings: [
      for (final vOne in coproMeetings)
        if (vOne.unitId != pUnitId) vOne,
    ],
    inspections: [
      for (final vOne in inspections)
        if (vOne.unitId != pUnitId) vOne,
    ],
    payments: [
      for (final vPay in payments)
        if (vPay.unitId != pUnitId) vPay,
    ],
    leases: [
      for (final vLease in leases)
        if (vLease.unitId != pUnitId) vLease,
    ],
    units: [
      for (final vUnit in units)
        if (vUnit.id != pUnitId) vUnit,
    ],
    expenses: [
      for (final vExpense in expenses)
        if (vExpense.unitId != pUnitId) vExpense,
    ],
    rents: [
      for (final vRent in rents)
        if (vRent.unitId != pUnitId) vRent,
    ],
  );

  /// Ajoute ou remplace un état des lieux.
  RentalData withInspection(RentalInspection pInspection) => copyWith(
    inspections: [
      for (final vOne in inspections)
        if (vOne.id != pInspection.id) vOne,
      pInspection,
    ],
  );

  RentalData withoutInspection(String pId) => copyWith(
    inspections: [
      for (final vOne in inspections)
        if (vOne.id != pId) vOne,
    ],
  );

  /// États des lieux d'un logement, du plus récent au plus ancien.
  List<RentalInspection> inspectionsOf(String pUnitId) =>
      inspections.where((pOne) => pOne.unitId == pUnitId).toList()
        ..sort((pA, pB) => pB.date.compareTo(pA.date));

  /// Ajoute ou remplace un appel de fonds ; payé, il crée la charge de copropriété de l'année
  /// (et la retire quand il ne l'est plus).
  RentalData withCoproCall(CoproCall pCall) {
    final vBase = copyWith(
      coproCalls: [
        for (final vCall in coproCalls)
          if (vCall.id != pCall.id) vCall,
        pCall,
      ],
    ).withoutExpense(pCall.expenseId);
    final vPaid = pCall.paidOn;

    return vPaid == null
        ? vBase
        : vBase.withExpense(
            RentalExpense(
              id: pCall.expenseId,
              unitId: pCall.unitId,
              kind: RentalExpenseKind.coproProvision,
              amountCents: pCall.amountCents,
              paidOn: vPaid,
              label: pCall.label,
            ),
          );
  }

  /// Retire un appel de fonds et la charge qu'il avait créée.
  RentalData withoutCoproCall(String pId) => copyWith(
    coproCalls: [
      for (final vCall in coproCalls)
        if (vCall.id != pId) vCall,
    ],
  ).withoutExpense('copro-$pId');

  /// Appels de fonds d'un logement, du plus ancien au plus récent.
  List<CoproCall> coproCallsOf(String pUnitId) =>
      coproCalls.where((pCall) => pCall.unitId == pUnitId).toList()
        ..sort((pA, pB) => pA.dueOn.compareTo(pB.dueOn));

  RentalData withCoproMeeting(CoproMeeting pMeeting) => copyWith(
    coproMeetings: [
      for (final vOne in coproMeetings)
        if (vOne.id != pMeeting.id) vOne,
      pMeeting,
    ],
  );

  RentalData withoutCoproMeeting(String pId) => copyWith(
    coproMeetings: [
      for (final vOne in coproMeetings)
        if (vOne.id != pId) vOne,
    ],
  );

  /// Assemblées d'un logement, de la plus récente à la plus ancienne.
  List<CoproMeeting> coproMeetingsOf(String pUnitId) =>
      coproMeetings.where((pOne) => pOne.unitId == pUnitId).toList()
        ..sort((pA, pB) => pB.date.compareTo(pA.date));

  /// Ajoute ou remplace une dépense.
  RentalData withExpense(RentalExpense pExpense) => copyWith(
    expenses: [
      for (final vExpense in expenses)
        if (vExpense.id != pExpense.id) vExpense,
      pExpense,
    ],
  );

  RentalData withoutExpense(String pId) => copyWith(
    expenses: [
      for (final vExpense in expenses)
        if (vExpense.id != pId) vExpense,
    ],
  );

  /// Note les loyers d'une année pour un logement ; 0 les efface.
  RentalData withRent(String pUnitId, int pYear, int pCents) => copyWith(
    rents: [
      for (final vRent in rents)
        if (vRent.unitId != pUnitId || vRent.year != pYear) vRent,
      if (pCents > 0) RentalRent(unitId: pUnitId, year: pYear, cents: pCents),
    ],
  );

  Map<String, Object?> toJson() => {
    'units': [for (final vUnit in units) vUnit.toJson()],
    'expenses': [for (final vExpense in expenses) vExpense.toJson()],
    'rents': [for (final vRent in rents) vRent.toJson()],
    if (leases.isNotEmpty) 'leases': [for (final vLease in leases) vLease.toJson()],
    if (!landlord.isEmpty) 'landlord': landlord.toJson(),
    if (payments.isNotEmpty) 'payments': [for (final vPay in payments) vPay.toJson()],
    if (inspections.isNotEmpty) 'inspections': [for (final vOne in inspections) vOne.toJson()],
    if (coproCalls.isNotEmpty) 'coproCalls': [for (final vCall in coproCalls) vCall.toJson()],
    if (coproMeetings.isNotEmpty)
      'coproMeetings': [for (final vOne in coproMeetings) vOne.toJson()],
  };

  /// Relit les données ; une entrée abîmée est ignorée, le reste est gardé.
  static RentalData fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return const RentalData();
    }
    List<T> read<T>(Object? pList, T? Function(Object?) pRead) => [
      if (pList is List)
        for (final vRaw in pList)
          if (pRead(vRaw) case final T vValue) vValue,
    ];

    return RentalData(
      units: read(pJson['units'], RentalUnit.fromJson),
      expenses: read(pJson['expenses'], RentalExpense.fromJson),
      rents: read(pJson['rents'], RentalRent.fromJson),
      leases: read(pJson['leases'], RentalLease.fromJson),
      landlord: Landlord.fromJson(pJson['landlord']),
      payments: read(pJson['payments'], RentPayment.fromJson),
      inspections: read(pJson['inspections'], RentalInspection.fromJson),
      coproCalls: read(pJson['coproCalls'], CoproCall.fromJson),
      coproMeetings: read(pJson['coproMeetings'], CoproMeeting.fromJson),
    );
  }
}
