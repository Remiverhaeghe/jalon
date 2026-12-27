import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';

import '../logic/declaration_checklist.dart';
import '../logic/money.dart';
import '../logic/car.dart';
import '../logic/declarations.dart';
import '../logic/home_cards.dart';
import '../logic/rental.dart';
import '../logic/rental_reminder.dart';
import '../logic/due.dart';
import '../logic/home_cost.dart';
import '../logic/payslip_codec.dart';
import '../logic/custom_categories.dart';
import '../logic/people.dart';
import '../logic/profiles.dart';
import '../logic/sync_merge.dart';
import '../logic/trips.dart';
import '../logic/payslips.dart';
import '../logic/pin_lock.dart';
import '../logic/savings.dart';
import '../logic/secret_box.dart';
import '../logic/statement_categories.dart';
import '../logic/budget_alert.dart';
import '../logic/statement_review.dart';
import '../logic/vault.dart';
import '../storage/biometrics.dart';
import '../storage/settings_store.dart';
import 'consultation_mode.dart';
import '../logic/incidents.dart';
import '../logic/tax_receipts.dart';
import '../logic/health_claims.dart';
import '../logic/appearance.dart';
import '../logic/meters.dart';
import '../logic/activity_log.dart';

/// Délais de verrouillage proposés, en minutes : 0 verrouille dès qu'on quitte l'appli.
const lockDelays = [0, 1, 5, 15];

/// Résultat d'un essai de code.
enum PinResult { ok, wrong, waiting }

/// Réglages de l'appli : le thème, qui suit le téléphone tant qu'on n'a rien choisi, et le code
/// d'ouverture.
class SettingsController extends ChangeNotifier {
  SettingsController(
    this._store, {
    DateTime Function()? clock,
    int pinIterations = defaultIterations,
    Biometrics biometrics = const NoBiometrics(),
  }) : _clock = clock ?? DateTime.now,
       _pinIterations = pinIterations,
       _biometrics = biometrics;

  final SettingsStore _store;
  final DateTime Function() _clock;
  final int _pinIterations;
  final Biometrics _biometrics;
  var _fingerprintAvailable = false;

  var _themeMode = ThemeMode.system;
  var _saved = <String, Object?>{};
  PinHash? _pin;
  var _failures = 0;
  DateTime? _waitUntil;

  ThemeMode get themeMode => _themeMode;

  /// Vrai quand un code d'ouverture est défini.
  bool get hasPin => _pin != null;

  /// Vrai quand le téléphone a une empreinte enregistrée.
  bool get fingerprintAvailable => _fingerprintAvailable;

  /// Vrai quand l'empreinte peut ouvrir l'appli : elle ne remplace pas le code, elle s'y ajoute.
  bool get fingerprintOn => hasPin && _fingerprintAvailable && _saved['fingerprint'] == true;

  /// Familles choisies par l'utilisateur pour des commerçants (clé de commerçant vers famille).
  Map<String, StatementCategory> get statementRules => rulesFromJson(_saved['statementRules']);

  /// Familles de dépenses créées par l'utilisateur (six au plus).
  List<CustomCategory> get customCategories => customCategoriesFromJson(_saved['customCategories']);

  /// Retient une famille de l'utilisateur, ou la retire quand [pCategory] est null pour [pSlot] ;
  /// les choix faits pour des commerçants vers une famille retirée sont oubliés.
  Future<void> setCustomCategory(StatementCategory pSlot, CustomCategory? pCategory) async {
    final vAll = [
      for (final vOther in customCategories)
        if (vOther.slot != pSlot) vOther,
      ?pCategory,
    ];
    _saved['customCategories'] = customCategoriesToJson(vAll);
    applyCustomCategories(vAll);
    if (pCategory == null) {
      final vRules = {...statementRules}..removeWhere((_, pValue) => pValue == pSlot);
      _saved['statementRules'] = rulesToJson(vRules);
      final vBudgets = {...statementBudgets}..remove(pSlot);
      _saved['statementBudgets'] = budgetsToJson(vBudgets);
    }
    notifyListeners();
    await _write();
  }

  /// Solde du compte saisi par l'utilisateur, en centimes ; null tant qu'il n'est pas donné. Sert à
  /// prévoir un découvert, et reste sur le téléphone.
  int? get accountBalanceCents {
    final vValue = _saved['accountBalance'];

    return vValue is int ? vValue : null;
  }

  Future<void> setAccountBalance(int pCents) async {
    _saved['accountBalance'] = pCents;
    notifyListeners();
    await _write();
  }

