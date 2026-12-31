import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/follow_up_reminders.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/reminders.dart';
import 'package:jalon/logic/sunday_summary.dart';
import 'package:jalon/notify/reminder_scheduler.dart';
import 'package:jalon/storage/proof_store.dart';
import 'package:jalon/logic/paper_reminders.dart';

/// Date fixe des tests : le 6 décembre 2026, 10 h.
final fixedNow = DateTime(2026, 12, 6, 10);

/// Abonnement fictif : 13,99 € par mois, renouvelé le 20 décembre 2026.
JalonItem sampleSubscription({
  String pId = 'a',
  String pName = 'Streaming test',
  bool pStopped = false,
  int? pNoticeDays,
}) => JalonItem(
  id: pId,
  family: DueFamily.subscription,
  name: pName,
  stopped: pStopped,
  amountCents: 1399,
  period: BillingPeriod.monthly,
  renewal: DateTime(2026, 12, 20),
  noticeDays: pNoticeDays,
);

/// Entretien fictif tous les 12 mois, fait le 1er décembre 2025 : en retard de 5 jours.
JalonItem sampleUpkeep({String pId = 'u', String pName = 'Chaudière test', int? pEveryKm}) =>
    JalonItem(
      id: pId,
      family: DueFamily.upkeep,
      name: pName,
      remindDays: const [7, 1],
      everyMonths: 12,
      everyKm: pEveryKm,
      history: [DoneEntry(date: DateTime(2025, 12, 1), km: pEveryKm == null ? null : 40000)],
    );

/// Garantie fictive de 12 mois, achetée le 20 décembre 2025 : finit dans 14 jours.
JalonItem sampleWarranty({String pId = 'w', String pName = 'Lave-linge test'}) => JalonItem(
  id: pId,
  family: DueFamily.warranty,
  name: pName,
  remindDays: JalonItem.warrantyRemindDays,
  purchased: DateTime(2025, 12, 20),
  warrantyMonths: 12,
);

/// Programmeur qui note ce qu'on lui demande, sans toucher au téléphone.
class FakeScheduler implements ReminderScheduler {
  var permissionAsked = 0;
  final calls = <List<PlannedReminder>>[];
  final followUpCalls = <List<FollowUpReminder>>[];
  final paperCalls = <List<PaperReminder>>[];
  final summaryCalls = <List<SundaySummary>>[];
  bool failNext = false;

  @override
  Future<void> requestPermission() async => permissionAsked++;

  @override
  Future<void> replaceAll(
    List<PlannedReminder> pReminders, {
    List<FollowUpReminder> pFollowUps = const [],
    List<PaperReminder> pPapers = const [],
    List<SundaySummary> pSummaries = const [],
  }) async {
    if (failNext) {
      failNext = false;
      throw StateError('Programmation impossible');
    }
    calls.add(pReminders);
    followUpCalls.add(pFollowUps);
    paperCalls.add(pPapers);
    summaryCalls.add(pSummaries);
  }
}

/// Photos en mémoire : [next] est le nom rendu par le prochain ajout (null : l'utilisateur renonce).
class MemoryProofStore implements ProofStore {
  MemoryProofStore({this.next = 'photo.jpg'});

  String? next;
  final names = <String>{};
  final removed = <String>[];
  final sources = <ProofSource>[];
  final restored = <String, Uint8List>{};

  /// Texte rendu par la lecture d'une photo (null : rien de lisible).
  String? text;

  /// Image d'un seul pixel, assez pour que l'écran dessine une miniature.
  static final _pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
  );

  @override
  Future<String?> add(String pItemId, ProofSource pSource) async {
    sources.add(pSource);
    final vName = next;
    if (vName != null) {
      names.add(vName);
    }

    return vName;
  }

  /// Noms que « plusieurs PDF » rend, dans l'ordre.
  final batch = <String>[];

  @override
  Future<List<(String, String)>> addPdfs(String Function() pNewId) async {
    final rKept = <(String, String)>[];
    for (final vName in batch) {
      names.add(vName);
      rKept.add((pNewId(), vName));
    }

    return rKept;
  }

  @override
  Future<List<(String, String)>> addFileBytes(
    String Function() pNewId,
    List<Uint8List> pFiles,
  ) async {
    final rKept = <(String, String)>[];
    for (var vAt = 0; vAt < pFiles.length; vAt++) {
      final vName = 'pc-$vAt.pdf';
      names.add(vName);
      rKept.add((pNewId(), vName));
    }

    return rKept;
  }

  @override
  ImageProvider? image(String pName) => names.contains(pName) ? MemoryImage(_pixel) : null;

  /// Empreintes rendues par [digest] ; à défaut, le contenu enregistré ou le nom du fichier.
  final digests = <String, String>{};

  @override
  Future<String?> digest(String pName) async => !names.contains(pName)
      ? null
      : (digests[pName] ?? (restored[pName] == null ? pName : '${restored[pName]}'));

  /// Tailles rendues par [sizeOf] ; à défaut, celle de la pièce enregistrée ou de l'image d'un pixel.
  final sizes = <String, int>{};

  @override
  Future<int?> sizeOf(String pName) async =>
      !names.contains(pName) ? null : (sizes[pName] ?? restored[pName]?.length ?? _pixel.length);

  @override
  Future<Uint8List?> read(String pName) async =>
      names.contains(pName) ? (restored[pName] ?? _pixel) : null;

  @override
  Future<String?> readText(String pName) async => names.contains(pName) ? text : null;

  /// Noms dont le texte a été demandé pour la recherche, dans l'ordre.
  final searched = <String>[];

  @override
  Future<String?> searchText(String pName) async {
    searched.add(pName);

    return names.contains(pName) ? text : null;
  }

  @override
  Future<String?> readPhoto(ProofSource pSource) async {
    sources.add(pSource);

    return text;
  }

  @override
  Future<void> put(String pName, Uint8List pBytes) async {
    names.add(pName);
    restored[pName] = pBytes;
  }

  @override
  Future<void> remove(String pName) async {
    names.remove(pName);
    removed.add(pName);
  }
}
