/// Rappels des papiers d'un dossier, marqués du nom de la personne : fin de validité d'une pièce
/// d'identité (trois mois puis un mois avant) et démarche à faire pour une date.
library;

import 'identity_documents.dart';
import 'papers.dart';

enum PaperReminderKind { identityExpiry, todoDue, rightStep }

class PaperReminder {
  const PaperReminder({
    required this.at,
    required this.kind,
    required this.person,
    required this.days,
    this.identity,
    this.title = '',
    this.years = 0,
  });

  /// Moment de la notification, heure locale.
  final DateTime at;
  final PaperReminderKind kind;

  /// Nom du dossier : la personne dont c'est le papier.
  final String person;

  /// Jours restants avant la date à ce moment-là.
  final int days;

  /// Pièce concernée, pour un rappel de fin de validité.
  final IdentityKind? identity;

  /// Titre de la démarche, pour un rappel de démarche.
  final String title;

  /// Années d'ancienneté du palier, pour un rappel de droits.
  final int years;

  @override
  bool operator ==(Object other) =>
      other is PaperReminder &&
      other.at == at &&
      other.kind == kind &&
      other.person == person &&
      other.days == days &&
      other.identity == identity &&
      other.title == title &&
      other.years == years;

  @override
  int get hashCode => Object.hash(at, kind, person, days, identity, title, years);
}

/// Jours avant la date d'une démarche où elle est rappelée.
const todoRemindDays = [3, 0];

/// Rappels à poser pour les pièces d'identité [pIdentities] et les démarches [pTodos] de [pFolders],
/// à [pHour] heures ; ceux déjà passés et les démarches faites sont écartés. Les plus proches
/// d'abord, [pMax] au plus.
List<PaperReminder> paperReminders({
  required List<PaperFolder> pFolders,
  required List<IdentityDocument> pIdentities,
  required List<PaperTodo> pTodos,
  required DateTime pNow,
  int pHour = 9,
  int pMax = 30,
}) {
  final vNames = {for (final vFolder in pFolders) vFolder.id: vFolder.name};
  final rList = <PaperReminder>[];
  void add(DateTime pDate, int pDays, PaperReminder Function(DateTime pAt) pMake) {
    final vAt = DateTime(pDate.year, pDate.month, pDate.day - pDays, pHour);
    if (vAt.isAfter(pNow)) {
      rList.add(pMake(vAt));
    }
  }

  for (final vDocument in pIdentities) {
    final vExpires = vDocument.expires;
    final vName = vNames[vDocument.folderId];
    if (vExpires == null || vName == null) {
      continue;
    }
    for (final vDays in identityRemindDays) {
      add(
        vExpires,
        vDays,
        (pAt) => PaperReminder(
          at: pAt,
          kind: PaperReminderKind.identityExpiry,
          person: vName,
          days: vDays,
          identity: vDocument.kind,
        ),
      );
    }
  }
  for (final vTodo in pTodos) {
    final vDue = vTodo.due;
    final vName = vNames[vTodo.folderId];
    if (vDue == null || vTodo.done || vName == null) {
      continue;
    }
    for (final vDays in todoRemindDays) {
      add(
        vDue,
        vDays,
        (pAt) => PaperReminder(
          at: pAt,
          kind: PaperReminderKind.todoDue,
          person: vName,
          days: vDays,
          title: vTodo.title,
        ),
      );
    }
  }
  rList.sort((pA, pB) => pA.at.compareTo(pB.at));

  return rList.length > pMax ? rList.sublist(0, pMax) : rList;
}