  /// Plafond mensuel par famille, en centimes.
  Map<StatementCategory, int> get statementBudgets => budgetsFromJson(_saved['statementBudgets']);

  /// Retient la famille d'un commerçant ; null revient au choix automatique.
  Future<void> setStatementRule(String pKey, StatementCategory? pCategory) async {
    final vRules = {...statementRules};
    if (pCategory == null) {
      vRules.remove(pKey);
    } else {
      vRules[pKey] = pCategory;
    }
    _saved['statementRules'] = rulesToJson(vRules);
    notifyListeners();
    await _write();
  }

  /// Plafonds proches ou dépassés le dernier mois lu, pour l'accueil.
  BudgetAlerts get budgetAlerts => BudgetAlerts.fromJson(_saved['budgetAlerts']);

  /// Garde les alertes du mois [pMonth] ; n'écrit rien quand elles n'ont pas changé.
  Future<void> setBudgetAlerts(BudgetAlerts pAlerts) async {
    final vJson = pAlerts.toJson();
    if (jsonEncode(_saved['budgetAlerts']) == jsonEncode(vJson)) {
      return;
    }
    _saved['budgetAlerts'] = vJson;
    notifyListeners();
    await _write();
  }

  /// Fixe le plafond mensuel d'une famille ; null ou 0 le retire.
  Future<void> setStatementBudget(StatementCategory pCategory, int? pCents) async {
    final vBudgets = {...statementBudgets};
    if (pCents == null || pCents <= 0) {
      vBudgets.remove(pCategory);
    } else {
      vBudgets[pCategory] = pCents;
    }
    _saved['statementBudgets'] = budgetsToJson(vBudgets);
    notifyListeners();
    await _write();
  }

  /// Fiches des proches (identité, adresse, téléphones), dans l'ordre de saisie.
  List<Person> get people => peopleFromJson(_saved['people']);

  /// Ajoute une fiche, ou remplace celle du même identifiant.
  Future<void> setPerson(Person pPerson) async {
    final vAll = people;
    final vIndex = vAll.indexWhere((vOther) => vOther.id == pPerson.id);
    if (vIndex >= 0) {
      vAll[vIndex] = pPerson;
    } else {
      vAll.add(pPerson);
    }
    _saved['people'] = peopleToJson(vAll);
    notifyListeners();
    await _write();
  }

  Future<void> removePerson(String pId) async {
    _saved['people'] = peopleToJson([
      for (final vPerson in people)
        if (vPerson.id != pId) vPerson,
    ]);
    notifyListeners();
    await _write();
  }

  /// Proches suivis en plus de « moi », dans l'ordre de création.
  List<Profile> get profiles => profilesFromJson(_saved['profiles']);

  /// Profil montré à l'écran : « moi » au départ, ou tous, ou un proche.
  ProfileView get profileView => ProfileView.fromSaved(_saved['profileView'], profiles);

  Future<void> setProfileView(ProfileView pView) async {
    _saved['profileView'] = pView.toSaved();
    notifyListeners();
    await _write();
  }

  /// Ajoute un proche, ou renomme celui du même identifiant.
  Future<void> setProfile(Profile pProfile) async {
    final vAll = profiles;
    final vIndex = vAll.indexWhere((vOther) => vOther.id == pProfile.id);
    if (vIndex >= 0) {
      vAll[vIndex] = pProfile;
    } else {
      vAll.add(pProfile);
    }
    _saved['profiles'] = profilesToJson(vAll);
    notifyListeners();
    await _write();
  }

  /// Retire un proche ; l'appelant rend ses éléments à « moi » avec `reassignOwner`.
  Future<void> removeProfile(String pId) async {
    final vView = profileView;
    _saved['profiles'] = profilesToJson([
      for (final vProfile in profiles)
        if (vProfile.id != pId) vProfile,
    ]);
    if (vView.ownerId == pId) {
      _saved['profileView'] = const ProfileView.only(Profile.meId).toSaved();
    }
    notifyListeners();
    await _write();
  }

  /// Voyages notés, dans l'ordre de saisie.
  List<Trip> get trips => tripsFromJson(_saved['trips']);

  /// Ajoute un voyage, ou remplace celui du même identifiant.
  Future<void> setTrip(Trip pTrip) async {
    final vAll = trips;
    final vIndex = vAll.indexWhere((vOther) => vOther.id == pTrip.id);
    if (vIndex >= 0) {
      vAll[vIndex] = pTrip;
    } else {
      vAll.add(pTrip);
    }
    _saved['trips'] = tripsToJson(vAll);
    notifyListeners();
    await _write();
  }

