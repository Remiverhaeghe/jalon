/// Un objectif d'épargne : une somme à atteindre, ce qui est déjà de côté et ce qu'on y met chaque
/// mois, tout en centimes.
class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetCents,
    this.savedCents = 0,
    this.monthlyCents = 0,
    this.ownerId = '',
  });

  final String id;
  final String name;
  final int targetCents;
  final int savedCents;
  final int monthlyCents;

  /// Profil à qui appartient l'objectif ; vide pour « moi ».
  final String ownerId;

  int get leftCents => targetCents > savedCents ? targetCents - savedCents : 0;

  bool get reached => leftCents == 0;

  /// Nombre de mois restants ; null quand rien n'est mis de côté et que l'objectif n'est pas atteint.
  int? get monthsLeft {
    if (reached) {
      return 0;
    }

    return monthlyCents <= 0 ? null : (leftCents / monthlyCents).ceil();
  }

  /// Mois où l'objectif sera atteint si le rythme tient, ramené au premier du mois.
  DateTime? reachMonth(DateTime pNow) {
    final vMonths = monthsLeft;

    return vMonths == null ? null : DateTime(pNow.year, pNow.month + vMonths);
  }

  /// Part atteinte, de 0 à 1.
  double get ratio => targetCents <= 0 ? 0 : (savedCents / targetCents).clamp(0, 1).toDouble();

  SavingsGoal copyWith({String? name, int? targetCents, int? savedCents, int? monthlyCents}) =>
      SavingsGoal(
        id: id,
        name: name ?? this.name,
        targetCents: targetCents ?? this.targetCents,
        savedCents: savedCents ?? this.savedCents,
        monthlyCents: monthlyCents ?? this.monthlyCents,
        ownerId: ownerId,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'target': targetCents,
    'saved': savedCents,
    'monthly': monthlyCents,
    if (ownerId.isNotEmpty) 'owner': ownerId,
  };

  static SavingsGoal? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vName = pJson['name'];
    final vTarget = pJson['target'];
    final vSaved = pJson['saved'];
    final vMonthly = pJson['monthly'];
    if (vId is! String || vName is! String || vTarget is! int || vTarget <= 0) {
      return null;
    }

    return SavingsGoal(
      id: vId,
      name: vName,
      targetCents: vTarget,
      savedCents: vSaved is int && vSaved >= 0 ? vSaved : 0,
      monthlyCents: vMonthly is int && vMonthly >= 0 ? vMonthly : 0,
      ownerId: pJson['owner'] is String ? (pJson['owner']! as String) : '',
    );
  }
}

List<SavingsGoal> goalsFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vRaw in pJson)
      if (SavingsGoal.fromJson(vRaw) case final SavingsGoal vGoal) vGoal,
];

List<Object?> goalsToJson(List<SavingsGoal> pGoals) => [for (final vGoal in pGoals) vGoal.toJson()];
