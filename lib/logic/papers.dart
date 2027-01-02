import 'item.dart';

/// Rythme d'un papier attendu : chaque mois, chaque année ou une seule fois.
enum PaperCadence { monthly, yearly, once }

/// Types de papiers connus, avec leur rythme habituel. Les libellés sont dans les textes de l'appli.
enum PaperKind {
  payslip(PaperCadence.monthly),
  rentReceipt(PaperCadence.monthly),
  energyBill(PaperCadence.monthly),
  phoneBill(PaperCadence.monthly),
  bankStatement(PaperCadence.monthly),
  taxNotice(PaperCadence.yearly),
  insuranceCertificate(PaperCadence.yearly),
  lifeInsurance(PaperCadence.yearly),
  pensionStatement(PaperCadence.yearly),
  energyCheque(PaperCadence.yearly),
  employmentContract(PaperCadence.once),
  identity(PaperCadence.once),
  investmentSheet(PaperCadence.once),
  loan(PaperCadence.once),
  subscriptionContract(PaperCadence.once),
  carPaper(PaperCadence.once),
  carInsurance(PaperCadence.yearly),
  savingsStatement(PaperCadence.yearly),
  other(PaperCadence.once);

  const PaperKind(this.cadence);

  final PaperCadence cadence;

  static PaperKind? fromName(Object? pName) {
    for (final vKind in values) {
      if (vKind.name == pName) {
        return vKind;
      }
    }

    return null;
  }
}

/// Une personne dont on tient les papiers : soi-même, un proche.
class PaperFolder {
  const PaperFolder({required this.id, required this.name, this.ownerId = '', this.updatedAt});

  final String id;
  final String name;

  /// Profil à qui appartient le dossier ; vide pour « moi » (voir `Profile.meId`).
  final String ownerId;

  /// Dernière modification, pour que la synchronisation garde la version la plus récente ; null
  /// pour un dossier jamais modifié depuis que les dates existent.
  final DateTime? updatedAt;

  PaperFolder withOwner(String pOwnerId, {DateTime? pAt}) =>
      PaperFolder(id: id, name: name, ownerId: pOwnerId, updatedAt: pAt ?? updatedAt);

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (ownerId.isNotEmpty) 'owner': ownerId,
    if (updatedAt case final vAt?) 'at': vAt.toIso8601String(),
  };

  static PaperFolder? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vName = pJson['name'];

    final vOwner = pJson['owner'];
    final vAt = pJson['at'];

    return vId is String && vName is String
        ? PaperFolder(
            id: vId,
            name: vName,
            ownerId: vOwner is String ? vOwner : '',
            updatedAt: vAt is String ? DateTime.tryParse(vAt) : null,
          )
        : null;
  }
}

/// Un papier attendu : un type, sur une période. Sans fin, il est attendu jusqu'au mois dernier
/// (ou à l'année dernière pour un papier annuel) : le papier du mois en cours n'est pas encore
/// arrivé.
class PaperRule {
  const PaperRule({
    required this.id,
    required this.folderId,
    required this.kind,
    required this.from,
    this.to,
    this.cadence,
  });

  final String id;
  final String folderId;
  final PaperKind kind;

  /// Premier mois attendu, ramené au 1er du mois.
  final DateTime from;

  /// Dernier mois attendu, ou null pour continuer jusqu'à aujourd'hui.
  final DateTime? to;

  /// Rythme choisi, à défaut celui du type.
  final PaperCadence? cadence;

  PaperCadence get effectiveCadence => cadence ?? kind.cadence;

  Map<String, Object?> toJson() => {
    'id': id,
    'folder': folderId,
    'kind': kind.name,
    'from': dateToJson(from),
    if (to != null) 'to': dateToJson(to!),
    if (cadence != null) 'cadence': cadence!.name,
  };

  static PaperRule? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vFolder = pJson['folder'];
    final vKind = PaperKind.fromName(pJson['kind']);
    final vFrom = dateFromJson(pJson['from']);
    if (vId is! String || vFolder is! String || vKind == null || vFrom == null) {
      return null;
    }
    PaperCadence? vCadence;
    for (final vValue in PaperCadence.values) {
      if (vValue.name == pJson['cadence']) {
        vCadence = vValue;
      }
    }

    return PaperRule(
      id: vId,
      folderId: vFolder,
      kind: vKind,
      from: vFrom,
      to: dateFromJson(pJson['to']),
      cadence: vCadence,
    );
  }
}