  Future<void> removeTrip(String pId) async {
    _saved['trips'] = tripsToJson([
      for (final vTrip in trips)
        if (vTrip.id != pId) vTrip,
    ]);
    notifyListeners();
    await _write();
  }

  String _formKey(String pFormId) => pFormId == 'savs' ? 'savs' : 'form_$pFormId';

  /// Réponses d'un formulaire à remplir (dossier SAVS, préparation MDPH), par identifiant de champ.
  Map<String, String> formAnswers(String pFormId) {
    final vSaved = _saved[_formKey(pFormId)];

    return {
      if (vSaved is Map<String, Object?>)
        for (final vEntry in vSaved.entries)
          if (vEntry.value is String) vEntry.key: vEntry.value! as String,
    };
  }

  /// Range les réponses données ; une réponse vide retire le champ.
  Future<void> setFormAnswers(String pFormId, Map<String, String> pAnswers) async {
    final vAll = {...formAnswers(pFormId), ...pAnswers}
      ..removeWhere((pKey, pValue) => pValue.trim().isEmpty);
    if (vAll.isEmpty) {
      _saved.remove(_formKey(pFormId));
    } else {
      _saved[_formKey(pFormId)] = vAll;
    }
    notifyListeners();
    await _write();
  }

  /// Réponses du dossier SAVS/SAMSAH.
  Map<String, String> get savsAnswers => formAnswers('savs');

  Future<void> setSavsAnswers(Map<String, String> pAnswers) => setFormAnswers('savs', pAnswers);

  /// Coffre d'identifiants : numéros à recopier dans les dossiers.
  List<VaultEntry> get vault => vaultFromJson(_saved['vault']);

  Future<void> setVaultEntry(VaultEntry pEntry) async {
    final vAll = vault;
    final vIndex = vAll.indexWhere((vOther) => vOther.id == pEntry.id);
    if (vIndex >= 0) {
      vAll[vIndex] = pEntry;
    } else {
      vAll.add(pEntry);
    }
    _saved['vault'] = vaultToJson(vAll);
    notifyListeners();
    await _write();
  }

  Future<void> removeVaultEntry(String pId) async {
    _saved['vault'] = vaultToJson([
      for (final vEntry in vault)
        if (vEntry.id != pId) vEntry,
    ]);
    notifyListeners();
    await _write();
  }

  /// Objectifs d'épargne.
  List<SavingsGoal> get goals => goalsFromJson(_saved['goals']);

  Future<void> setGoal(SavingsGoal pGoal) async {
    final vAll = goals;
    final vIndex = vAll.indexWhere((vOther) => vOther.id == pGoal.id);
    if (vIndex >= 0) {
      vAll[vIndex] = pGoal;
    } else {
      vAll.add(pGoal);
    }
    _saved['goals'] = goalsToJson(vAll);
    notifyListeners();
    await _write();
  }

  Future<void> removeGoal(String pId) async {
    _saved['goals'] = goalsToJson([
      for (final vGoal in goals)
        if (vGoal.id != pId) vGoal,
    ]);
    notifyListeners();
    await _write();
  }

  /// Valeur brute d'une clé de réglage, pour les fonctions qui rangent leur propre liste.
  Object? rawSetting(String pKey) => _saved[pKey];

  /// Range [pValue] sous [pKey] et prévient les écrans.
  Future<void> setRawSetting(String pKey, Object? pValue) async {
    _saved[pKey] = pValue;
    notifyListeners();
    await _write();
  }

  /// Logements loués : logements, loyers et dépenses.
  RentalData get rental => RentalData.fromJson(_saved['rental']);

  Future<void> setRental(RentalData pData) async {
    _saved['rental'] = pData.toJson();
    notifyListeners();
    await _write();
  }

  /// Travaux à prévoir dans la maison.
  List<HomeWork> get homeWorks => worksFromJson(_saved['homeWorks']);

  Future<void> setHomeWork(HomeWork pWork) async {
    final vAll = homeWorks;
    final vIndex = vAll.indexWhere((vOther) => vOther.id == pWork.id);
    if (vIndex >= 0) {
      vAll[vIndex] = pWork;
    } else {
      vAll.add(pWork);
    }
    _saved['homeWorks'] = worksToJson(vAll);
    notifyListeners();
    await _write();
  }

  Future<void> removeHomeWork(String pId) async {
    _saved['homeWorks'] = worksToJson([
      for (final vWork in homeWorks)
        if (vWork.id != pId) vWork,
    ]);
    notifyListeners();
    await _write();
  }

