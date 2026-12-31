import 'package:flutter/foundation.dart';

import '../logic/activity_log.dart';
import '../logic/fire_and_log.dart';
import '../logic/papers.dart';
import '../logic/profiles.dart';
import '../logic/statement_account.dart';
import '../logic/statement_bank.dart';
import '../storage/paper_store.dart';
import 'consultation_mode.dart';
import '../storage/proof_store.dart';
import '../logic/identity_documents.dart';

/// Dossiers de papiers, ce qui manque et ce qu'il reste à faire.
class PapersController extends ChangeNotifier {
  PapersController(this._store, {this.proofs, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final PaperStore _store;
  final DateTime Function() _clock;

  /// Photos des papiers ; absent dans les tests qui n'en ont pas besoin.
  final ProofStore? proofs;

  var _data = const PaperData();

  PaperData get data => _data;

  List<PaperFolder> get folders => _data.folders;

  DateTime get now => _clock();

  PaperFolder? folderById(String pId) {
    for (final vFolder in _data.folders) {
      if (vFolder.id == pId) {
        return vFolder;
      }
    }

    return null;
  }

  /// Identifiant neuf : l'heure en microsecondes, rendue unique si deux arrivent au même instant.
  String newId() => idMaker()();

  /// Fabrique d'identifiants neufs, tous différents entre eux : pour créer plusieurs éléments
  /// d'un coup avant de les enregistrer.
  String Function() idMaker() {
    var vId = _clock().microsecondsSinceEpoch;
    final vUsed = {
      for (final vFolder in _data.folders) vFolder.id,
      for (final vRule in _data.rules) vRule.id,
      for (final vPaper in _data.papers) vPaper.id,
      for (final vTodo in _data.todos) vTodo.id,
      for (final vIdentity in _data.identities) vIdentity.id,
    };

    return () {
      while (vUsed.contains(vId.toString())) {
        vId++;
      }
      final rId = vId.toString();
      vUsed.add(rId);

      return rId;
    };
  }

  /// Papiers attendus et absents d'un dossier, du plus ancien au plus récent.
  List<MissingPaper> missingFor(String pFolderId) => findMissing(
    [
      for (final vRule in _data.rules)
        if (vRule.folderId == pFolderId) vRule,
    ],
    _data.papers,
    now,
  );

  /// Papiers là et papiers attendus d'un dossier : « 10 sur 12 ».
  ({int have, int expected}) coverageFor(String pFolderId) => paperCoverage(
    [
      for (final vRule in _data.rules)
        if (vRule.folderId == pFolderId) vRule,
    ],
    _data.papers,
    now,
  );

  /// Démarches faites et démarches au total d'un dossier : « 3 sur 8 ».
  ({int done, int total}) todoProgressFor(String pFolderId) {
    final vAll = _data.todos.where((pTodo) => pTodo.folderId == pFolderId).toList();

    return (done: vAll.where((pTodo) => pTodo.done).length, total: vAll.length);
  }

  List<PaperTodo> todosFor(String pFolderId) => openTodos(_data.todos, pFolderId: pFolderId);

  List<Paper> papersFor(String pFolderId) => [
    for (final vPaper in _data.papers)
      if (vPaper.folderId == pFolderId && !vPaper.archived) vPaper,
  ];

  /// Anciennes versions du dossier, remplacées par un papier plus récent.
  List<Paper> archivedFor(String pFolderId) => [
    for (final vPaper in _data.papers)
      if (vPaper.folderId == pFolderId && vPaper.archived) vPaper,
  ];

  /// Range le papier [pPaperId] parmi les anciennes versions ([pArchived] vrai) ou le remet dans
  /// les listes ; son fichier est gardé.
  Future<void> setPaperArchived(String pPaperId, {required bool pArchived}) => _apply(
    PaperData(
      folders: _data.folders,
      identities: _data.identities,
      rules: _data.rules,
      papers: [
        for (final vPaper in _data.papers)
          if (vPaper.id == pPaperId) vPaper.withArchived(pArchived: pArchived) else vPaper,
      ],
      todos: _data.todos,
    ),
  );

  List<PaperRule> rulesFor(String pFolderId) => [
    for (final vRule in _data.rules)
      if (vRule.folderId == pFolderId) vRule,
  ];

  Future<void> load() async {
    _data = await _store.load();
    notifyListeners();
  }

  /// Remplace tout (restauration d'une sauvegarde).
  Future<void> replaceAll(PaperData pData) => _apply(pData);

  Future<PaperFolder> addFolder(String pName, {String pOwnerId = ''}) async {
    final vFolder = PaperFolder(
      id: newId(),
      name: pName.trim(),
      ownerId: pOwnerId,
      updatedAt: _clock(),
    );
    await _apply(
      PaperData(
        folders: [..._data.folders, vFolder],
        identities: _data.identities,
        rules: _data.rules,
        papers: _data.papers,
        todos: _data.todos,
      ),
    );

    return vFolder;
  }

  /// Change le profil d'un dossier : ses règles, papiers et démarches le suivent.
  Future<void> setFolderOwner(String pFolderId, String pOwnerId) => _apply(
    PaperData(
      folders: [
        for (final vFolder in _data.folders)
          if (vFolder.id == pFolderId) vFolder.withOwner(pOwnerId, pAt: _clock()) else vFolder,
      ],
      identities: _data.identities,
      rules: _data.rules,
      papers: _data.papers,
      todos: _data.todos,
    ),
  );

  /// Dossiers du profil montré.
  List<PaperFolder> foldersOfView(ProfileView pView) => [
    for (final vFolder in _data.folders)
      if (pView.shows(vFolder.ownerId)) vFolder,
  ];

  Future<void> removeFolder(String pFolderId) async {
    final vPapers = papersFor(pFolderId);
    await _apply(
      PaperData(
        folders: [
          for (final vFolder in _data.folders)
            if (vFolder.id != pFolderId) vFolder,
        ],
        rules: [
          for (final vRule in _data.rules)
            if (vRule.folderId != pFolderId) vRule,
        ],
        papers: [
          for (final vPaper in _data.papers)
            if (vPaper.folderId != pFolderId) vPaper,
        ],
        todos: [
          for (final vTodo in _data.todos)
            if (vTodo.folderId != pFolderId) vTodo,
        ],
        identities: [
          for (final vIdentity in _data.identities)
            if (vIdentity.folderId != pFolderId) vIdentity,
        ],
      ),
    );
    for (final vPaper in vPapers) {
      if (vPaper.proof case final String vName when !_proofUsed(vName)) {
        await proofs?.remove(vName);
      }
    }
  }

  /// Déclare un papier attendu : [pKind] depuis [pFrom], jusqu'à [pTo] ou jusqu'à aujourd'hui.
  Future<void> addRule(String pFolderId, PaperKind pKind, DateTime pFrom, {DateTime? pTo}) =>
      _apply(
        PaperData(
          folders: _data.folders,
          identities: _data.identities,
          rules: [
            ..._data.rules,
            PaperRule(
              id: newId(),
              folderId: pFolderId,
              kind: pKind,
              from: periodOf(pFrom, pKind.cadence),
              to: pTo == null ? null : periodOf(pTo, pKind.cadence),
            ),
          ],
          papers: _data.papers,
          todos: _data.todos,
        ),
      );

  Future<void> removeRule(String pRuleId) => _apply(
    PaperData(
      folders: _data.folders,
      identities: _data.identities,
      rules: [
        for (final vRule in _data.rules)
          if (vRule.id != pRuleId) vRule,
      ],
      papers: _data.papers,
      todos: _data.todos,
    ),
  );

  /// Note un papier en main, avec sa photo si [pSource] est donnée (rend faux quand on renonce à
  /// la photo : le papier est alors noté sans image).
  Future<bool> addPaper(
    String pFolderId,
    PaperKind pKind,
    DateTime pPeriod, {
    ProofSource? pSource,
  }) async {
    if (ConsultationMode.active) {
      return false;
    }
    final vId = newId();
    String? vProof;
    var rPhoto = true;
    if (pSource != null) {
      vProof = await proofs?.add(vId, pSource);
      rPhoto = vProof != null;
      if (vProof != null) {
        // Le texte de la photo est lu tout de suite, en arrière-plan, pour la recherche
        fireAndLog('lecture du papier', proofs?.searchText(vProof) ?? Future<void>.value());
      }
    }
    await _apply(
      PaperData(
        folders: _data.folders,
        identities: _data.identities,
        rules: _data.rules,
        papers: [
          ..._data.papers,
          Paper(
            id: vId,
            folderId: pFolderId,
            kind: pKind,
            period: periodOf(pPeriod, pKind.cadence),
            proof: vProof,
          ),
        ],
        todos: _data.todos,
      ),
    );
    if (vProof != null && pKind == PaperKind.bankStatement) {
      // La banque se lit sur le texte du relevé, une fois le papier rangé
      fireAndLog('banque du relevé', detectBanks(pFolderId));
    }

    return rPhoto;
  }

  /// Papiers dont la banque a déjà été cherchée pendant cette séance : un relevé illisible ne se
  /// relit pas à chaque ouverture du dossier.
  final _bankTried = <String>{};

  /// Range [pBank] comme banque du relevé [pPaperId] ; [StatementBank.unknown] la retire.
  Future<void> setPaperBank(String pPaperId, StatementBank pBank) => _apply(
    PaperData(
      folders: _data.folders,
      identities: _data.identities,
      rules: _data.rules,
      papers: [
        for (final vPaper in _data.papers)
          if (vPaper.id == pPaperId)
            vPaper.withBank(pBank == StatementBank.unknown ? null : pBank.id)
          else
            vPaper,
      ],
      todos: _data.todos,
    ),
  );

  /// Nomme le compte du relevé [pPaperId] (« compte joint ») ; un nom vide le retire.
  Future<void> setPaperAccount(String pPaperId, String pAccount) => _apply(
    PaperData(
      folders: _data.folders,
      identities: _data.identities,
      rules: _data.rules,
      papers: [
        for (final vPaper in _data.papers)
          if (vPaper.id == pPaperId) vPaper.withAccount(pAccount) else vPaper,
      ],
      todos: _data.todos,
    ),
  );

  /// Cherche la banque et le compte (type et numéro) des relevés de [pFolderId] qui n'en ont pas
  /// encore, d'après leur texte, une seule fois par séance et par relevé ; ne change rien quand
  /// rien n'est reconnu. Une banque ou un compte choisi à la main n'est jamais remplacé.
  Future<void> detectBanks(String pFolderId) async {
    final vStore = proofs;
    if (vStore == null) {
      return;
    }
    final vBanks = <String, StatementBank>{};
    final vAccounts = <String, String>{};
    for (final vPaper in papersFor(pFolderId)) {
      final vProof = vPaper.proof;
      if (vPaper.kind != PaperKind.bankStatement ||
          (vPaper.bank != null && vPaper.account != null) ||
          vProof == null ||
          !_bankTried.add(vPaper.id)) {
        continue;
      }
      final vText = await vStore.searchText(vProof);
      if (vText == null) {
        continue;
      }
      final vBank = detectBank(vText);
      if (vPaper.bank == null && vBank != StatementBank.unknown) {
        vBanks[vPaper.id] = vBank;
      }
      final vAccount = vPaper.account == null ? detectAccount(vText) : null;
      if (vAccount != null) {
        vAccounts[vPaper.id] = vAccount;
      }
    }
    if (vBanks.isEmpty && vAccounts.isEmpty) {
      return;
    }
    noteActivity(
      'papiers',
      'Banque reconnue pour ${vBanks.length} relevé(s), compte pour ${vAccounts.length}',
    );
    await _apply(
      PaperData(
        folders: _data.folders,
        identities: _data.identities,
        rules: _data.rules,
        papers: [
          for (final vPaper in _data.papers)
            vPaper
                .withBank(vBanks[vPaper.id]?.id ?? vPaper.bank)
                .withAccount(vAccounts[vPaper.id] ?? vPaper.account),
        ],
        todos: _data.todos,
      ),
    );
  }

  /// Ajoute des papiers déjà préparés (point du Classeur), sans photo.
  Future<void> addPapers(List<Paper> pPapers) => pPapers.isEmpty
      ? Future<void>.value()
      : _apply(
          PaperData(
            folders: _data.folders,
            identities: _data.identities,
            rules: _data.rules,
            papers: [..._data.papers, ...pPapers],
            todos: _data.todos,
          ),
        );

  /// Range les papiers [pPaperIds] dans le dossier [pFolderId] ; leurs fichiers ne bougent pas.
  Future<void> movePapers(Set<String> pPaperIds, String pFolderId) => pPaperIds.isEmpty
      ? Future<void>.value()
      : _apply(
          PaperData(
            folders: _data.folders,
            identities: _data.identities,
            rules: _data.rules,
            papers: [
              for (final vPaper in _data.papers)
                if (pPaperIds.contains(vPaper.id)) vPaper.withFolder(pFolderId) else vPaper,
            ],
            todos: _data.todos,
          ),
        );

  Future<void> removePaper(String pPaperId) async {
    String? vProof;
    for (final vPaper in _data.papers) {
      if (vPaper.id == pPaperId) {
        vProof = vPaper.proof;
      }
    }
    await _apply(
      PaperData(
        folders: _data.folders,
        identities: _data.identities,
        rules: _data.rules,
        papers: [
          for (final vPaper in _data.papers)
            if (vPaper.id != pPaperId) vPaper,
        ],
        todos: _data.todos,
      ),
    );
    if (vProof != null && !_proofUsed(vProof)) {
      await proofs?.remove(vProof);
    }
  }

  /// Vrai quand un papier garde encore ce fichier : un papier à deux noms est rangé chez deux
  /// personnes avec le même fichier, qui ne part qu'avec le dernier.
  bool _proofUsed(String pProof) => _data.papers.any((pPaper) => pPaper.proof == pProof);

  Future<void> addTodo(String pFolderId, TodoKind pKind, String pTitle, {DateTime? pDue}) => _apply(
    PaperData(
      folders: _data.folders,
      identities: _data.identities,
      rules: _data.rules,
      papers: _data.papers,
      todos: [
        ..._data.todos,
        PaperTodo(id: newId(), folderId: pFolderId, kind: pKind, title: pTitle.trim(), due: pDue),
      ],
    ),
  );

  Future<void> setTodoDone(String pTodoId, {required bool pDone}) => _apply(
    PaperData(
      folders: _data.folders,
      identities: _data.identities,
      rules: _data.rules,
      papers: _data.papers,
      todos: [
        for (final vTodo in _data.todos)
          if (vTodo.id == pTodoId) vTodo.copyWith(done: pDone) else vTodo,
      ],
    ),
  );

  /// Marque une démarche envoyée ou en attente de retour ; le jour d'envoi est celui d'aujourd'hui.
  Future<void> setTodoStage(String pTodoId, TodoStage pStage) => _apply(
    PaperData(
      folders: _data.folders,
      identities: _data.identities,
      rules: _data.rules,
      papers: _data.papers,
      todos: [
        for (final vTodo in _data.todos)
          if (vTodo.id == pTodoId) vTodo.withStage(pStage, _clock()) else vTodo,
      ],
    ),
  );

  /// Ajoute une ligne au journal d'une démarche, datée d'aujourd'hui.
  Future<void> addTodoNote(String pTodoId, String pText) {
    final vText = pText.trim();
    if (vText.isEmpty) {
      return Future<void>.value();
    }
    final vNow = _clock();

    return _apply(
      PaperData(
        folders: _data.folders,
        identities: _data.identities,
        rules: _data.rules,
        papers: _data.papers,
        todos: [
          for (final vTodo in _data.todos)
            if (vTodo.id == pTodoId)
              vTodo.withNotes([
                ...vTodo.notes,
                TodoNote(on: DateTime(vNow.year, vNow.month, vNow.day), text: vText),
              ])
            else
              vTodo,
        ],
      ),
    );
  }

  Future<void> removeTodo(String pTodoId) => _apply(
    PaperData(
      folders: _data.folders,
      identities: _data.identities,
      rules: _data.rules,
      papers: _data.papers,
      todos: [
        for (final vTodo in _data.todos)
          if (vTodo.id != pTodoId) vTodo,
      ],
    ),
  );

  /// Pièces d'identité de [pFolderId], la fin de validité la plus proche d'abord.
  List<IdentityDocument> identitiesFor(String pFolderId) {
    final vList = [
      for (final vIdentity in _data.identities)
        if (vIdentity.folderId == pFolderId) vIdentity,
    ];
    final vFar = DateTime(9999);
    vList.sort((pA, pB) => (pA.expires ?? vFar).compareTo(pB.expires ?? vFar));

    return vList;
  }

  /// Ajoute une pièce d'identité, ou remplace celle du même identifiant.
  Future<void> saveIdentity(IdentityDocument pDocument) {
    final vKnown = _data.identities.any((pItem) => pItem.id == pDocument.id);
    final vStamped = pDocument.withUpdatedAt(_clock());

    return _apply(
      _withIdentities([
        for (final vIdentity in _data.identities)
          if (vIdentity.id == pDocument.id) vStamped else vIdentity,
        if (!vKnown) vStamped,
      ]),
    );
  }

  Future<void> removeIdentity(String pId) => _apply(
    _withIdentities([
      for (final vIdentity in _data.identities)
        if (vIdentity.id != pId) vIdentity,
    ]),
  );

  PaperData _withIdentities(List<IdentityDocument> pIdentities) => PaperData(
    folders: _data.folders,
    rules: _data.rules,
    papers: _data.papers,
    todos: _data.todos,
    identities: pIdentities,
  );

  Future<void> _apply(PaperData pNext) async {
    if (ConsultationMode.active) {
      return;
    }
    final vBefore = _data;
    await _store.save(pNext);
    _data = pNext;
    notifyListeners();
    noteActivity(
      'papiers',
      'Papiers rangés : ${pNext.folders.length} dossiers (${_delta(vBefore.folders.length, pNext.folders.length)}), '
          '${pNext.papers.length} papiers (${_delta(vBefore.papers.length, pNext.papers.length)}), '
          '${pNext.todos.length} à-faire (${_delta(vBefore.todos.length, pNext.todos.length)}), '
          '${pNext.rules.length} règles (${_delta(vBefore.rules.length, pNext.rules.length)})',
    );
  }

  String _delta(int pBefore, int pAfter) =>
      pAfter == pBefore ? '=' : (pAfter > pBefore ? '+${pAfter - pBefore}' : '${pAfter - pBefore}');
}