/// Un papier en main : son type et sa période, avec le nom de la photo si on l'a prise.
class Paper {
  const Paper({
    required this.id,
    required this.folderId,
    required this.kind,
    required this.period,
    this.proof,
    this.bank,
    this.account,
    this.archived = false,
    this.offloaded = false,
  });

  final String id;
  final String folderId;
  final PaperKind kind;

  /// Mois du papier, ramené au 1er du mois ; janvier pour un papier annuel.
  final DateTime period;
  final String? proof;

  /// Banque d'un relevé de compte (identifiant de `StatementBank`) ; null tant qu'elle n'est pas lue.
  final String? bank;

  /// Nom du compte d'un relevé (« compte joint », « livret ») quand une banque en tient plusieurs.
  final String? account;

  /// Ancienne version remplacée par un papier plus récent : gardée, mais plus dans les listes.
  final bool archived;

  /// Fichier parti au PC (chiffré) pour libérer le téléphone : la fiche, le texte lu et les chiffres
  /// restent ; le fichier se remet depuis le PC.
  final bool offloaded;

  Paper withArchived({required bool pArchived}) => Paper(
    id: id,
    folderId: folderId,
    kind: kind,
    period: period,
    proof: proof,
    bank: bank,
    account: account,
    archived: pArchived,
    offloaded: offloaded,
  );

  /// Le même papier, fichier parti au PC ([pOffloaded] vrai, plus de fichier) ou remis.
  Paper withOffloaded({required bool pOffloaded, String? pProof}) => Paper(
    id: id,
    folderId: folderId,
    kind: kind,
    period: period,
    proof: pOffloaded ? null : pProof,
    bank: bank,
    account: account,
    archived: archived,
    offloaded: pOffloaded,
  );

  /// Le même papier avec un autre fichier ([pProof]).
  Paper withProof(String? pProof) => Paper(
    id: id,
    folderId: folderId,
    kind: kind,
    period: period,
    proof: pProof,
    bank: bank,
    account: account,
    archived: archived,
    offloaded: offloaded,
  );

  Paper withFolder(String pFolderId) => Paper(
    id: id,
    folderId: pFolderId,
    kind: kind,
    period: period,
    proof: proof,
    bank: bank,
    account: account,
    archived: archived,
    offloaded: offloaded,
  );

  Paper withBank(String? pBank) => Paper(
    id: id,
    folderId: folderId,
    kind: kind,
    period: period,
    proof: proof,
    bank: pBank,
    account: account,
    archived: archived,
    offloaded: offloaded,
  );

  Paper withAccount(String? pAccount) => Paper(
    id: id,
    folderId: folderId,
    kind: kind,
    period: period,
    proof: proof,
    bank: bank,
    account: pAccount == null || pAccount.trim().isEmpty ? null : pAccount.trim(),
    archived: archived,
    offloaded: offloaded,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'folder': folderId,
    'kind': kind.name,
    'period': dateToJson(period),
    if (proof != null) 'proof': proof,
    if (bank != null) 'bank': bank,
    if (account != null) 'account': account,
    if (archived) 'archived': true,
    if (offloaded) 'offloaded': true,
  };

  static Paper? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vFolder = pJson['folder'];
    final vKind = PaperKind.fromName(pJson['kind']);
    final vPeriod = dateFromJson(pJson['period']);
    final vProof = pJson['proof'];
    if (vId is! String || vFolder is! String || vKind == null || vPeriod == null) {
      return null;
    }

    return Paper(
      id: vId,
      folderId: vFolder,
      kind: vKind,
      period: vPeriod,
      proof: vProof is String ? vProof : null,
      bank: pJson['bank'] is String ? pJson['bank'] as String : null,
      account: pJson['account'] is String ? pJson['account'] as String : null,
      archived: pJson['archived'] == true,
      offloaded: pJson['offloaded'] == true,
    );
  }
}

/// Un papier attendu qu'on n'a pas.
class MissingPaper {
  const MissingPaper({required this.rule, required this.period});

  final PaperRule rule;
  final DateTime period;
}

/// Premier du mois de [pDate].
DateTime monthStart(DateTime pDate) => DateTime(pDate.year, pDate.month);

/// Période d'un papier selon son rythme : le mois, janvier pour un papier annuel.
DateTime periodOf(DateTime pDate, PaperCadence pCadence) =>
    pCadence == PaperCadence.yearly ? DateTime(pDate.year) : monthStart(pDate);