  /// Âge, en années, à partir duquel un équipement est signalé comme ancien.
  int get equipmentYears {
    final vSaved = _saved['equipmentYears'];

    return vSaved is int && vSaved > 0 ? vSaved : 10;
  }

  Future<void> setEquipmentYears(int pYears) async {
    _saved['equipmentYears'] = pYears;
    notifyListeners();
    await _write();
  }

  /// Familles dont les rappels sont coupés.
  Set<DueFamily> get mutedFamilies {
    final vSaved = _saved['muted'];

    return {
      if (vSaved is List<Object?>)
        for (final vFamily in DueFamily.values)
          if (vSaved.contains(vFamily.name)) vFamily,
    };
  }

  Future<void> setFamilyMuted(DueFamily pFamily, {required bool pMuted}) async {
    final vAll = mutedFamilies;
    pMuted ? vAll.add(pFamily) : vAll.remove(pFamily);
    _saved['muted'] = [for (final vFamily in vAll) vFamily.name];
    notifyListeners();
    await _write();
  }

  /// Cartes de l'accueil dans l'ordre choisi.
  List<HomeCard> get homeCards => orderedCards(_saved['homeCards']);

  /// Cartes de l'accueil masquées.
  Set<HomeCard> get hiddenHomeCards => hiddenCards(_saved['homeHidden']);

  Future<void> setHomeCards(List<HomeCard> pOrder, Set<HomeCard> pHidden) async {
    _saved['homeCards'] = [for (final vCard in pOrder) vCard.name];
    _saved['homeHidden'] = [for (final vCard in pHidden) vCard.name];
    notifyListeners();
    await _write();
  }

  /// Jour jusqu'auquel les rappels sont en pause (vacances), compris ; nul sans pause.
  DateTime? get pausedUntil {
    final vSaved = _saved['pausedUntil'];

    return vSaved is String ? DateTime.tryParse(vSaved) : null;
  }

  Future<void> setPausedUntil(DateTime? pDay) async {
    if (pDay == null) {
      _saved.remove('pausedUntil');
    } else {
      _saved['pausedUntil'] = DateTime(pDay.year, pDay.month, pDay.day).toIso8601String();
    }
    notifyListeners();
    await _write();
  }

  /// Montants masqués à l'écran (désactivé au départ) : voir `hideAmounts`.
  bool get amountsHidden => _saved['hideAmounts'] == true;

  Future<void> setAmountsHidden({required bool pOn}) async {
    _saved['hideAmounts'] = pOn;
    hideAmounts = pOn;
    notifyListeners();
    await _write();
  }

  /// Journal détaillé : les lignes très fines sont notées aussi (désactivé au départ).
  bool get detailedLog => _saved['detailedLog'] == true;

  Future<void> setDetailedLog({required bool pOn}) async {
    _saved['detailedLog'] = pOn;
    ActivityLog.detailed = pOn;
    notifyListeners();
    await _write();
  }

  /// Noms des réglages rangés (jamais leurs valeurs), pour le rapport de problème.
  List<String> get savedKeys => [
    for (final vKey in _saved.keys)
      if (!vKey.startsWith('pin')) vKey,
  ]..sort();

  /// Taille du texte par rapport à celle du téléphone (1,0 par défaut).
  double get textScale => normalizeTextScale(_saved['textScale']);

  Future<void> setTextScale(double pScale) async {
    _saved['textScale'] = normalizeTextScale(pScale);
    notifyListeners();
    await _write();
  }

  /// Langue de l'appli : « system », « fr » ou « en ».
  String get language => normalizeLanguage(_saved['language']);

  Future<void> setLanguage(String pLanguage) async {
    _saved['language'] = normalizeLanguage(pLanguage);
    notifyListeners();
    await _write();
  }

  /// Heure à laquelle sonnent les rappels d'échéance (9 h par défaut).
  int get reminderHour {
    final vSaved = _saved['reminderHour'];

    return vSaved is int && vSaved >= 0 && vSaved < 24 ? vSaved : 9;
  }

  Future<void> setReminderHour(int pHour) async {
    _saved['reminderHour'] = pHour;
    notifyListeners();
    await _write();
  }

  /// Heures de rappel choisies par famille ; une famille absente suit l'heure générale.
  Map<DueFamily, int> get familyHours {
    final vSaved = _saved['familyHours'];
    final rMap = <DueFamily, int>{};
    if (vSaved is Map) {
      for (final vFamily in DueFamily.values) {
        final vHour = vSaved[vFamily.name];
        if (vHour is int && vHour >= 0 && vHour < 24) {
          rMap[vFamily] = vHour;
        }
      }
    }

    return rMap;
  }

