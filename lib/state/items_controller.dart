import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../logic/agenda.dart';
import '../logic/demo_data.dart';
import '../logic/due.dart';
import '../logic/follow_up_reminders.dart';
import '../logic/item.dart';
import '../logic/item_changes.dart';
import '../logic/promo.dart';
import '../logic/reminder_pause.dart';
import '../logic/reminders.dart';
import '../logic/sunday_summary.dart';
import '../logic/widget_data.dart';
import '../notify/reminder_scheduler.dart';
import '../storage/item_store.dart';
import 'consultation_mode.dart';
import '../storage/proof_store.dart';
import '../storage/widget_store.dart';
import '../logic/activity_log.dart';
import '../logic/paper_reminders.dart';
import '../logic/profiles.dart';

/// Éléments suivis, leur rangement et les rappels qui en découlent.
class ItemsController extends ChangeNotifier {
  ItemsController(
    this._store, {
    this.scheduler,
    this.widget,
    this.proofs,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ItemStore _store;
  final DateTime Function() _clock;

  /// Programme les rappels ; absent dans les tests qui n'en ont pas besoin.
  final ReminderScheduler? scheduler;

  /// Photos des factures ; absent dans les tests qui n'en ont pas besoin.
  final ProofStore? proofs;

  /// Écrit les données du widget d'écran d'accueil ; absent dans les tests qui n'en ont pas besoin.
  final WidgetStore? widget;

  /// Prévenu quand un élément est supprimé (jour compris) : la synchronisation s'en sert pour
  /// retirer l'élément des autres appareils.
  void Function(String id, DateTime when)? onRemoved;

  var _items = const <JalonItem>[];
  var _muted = const <DueFamily>{};

  var _view = const ProfileView.only(Profile.meId);

  /// Profil montré : tout ce qui s'affiche (échéances, totaux, listes) se limite à lui. Les rappels
  /// et la sauvegarde gardent tous les profils.
  ProfileView get view => _view;

  set view(ProfileView pView) {
    if (pView.ownerId == _view.ownerId) {
      return;
    }
    _view = pView;
    notifyListeners();
  }

  /// Éléments du profil montré.
  List<JalonItem> get items => itemsOfView(_items, _view);

  /// Éléments de tous les profils : sauvegarde, échange et recherche de doublons.
  List<JalonItem> get allItems => _items;

  DateTime get now => _clock();

  /// Familles dont les rappels sont coupés.
  Set<DueFamily> get mutedFamilies => _muted;

  /// Coupe les rappels de certaines familles et reprogramme ceux qui restent ; sans effet si rien
  /// ne change.
  Future<void> setMutedFamilies(Set<DueFamily> pFamilies) async {
    if (pFamilies.length == _muted.length && pFamilies.containsAll(_muted)) {
      return;
    }
    _muted = {...pFamilies};
    await _sync();
  }

  DateTime? _pausedUntil;

  /// Met les rappels en pause jusqu'à la fin de [pDay] (nul : pas de pause) et reprogramme.
  Future<void> setPausedUntil(DateTime? pDay) async {
    if (pDay == _pausedUntil) {
      return;
    }
    _pausedUntil = pDay;
    await _sync();
  }

  var _hour = 9;

  /// Heure des rappels d'échéance ; reprogramme quand elle change.
  Future<void> setReminderHour(int pHour) async {
    if (pHour == _hour) {
      return;
    }
    _hour = pHour;
    await _sync();
  }

  var _familyHours = const <DueFamily, int>{};

  /// Heures de rappel propres à une famille (abonnements, entretien, garanties) ; reprogramme
  /// quand elles changent.
  Future<void> setFamilyHours(Map<DueFamily, int> pHours) async {
    if (mapEquals(pHours, _familyHours)) {
      return;
    }
    _familyHours = Map.unmodifiable(pHours);
    await _sync();
  }

  var _bigPaymentCents = 0;

  /// Seuil à partir duquel un abonnement prévient aussi trois jours avant ; 0 : jamais. Reprogramme
  /// quand il change.
  Future<void> setBigPaymentCents(int pCents) async {
    if (pCents == _bigPaymentCents) {
      return;
    }
    _bigPaymentCents = pCents;
    await _sync();
  }

  var _followUps = const <FollowUpReminder>[];

  /// Remplace les rappels de relance des démarches en attente et reprogramme ; sans effet si la
  /// liste ne change pas.
  Future<void> setFollowUps(List<FollowUpReminder> pFollowUps) async {
    if (listEquals(pFollowUps, _followUps)) {
      return;
    }
    _followUps = [...pFollowUps];
    await _sync();
  }

  var _papers = const <PaperReminder>[];
  var _lateRents = 0;
  var _latePapers = 0;

  /// Retards à citer dans le résumé du dimanche (loyers, papiers attendus) ; reprogramme quand ils
  /// changent.
  Future<void> setSummaryAlerts({required int lateRents, required int latePapers}) async {
    if (lateRents == _lateRents && latePapers == _latePapers) {
      return;
    }
    _lateRents = lateRents;
    _latePapers = latePapers;
    await _sync();
  }

  /// Remplace les rappels des papiers (pièces d'identité, démarches datées) et reprogramme ; sans
  /// effet si la liste ne change pas.
  Future<void> setPaperReminders(List<PaperReminder> pPapers) async {
    if (listEquals(pPapers, _papers)) {
      return;
    }
    _papers = [...pPapers];
    await _sync();
  }

  bool _snoozed(PlannedReminder pReminder) {
    final vUntil = pReminder.event.item.snoozedUntil;
    if (vUntil == null) {
      return false;
    }

    return pReminder.at.isBefore(DateTime(vUntil.year, vUntil.month, vUntil.day));
  }

  /// Échéances à venir des éléments en cours.
  List<DueEvent> get events => dueEvents(items, now);

  /// Échéances de tous les profils, pour les rappels et le widget.
  List<DueEvent> get allEvents => dueEvents(_items, now);

  /// Éléments arrêtés ou résiliés, que l'utilisateur peut reprendre ou supprimer.
  List<JalonItem> get stopped => [
    for (final vItem in items)
      if (vItem.stopped) vItem,
  ];

  JalonItem? byId(String pId) {
    for (final vItem in _items) {
      if (vItem.id == pId) {
        return vItem;
      }
    }

    return null;
  }

  /// Identifiant neuf pour un élément qu'on crée.
  String newId() => _clock().microsecondsSinceEpoch.toString();

  Future<void> load() async {
    final vLoaded = await _store.load();
    // Une promotion finie laisse place au nouveau prix, noté comme changement de prix
    final vToday = now;
    var vApplied = false;
    final vNext = <JalonItem>[];
    for (final vItem in vLoaded) {
      final vAfter = promoApplied(vItem, vToday);
      vApplied = vApplied || vAfter != null;
      vNext.add(vAfter ?? vItem);
    }
    _items = vNext;
    if (vApplied) {
      await _store.save(_items);
      noteActivity('promotion', 'fin de promotion appliquée');
    }
    notifyListeners();
    await _sync();
  }

  /// Ajoute l'élément, ou remplace celui qui porte le même identifiant.
  /// Ajoute le jeu fictif pour découvrir l'appli ; sans effet dès qu'il existe un élément, pour ne
  /// jamais se mêler aux vraies données.
  Future<bool> loadDemo() async {
    if (_items.isNotEmpty || ConsultationMode.active) {
      return false;
    }
    for (final vItem in demoItems(now)) {
      await save(vItem);
    }

    return true;
  }

  /// Reporte les rappels de l'élément [pId] jusqu'à [pDays] jours après aujourd'hui (depuis une
  /// notification) ; faux quand l'élément n'existe plus. L'échéance ne bouge pas.
  Future<bool> snoozeById(String pId, int pDays) async {
    final vIndex = _items.indexWhere((pItem) => pItem.id == pId);
    if (vIndex < 0) {
      return false;
    }
    final vNow = now;
    await save(
      _items[vIndex].copyWith(snoozedUntil: DateTime(vNow.year, vNow.month, vNow.day + pDays)),
    );

    return true;
  }

  Future<void> save(JalonItem pItem) async {
    if (ConsultationMode.active) {
      return;
    }
    final vNext = [..._items];
    final vIndex = vNext.indexWhere((pOther) => pOther.id == pItem.id);
    if (vIndex < 0) {
      // Un élément neuf revient au profil montré, sauf s'il en a déjà un
      final vOwner = _view.ownerId;
      final vOwned = pItem.ownerId.isEmpty && vOwner != null
          ? pItem.copyWith(ownerId: vOwner)
          : pItem;
      vNext.add(vOwned.copyWith(updatedAt: now));
    } else {
      vNext[vIndex] = withChanges(vNext[vIndex], pItem, now).copyWith(updatedAt: now);
    }
    await _store.save(vNext);
    final vFirst = _items.isEmpty;
    _items = vNext;
    notifyListeners();
    noteActivity(
      'elements',
      vIndex < 0
          ? 'Élément ajouté (${pItem.family.name}), ${vNext.length} au total'
          : 'Élément modifié (${pItem.family.name}) : '
                '${vNext[vIndex].changes.length} changements au journal',
    );
    await _sync(askPermission: vFirst);
  }

  Future<void> setStopped(JalonItem pItem, {required bool pStopped}) =>
      save(pItem.copyWith(stopped: pStopped));

  /// Remplace tout par [pItems] (restauration d'une sauvegarde).
  Future<void> replaceAll(List<JalonItem> pItems) async {
    if (ConsultationMode.active) {
      return;
    }
    final vNext = [...pItems];
    await _store.save(vNext);
    _items = vNext;
    notifyListeners();
    noteActivity('elements', 'Tout remplacé : ${vNext.length} éléments');
    await _sync(askPermission: vNext.isNotEmpty);
  }

  Future<void> remove(String pId) async {
    if (ConsultationMode.active) {
      return;
    }
    final vProof = byId(pId)?.proof;
    final vNext = [
      for (final vItem in _items)
        if (vItem.id != pId) vItem,
    ];
    await _store.save(vNext);
    _items = vNext;
    onRemoved?.call(pId, now);
    notifyListeners();
    noteActivity('elements', 'Élément supprimé, ${vNext.length} restants');
    if (vProof != null) {
      await proofs?.remove(vProof);
    }
    await _sync();
  }

  /// Joint une photo à [pItem] : l'ancienne est effacée. Rend faux quand on renonce à la photo.
  Future<bool> attachProof(JalonItem pItem, ProofSource pSource) async {
    final vStore = proofs;
    if (vStore == null) {
      return false;
    }
    final vName = await vStore.add(pItem.id, pSource);
    if (vName == null) {
      return false;
    }
    final vOld = pItem.proof;
    await save(pItem.copyWith(proof: vName));
    if (vOld != null) {
      await vStore.remove(vOld);
    }

    return true;
  }

  /// Retire la photo de [pItem] et efface son fichier.
  Future<void> detachProof(JalonItem pItem) async {
    final vOld = pItem.proof;
    await save(pItem.copyWith(clearProof: true));
    if (vOld != null) {
      await proofs?.remove(vOld);
    }
  }

  /// Met à jour le widget puis reprogramme les rappels d'après les échéances. Un échec n'arrête
  /// jamais l'appli : le widget et les rappels sont une aide, les données comptent d'abord.
  Future<void> _sync({bool askPermission = false}) async {
    try {
      await widget?.write(widgetPayload(allEvents));
    } on Object catch (pError) {
      developer.log('Widget non mis à jour : $pError', name: 'jalon.widget');
      noteActivity(
        'widget',
        'Widget non mis à jour : ${pError.runtimeType}',
        pLevel: LogLevel.error,
      );
    }
    final vScheduler = scheduler;
    if (vScheduler == null) {
      return;
    }
    try {
      if (askPermission) {
        await vScheduler.requestPermission();
      }
      final vPlanned = [
        for (final vReminder in plannedReminders(
          [
            for (final vEvent in allEvents)
              if (!_muted.contains(vEvent.item.family)) vEvent,
          ],
          now,
          pHour: _hour,
          pFamilyHours: _familyHours,
          pBigCents: _bigPaymentCents,
        ))
          // Un rappel reporté ne sonne pas avant le jour choisi, ni pendant une pause
          if (!_snoozed(vReminder) && !isPausedAt(vReminder.at, _pausedUntil)) vReminder,
      ];
      final vSummaries = sundaySummaries(
        [
          for (final vEvent in allEvents)
            if (!_muted.contains(vEvent.item.family)) vEvent,
        ],
        now,
        pLateRents: _lateRents,
        pLatePapers: _latePapers,
      );
      await vScheduler.replaceAll(
        vPlanned,
        pFollowUps: [
          for (final vFollow in _followUps)
            if (!isPausedAt(vFollow.at, _pausedUntil)) vFollow,
        ],
        pPapers: [
          for (final vPaper in _papers)
            if (!isPausedAt(vPaper.at, _pausedUntil)) vPaper,
        ],
        pSummaries: [
          for (final vSummary in vSummaries)
            if (!isPausedAt(vSummary.at, _pausedUntil)) vSummary,
        ],
      );
      noteActivity(
        'rappels',
        '${vPlanned.length} rappel(s) et ${_followUps.length} relance(s) programmés',
      );
    } on Object catch (pError) {
      developer.log('Rappels non programmés : $pError', name: 'jalon.rappels');
      noteActivity(
        'rappels',
        'Rappels non programmés : ${pError.runtimeType}',
        pLevel: LogLevel.error,
      );
    }
  }
}