/// Papiers attendus et absents, du plus ancien au plus récent.
///
/// Un papier mensuel est attendu du mois de début jusqu'au mois dernier au plus ; un papier annuel,
/// de l'année de début jusqu'à l'année dernière ; un papier unique, une fois. Le papier d'un mois
/// ou d'une année qui n'est pas encore finie n'est pas réclamé.
List<MissingPaper> findMissing(List<PaperRule> pRules, List<Paper> pPapers, DateTime pNow) {
  final vHave = {for (final vPaper in pPapers) _key(vPaper.folderId, vPaper.kind, vPaper.period)};
  final rMissing = <MissingPaper>[];

  for (final vRule in pRules) {
    final vCadence = vRule.effectiveCadence;
    final vStart = periodOf(vRule.from, vCadence);
    final vLast = _lastExpected(vRule, vCadence, pNow);

    if (vCadence == PaperCadence.once) {
      if (!vHave.contains(_key(vRule.folderId, vRule.kind, vStart))) {
        rMissing.add(MissingPaper(rule: vRule, period: vStart));
      }
      continue;
    }

    var vPeriod = vStart;
    while (!vPeriod.isAfter(vLast)) {
      if (!vHave.contains(_key(vRule.folderId, vRule.kind, vPeriod))) {
        rMissing.add(MissingPaper(rule: vRule, period: vPeriod));
      }
      vPeriod = vCadence == PaperCadence.yearly
          ? DateTime(vPeriod.year + 1)
          : DateTime(vPeriod.year, vPeriod.month + 1);
    }
  }
  rMissing.sort((pA, pB) => pA.period.compareTo(pB.period));

  return rMissing;
}

/// Combien de papiers sont attendus au total par les [pRules] jusqu'à [pNow], et combien sont là :
/// « 10 sur 12 ». Même calendrier que [findMissing].
({int have, int expected}) paperCoverage(
  List<PaperRule> pRules,
  List<Paper> pPapers,
  DateTime pNow,
) {
  var rExpected = 0;
  for (final vRule in pRules) {
    final vCadence = vRule.effectiveCadence;
    if (vCadence == PaperCadence.once) {
      rExpected++;
      continue;
    }
    final vLast = _lastExpected(vRule, vCadence, pNow);
    var vPeriod = periodOf(vRule.from, vCadence);
    while (!vPeriod.isAfter(vLast)) {
      rExpected++;
      vPeriod = vCadence == PaperCadence.yearly
          ? DateTime(vPeriod.year + 1)
          : DateTime(vPeriod.year, vPeriod.month + 1);
    }
  }
  final vMissing = findMissing(pRules, pPapers, pNow).length;

  return (have: rExpected - vMissing, expected: rExpected);
}

DateTime _lastExpected(PaperRule pRule, PaperCadence pCadence, DateTime pNow) {
  final vEnd = pRule.to == null ? null : periodOf(pRule.to!, pCadence);
  final vLimit = pCadence == PaperCadence.yearly
      ? DateTime(pNow.year - 1)
      : DateTime(pNow.year, pNow.month - 1);

  if (vEnd == null) {
    return vLimit;
  }

  // Une fin donnée est attendue même si elle est récente : le papier doit exister.
  return vEnd;
}

String _key(String pFolder, PaperKind pKind, DateTime pPeriod) =>
    '$pFolder|${pKind.name}|${pPeriod.year}-${pPeriod.month}';

/// Ce qu'il reste à faire pour un papier.
enum TodoKind { ask, pay, appointment, improve, other }

/// Où en est une démarche : à faire, envoyée, ou envoyée et en attente d'une réponse.
enum TodoStage { todo, sent, waiting, incomplete, accepted, refused }

/// Étapes où la réponse est attendue ou à compléter : la démarche est encore ouverte côté
/// administration.
const openStages = {TodoStage.sent, TodoStage.waiting, TodoStage.incomplete};

/// Une ligne du journal d'une démarche : un appel, un mail, une réponse.
class TodoNote {
  const TodoNote({required this.on, required this.text});

  final DateTime on;
  final String text;

  Map<String, Object?> toJson() => {'on': dateToJson(on), 'text': text};

  static TodoNote? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vOn = dateFromJson(pJson['on']);
    final vText = pJson['text'];