  /// Fixe l'heure d'une famille ; `null` la remet sur l'heure générale.
  Future<void> setFamilyHour(DueFamily pFamily, int? pHour) async {
    final vNext = {for (final vEntry in familyHours.entries) vEntry.key.name: vEntry.value};
    if (pHour == null) {
      vNext.remove(pFamily.name);
    } else {
      vNext[pFamily.name] = pHour;
    }
    _saved['familyHours'] = vNext;
    notifyListeners();
    await _write();
  }

  /// Voitures du foyer : contrôle technique, pneus et pleins.
  List<Car> get cars => carsFromJson(_saved['cars']);

  Future<void> setCars(List<Car> pCars) async {
    _saved['cars'] = carsToJson(pCars);
    notifyListeners();
    await _write();
  }

  /// Compteurs d'eau, d'électricité et de gaz, avec leurs relevés.
  /// Sinistres suivis, le plus récent en premier.
  List<Incident> get incidents => incidentsFromJson(_saved['incidents']);

  Future<void> setIncidents(List<Incident> pIncidents) async {
    _saved['incidents'] = incidentsToJson(pIncidents);
    notifyListeners();
    await _write();
  }

  /// Reçus fiscaux (dons, emploi à domicile, garde d'enfant), le plus récent en premier.
  List<TaxReceipt> get taxReceipts => receiptsFromJson(_saved['taxReceipts']);

  Future<void> setTaxReceipts(List<TaxReceipt> pReceipts) async {
    _saved['taxReceipts'] = receiptsToJson(pReceipts);
    notifyListeners();
    await _write();
  }

  /// Acompte mensuel du prélèvement à la source sur les loyers, en centimes ; 0 sans acompte.
  int get taxInstallmentCents {
    final vValue = _saved['taxInstallment'];

    return vValue is int && vValue > 0 ? vValue : 0;
  }

  Future<void> setTaxInstallmentCents(int pCents) async {
    _saved['taxInstallment'] = pCents < 0 ? 0 : pCents;
    notifyListeners();
    await _write();
  }

  /// Revenu fiscal de référence lu sur l'avis d'impôt, en centimes ; 0 s'il n'est pas noté.
  int get taxIncomeCents {
    final vValue = _saved['taxIncome'];

    return vValue is int && vValue > 0 ? vValue : 0;
  }

  /// Nombre de parts lu sur l'avis d'impôt ; 0 s'il n'est pas noté.
  double get taxParts {
    final vValue = _saved['taxParts'];

    return vValue is num && vValue > 0 ? vValue.toDouble() : 0;
  }

  Future<void> setTaxNotice({required int pIncomeCents, required double pParts}) async {
    _saved['taxIncome'] = pIncomeCents < 0 ? 0 : pIncomeCents;
    _saved['taxParts'] = pParts < 0 ? 0 : pParts;
    notifyListeners();
    await _write();
  }

  /// Taux de prélèvement à la source du foyer, en pourcent ; 0 s'il n'est pas noté.
  double get taxRatePercent {
    final vValue = _saved['taxRate'];

    return vValue is num && vValue > 0 ? vValue.toDouble() : 0;
  }

  Future<void> setTaxRatePercent(double pRate) async {
    _saved['taxRate'] = pRate < 0 ? 0 : pRate;
    notifyListeners();
    await _write();
  }

  /// Taux de prélèvement du conjoint, en pourcent ; 0 s'il n'est pas noté.
  double get taxRateSpousePercent {
    final vValue = _saved['taxRateSpouse'];

    return vValue is num && vValue > 0 ? vValue.toDouble() : 0;
  }

  /// Part des loyers qui revient au conjoint, de 0 à 100 %.
  double get taxSpouseSharePercent {
    final vValue = _saved['taxSpouseShare'];

    return vValue is num ? vValue.toDouble().clamp(0, 100).toDouble() : 0;
  }

  Future<void> setTaxSpouse({required double pRate, required double pSharePercent}) async {
    _saved['taxRateSpouse'] = pRate < 0 ? 0 : pRate;
    _saved['taxSpouseShare'] = pSharePercent.clamp(0, 100).toDouble();
    notifyListeners();
    await _write();
  }

  /// Soins en attente de remboursement ou remboursés, le plus récent en premier.
  List<HealthClaim> get claims => claimsFromJson(_saved['claims']);

  Future<void> setClaims(List<HealthClaim> pClaims) async {
    _saved['claims'] = claimsToJson(pClaims);
    notifyListeners();
    await _write();
  }

  List<Meter> get meters => metersFromJson(_saved['meters']);

  Future<void> setMeters(List<Meter> pMeters) async {
    _saved['meters'] = metersToJson(pMeters);
    notifyListeners();
    await _write();
  }

  /// Zone de la date limite de déclaration (selon le département du foyer), null avant le choix.
  DeclarationZone? get taxZone {
    final vSaved = _saved['taxZone'];

    return DeclarationZone.values.where((pZone) => pZone.name == vSaved).firstOrNull;
  }

  /// Étapes cochées de la liste « avant de déclarer » pour [pYear].
  Set<DeclarationStep> declarationChecks(int pYear) => checkedSteps(_saved['declChecks'], pYear);

  Future<void> setDeclarationCheck(
    int pYear,
    DeclarationStep pStep, {
    required bool pChecked,
  }) async {
    _saved['declChecks'] = withStep(_saved['declChecks'], pYear, pStep, pChecked: pChecked);
    notifyListeners();
    await _write();
  }

  Future<void> setTaxZone(DeclarationZone pZone) async {
    _saved['taxZone'] = pZone.name;
    notifyListeners();
    await _write();
  }

  /// Jours sans réponse avant que la démarche propose une relance (15 par défaut).
  int get followUpDays {
    final vSaved = _saved['followUpDays'];

    return vSaved is int && vSaved > 0 ? vSaved : 15;
  }

  Future<void> setFollowUpDays(int pDays) async {
    _saved['followUpDays'] = pDays;
    notifyListeners();
    await _write();
  }

  /// Vrai quand une notification prévient qu'une démarche sans réponse est à relancer.
  bool get followUpNotify => _saved['followUpNotify'] != false;

  Future<void> setFollowUpNotify({required bool pOn}) async {
    _saved['followUpNotify'] = pOn;
    notifyListeners();
    await _write();
  }

  /// Vrai quand le mot de bienvenue a été fermé.
  bool get helpSeen => _saved['helpSeen'] == true;

  Future<void> setHelpSeen() async {
    _saved['helpSeen'] = true;
    notifyListeners();
    await _write();
  }

  /// Clés des réglages qui partent dans la sauvegarde chiffrée : tout ce que l'utilisateur a saisi,
  /// jamais le code, l'empreinte ni le thème.
  static const backupKeys = [
    'people',
    'profiles',
    'trips',
    'savs',
    'form_mdph',
    'vault',
    'goals',
    'muted',
    'homeCards',
    'homeHidden',
    'homeWorks',
    'equipmentYears',
    'followUpDays',
    'followUpNotify',
    'payslips',
    'payslipLeave',
    'payslipMinBase',
    'declarations',
    'statementBudgets',
    'statementRules',
    'customCategories',
    'rental',
    'cars',
    'taxZone',
    'declChecks',
    'meters',
    'incidents',
    'taxReceipts',
    'taxInstallment',
    'taxIncome',
    'taxParts',
    'taxRate',
    'taxRateSpouse',
    'taxSpouseShare',
    'claims',
    'deletedItems',
  ];

  /// Éléments supprimés (identifiant → jour), gardés six mois : la synchronisation les retire des
  /// autres appareils.
  Map<String, DateTime> get deletedItems => deletedFromJson(_saved['deletedItems']);

  Future<void> noteItemDeleted(String pId, DateTime pWhen) =>
      setDeletedItems({...deletedItems, pId: pWhen}, pWhen);

  /// Remplace la liste des suppressions notées ; celles qui datent de plus de six mois partent.
  Future<void> setDeletedItems(Map<String, DateTime> pDeleted, DateTime pNow) async {
    final vKept = pruneDeleted(pDeleted, pNow);
    if (vKept.isEmpty) {
      _saved.remove('deletedItems');
    } else {
      _saved['deletedItems'] = deletedToJson(vKept);
    }
    await _write();
  }

  /// Les données saisies, prêtes pour la sauvegarde chiffrée.
  Map<String, Object?> get backupData => {
    for (final vKey in backupKeys)
      if (_saved[vKey] != null) vKey: _saved[vKey],
  };

  /// Remet les données d'une sauvegarde ; seules les clés connues sont lues.
  Future<void> restoreBackupData(Object? pData) async {
    if (pData is! Map<String, Object?>) {
      return;
    }
    for (final vKey in backupKeys) {
      if (pData[vKey] != null) {
        _saved[vKey] = pData[vKey];
      }
    }
    notifyListeners();
    await _write();
  }