    return vOn != null && vText is String && vText.isNotEmpty
        ? TodoNote(on: vOn, text: vText)
        : null;
  }
}

/// Une chose à faire : demander un papier, payer une facture, prendre un rendez-vous, revoir un
/// contrat trop cher.
class PaperTodo {
  const PaperTodo({
    required this.id,
    required this.folderId,
    required this.kind,
    required this.title,
    this.due,
    this.done = false,
    this.stage = TodoStage.todo,
    this.sentOn,
    this.notes = const [],
  });

  final String id;
  final String folderId;
  final TodoKind kind;
  final String title;
  final DateTime? due;
  final bool done;

  /// Avancement de la démarche ; [sentOn] est le jour d'envoi, absent tant qu'elle n'est pas envoyée.
  final TodoStage stage;
  final DateTime? sentOn;

  /// Journal des échanges, du plus ancien au plus récent.
  final List<TodoNote> notes;

  /// Jours écoulés depuis l'envoi, ou null si rien n'est parti.
  int? daysSinceSent(DateTime pNow) {
    final vSent = sentOn;
    if (vSent == null) {
      return null;
    }

    // En UTC pour qu'un changement d'heure ne retire pas un jour
    return DateTime.utc(
      pNow.year,
      pNow.month,
      pNow.day,
    ).difference(DateTime.utc(vSent.year, vSent.month, vSent.day)).inDays;
  }

  /// Change l'avancement : un retour à « à faire » efface le jour d'envoi.
  PaperTodo withStage(TodoStage pStage, DateTime pNow) => PaperTodo(
    id: id,
    folderId: folderId,
    kind: kind,
    title: title,
    due: due,
    done: done,
    stage: pStage,
    sentOn: pStage == TodoStage.todo ? null : (sentOn ?? DateTime(pNow.year, pNow.month, pNow.day)),
    notes: notes,
  );

  PaperTodo withNotes(List<TodoNote> pNotes) => PaperTodo(
    id: id,
    folderId: folderId,
    kind: kind,
    title: title,
    due: due,
    done: done,
    stage: stage,
    sentOn: sentOn,
    notes: pNotes,
  );

  PaperTodo copyWith({bool? done}) => PaperTodo(
    id: id,
    folderId: folderId,
    kind: kind,
    title: title,
    due: due,
    done: done ?? this.done,
    stage: stage,
    sentOn: sentOn,
    notes: notes,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'folder': folderId,
    'kind': kind.name,
    'title': title,
    if (due != null) 'due': dateToJson(due!),
    if (done) 'done': true,
    if (stage != TodoStage.todo) 'stage': stage.name,
    if (sentOn != null) 'sent': dateToJson(sentOn!),
    if (notes.isNotEmpty) 'notes': [for (final vNote in notes) vNote.toJson()],
  };

  static PaperTodo? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vFolder = pJson['folder'];
    final vTitle = pJson['title'];
    TodoKind? vKind;
    for (final vValue in TodoKind.values) {
      if (vValue.name == pJson['kind']) {
        vKind = vValue;
      }
    }
    if (vId is! String || vFolder is! String || vTitle is! String || vKind == null) {
      return null;
    }

    return PaperTodo(
      id: vId,
      folderId: vFolder,
      kind: vKind,
      title: vTitle,
      due: dateFromJson(pJson['due']),
      done: pJson['done'] == true,
      stage: TodoStage.values.asNameMap()[pJson['stage']] ?? TodoStage.todo,
      sentOn: dateFromJson(pJson['sent']),
      notes: [
        if (pJson['notes'] is List<Object?>)
          for (final vRaw in pJson['notes']! as List<Object?>)
            if (TodoNote.fromJson(vRaw) case final TodoNote vNote) vNote,
      ],
    );
  }
}

/// À-faire pas encore faits : en retard d'abord, puis par date, ceux sans date à la fin.
List<PaperTodo> openTodos(List<PaperTodo> pTodos, {String? pFolderId}) {
  final rOpen = [
    for (final vTodo in pTodos)
      if (!vTodo.done && (pFolderId == null || vTodo.folderId == pFolderId)) vTodo,
  ];
  rOpen.sort((pA, pB) {
    if (pA.due == null || pB.due == null) {
      return pA.due == null ? (pB.due == null ? 0 : 1) : -1;
    }

    return pA.due!.compareTo(pB.due!);
  });

  return rOpen;
}