  /// Bulletins de paie saisis, du plus ancien au plus récent.
  List<PayslipFacts> get payslips => payslipsFromJson(_saved['payslips']);

  /// Ajoute un bulletin, ou remplace celui du même mois et du même profil.
  Future<void> setPayslip(PayslipFacts pSlip) async {
    final vSlips = [
      for (final vOther in payslips)
        if (vOther.period != pSlip.period || vOther.ownerId != pSlip.ownerId) vOther,
      pSlip,
    ];
    _saved['payslips'] = payslipsToJson(vSlips);
    notifyListeners();
    await _write();
  }

  /// Retire le bulletin d'un mois, celui du profil [pOwnerId] (« moi » par défaut).
  Future<void> removePayslip(DateTime pPeriod, {String pOwnerId = ''}) async {
    _saved['payslips'] = payslipsToJson([
      for (final vSlip in payslips)
        if (vSlip.period != DateTime(pPeriod.year, pPeriod.month) || vSlip.ownerId != pOwnerId)
          vSlip,
    ]);
    notifyListeners();
    await _write();
  }

  /// Déclarations trimestrielles faites, de la plus récente à la plus ancienne.
  List<DeclarationRecord> get declarations => declarationsFromJson(_saved['declarations']);

  /// Note une déclaration faite, ou remplace celle du même trimestre.
  Future<void> addDeclaration(DeclarationRecord pRecord) async {
    _saved['declarations'] = declarationsToJson([
      pRecord,
      for (final vOther in declarations)
        if (vOther.firstMonth != pRecord.firstMonth) vOther,
    ]);
    notifyListeners();
    await _write();
  }

  /// Retire la déclaration notée pour le trimestre qui commence au mois [pFirstMonth].
  Future<void> removeDeclaration(DateTime pFirstMonth) async {
    _saved['declarations'] = declarationsToJson([
      for (final vOther in declarations)
        if (vOther.firstMonth != DateTime(pFirstMonth.year, pFirstMonth.month)) vOther,
    ]);
    notifyListeners();
    await _write();
  }

  /// Droit annuel aux congés pour le contrôle de paie, en centièmes de jour (25 jours = 2500).
  int get payslipLeaveCenti {
    final vSaved = _saved['payslipLeave'];

    return vSaved is int && vSaved > 0 ? vSaved : 2500;
  }

  /// Salaire de base mensuel minimal de la convention, en centimes ; null tant qu'il n'est pas saisi.
  int? get payslipMinimumBase {
    final vSaved = _saved['payslipMinBase'];

    return vSaved is int && vSaved > 0 ? vSaved : null;
  }

  /// Règle les deux seuils du contrôle de paie ; un droit nul ou absent revient à 25 jours, un
  /// minimum nul ou absent le retire.
  Future<void> setPayslipLimits({int? pLeaveCenti, int? pMinimumBaseCents}) async {
    if (pLeaveCenti == null || pLeaveCenti <= 0) {
      _saved.remove('payslipLeave');
    } else {
      _saved['payslipLeave'] = pLeaveCenti;
    }
    if (pMinimumBaseCents == null || pMinimumBaseCents <= 0) {
      _saved.remove('payslipMinBase');
    } else {
      _saved['payslipMinBase'] = pMinimumBaseCents;
    }
    notifyListeners();
    await _write();
  }

  /// Minutes passées hors de l'appli avant que le code soit redemandé : 0, 1, 5 ou 15.
  int get lockMinutes {
    final vSaved = _saved['lockMinutes'];

    return vSaved is int && lockDelays.contains(vSaved) ? vSaved : 1;
  }

  /// Règle le délai de verrouillage ; une valeur hors de [lockDelays] est ignorée.
  Future<void> setLockMinutes(int pMinutes) async {
    if (!lockDelays.contains(pMinutes)) {
      return;
    }
    _saved['lockMinutes'] = pMinutes;
    notifyListeners();
    await _write();
  }

  /// Secondes d'attente qu'il reste avant un nouvel essai ; 0 quand on peut essayer.
  int get waitSeconds {
    final vUntil = _waitUntil;
    if (vUntil == null) {
      return 0;
    }
    final vLeft = vUntil.difference(_clock()).inSeconds + 1;

    return vLeft > 0 ? vLeft : 0;
  }

  Future<void> load() async {
    _saved = {...await _store.load()};
    applyCustomCategories(customCategories);
    _written = {for (final vEntry in _saved.entries) vEntry.key: jsonEncode(vEntry.value)};
    ActivityLog.detailed = _saved['detailedLog'] == true;
    hideAmounts = _saved['hideAmounts'] == true;
    _themeMode = ThemeMode.values.firstWhere(
      (pMode) => pMode.name == _saved['theme'],
      orElse: () => ThemeMode.system,
    );
    _pin = PinHash.fromJson(_saved['pin']);
    _fingerprintAvailable = await _biometrics.available();
    final vFailures = _saved['pinFails'];
    _failures = vFailures is int ? vFailures : 0;
    // Fermer l'appli ne remet pas le compteur à zéro : l'attente repart de son début
    final vWait = lockoutAfter(_failures);
    _waitUntil = vWait == Duration.zero ? null : _clock().add(vWait);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode pMode) async {
    _themeMode = pMode;
    notifyListeners();
    _saved['theme'] = pMode.name;
    await _write();
  }

  /// Définit ou change le code ; rend faux quand ce n'est pas un code de 4 à 8 chiffres.
  Future<bool> setPin(String pPin) async {
    if (!isValidPin(pPin)) {
      return false;
    }
    _pin = await hashPin(pPin, pIterations: _pinIterations);
    _failures = 0;
    _waitUntil = null;
    _saved['pin'] = _pin!.toJson();
    _saved.remove('pinFails');
    notifyListeners();
    await _write();

    return true;
  }

  /// Active ou coupe l'empreinte. L'activer demande une vérification tout de suite, pour ne pas
  /// compter sur une empreinte que le téléphone refuserait ; rend faux quand elle échoue.
  Future<bool> setFingerprint(bool pOn, String pReason) async {
    if (pOn) {
      if (!hasPin || !_fingerprintAvailable || !await _biometrics.authenticate(pReason)) {
        return false;
      }
      _saved['fingerprint'] = true;
    } else {
      _saved.remove('fingerprint');
    }
    notifyListeners();
    await _write();

    return true;
  }

  /// Demande l'empreinte pour ouvrir l'appli ; faux quand elle n'est pas activée ou échoue.
  Future<bool> tryFingerprint(String pReason) async =>
      fingerprintOn && await _biometrics.authenticate(pReason);

  /// Retire le code d'ouverture, et l'empreinte avec lui.
  Future<void> clearPin() async {
    _saved.remove('fingerprint');
    _pin = null;
    _failures = 0;
    _waitUntil = null;
    _saved.remove('pin');
    _saved.remove('pinFails');
    notifyListeners();
    await _write();
  }

  /// Essaie un code. Après cinq échecs, une attente croissante est imposée ; le compte d'échecs est
  /// rangé, donc fermer l'appli ne le remet pas à zéro.
  Future<PinResult> tryPin(String pPin) async {
    final vPin = _pin;
    if (vPin == null) {
      return PinResult.ok;
    }
    if (waitSeconds > 0) {
      return PinResult.waiting;
    }
    if (await verifyPin(vPin, pPin)) {
      if (_failures != 0) {
        _failures = 0;
        _saved.remove('pinFails');
        await _write();
      }

      return PinResult.ok;
    }
    _failures++;
    final vWait = lockoutAfter(_failures);
    _waitUntil = vWait == Duration.zero ? null : _clock().add(vWait);
    _saved['pinFails'] = _failures;
    await _write();
    notifyListeners();

    return PinResult.wrong;
  }

  /// Valeurs rangées lors de la dernière écriture, pour dire quels réglages ont changé.
  Map<String, String> _written = {};

  /// Noms des réglages qui ont changé depuis la dernière écriture (jamais leurs valeurs ; le code
  /// et ses échecs se disent « verrou »).
  List<String> _changedKeys() {
    final vNow = {for (final vEntry in _saved.entries) vEntry.key: jsonEncode(vEntry.value)};
    final vKeys = {
      for (final vKey in {...vNow.keys, ..._written.keys})
        if (vNow[vKey] != _written[vKey]) vKey.startsWith('pin') ? 'verrou' : vKey,
    }.toList()..sort();
    _written = vNow;

    return vKeys;
  }

  Future<void> _write() async {
    if (ConsultationMode.active) {
      return;
    }
    try {
      await _store.save(_saved);
      final vChanged = _changedKeys();
      if (vChanged.isNotEmpty) {
        noteActivity('reglages', 'Réglages changés : ${vChanged.join(', ')}');
      }
    } on Object catch (pError) {
      // Le choix reste valable jusqu'à la fermeture de l'appli
      developer.log('Réglages non rangés : $pError', name: 'jalon.reglages');
      noteActivity(
        'reglages',
        'Réglages non rangés : ${pError.runtimeType}',
        pLevel: LogLevel.error,
      );
    }
  }
}
