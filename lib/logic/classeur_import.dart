/// Point du Classeur : lecture de `jalon-papiers.json`, écrit par l'outil du PC (`tool/classeur`),
/// et rapprochement avec les dossiers de Jalon. Un document rangé sur le PC devient un papier en
/// main, sans photo ; ceux déjà notés ne sont pas doublés. Une personne du Classeur se retrouve par
/// le nom de son dossier, sans tenir compte des accents ni des majuscules.
library;

import 'dart:convert';

import 'papers.dart';

const classeurFormat = 'jalon-papiers';
const classeurVersion = 1;

/// Un document rangé par le Classeur.
class ClasseurDocument {
  const ClasseurDocument({
    required this.person,
    required this.kind,
    required this.period,
    this.issuer,
    this.amountCents,
  });

  final String person;
  final PaperKind kind;
  final DateTime period;
  final String? issuer;
  final int? amountCents;
}

/// Un papier que le Classeur attendait et n'a pas trouvé.
class ClasseurMissing {
  const ClasseurMissing({required this.person, required this.kind, required this.period});

  final String person;
  final PaperKind kind;
  final DateTime period;
}

/// Contenu du fichier d'échange.
class ClasseurExchange {
  const ClasseurExchange({this.generated, this.documents = const [], this.missing = const []});

  final DateTime? generated;
  final List<ClasseurDocument> documents;
  final List<ClasseurMissing> missing;

  /// Relit le fichier ; null quand ce n'est pas un point du Classeur dans une version connue. Un
  /// document sans type connu, sans personne ou sans période est laissé de côté.
  static ClasseurExchange? parse(String pText) {
    Object? vJson;
    try {
      vJson = jsonDecode(pText);
    } on FormatException {
      return null;
    }
    if (vJson is! Map<String, Object?> ||
        vJson['format'] != classeurFormat ||
        vJson['version'] != classeurVersion) {
      return null;
    }
    final vGenerated = vJson['genere'];
    final vDocuments = <ClasseurDocument>[];
    for (final vRaw in _list(vJson['documents'])) {
      final vPerson = vRaw['personne'];
      final vKind = PaperKind.fromName(vRaw['type']);
      final vPeriod = classeurPeriod(vRaw['periode'], vKind);
      final vIssuer = vRaw['emetteur'];
      final vAmount = vRaw['montant'];
      if (vPerson is String && vKind != null && vPeriod != null) {
        vDocuments.add(
          ClasseurDocument(
            person: vPerson,
            kind: vKind,
            period: vPeriod,
            issuer: vIssuer is String ? vIssuer : null,
            amountCents: vAmount is int ? vAmount : null,
          ),
        );
      }
    }
    final vMissing = <ClasseurMissing>[];
    for (final vRaw in _list(vJson['manquants'])) {
      final vPerson = vRaw['personne'];
      final vKind = PaperKind.fromName(vRaw['type']);
      final vPeriod = classeurPeriod(vRaw['periode'], vKind);
      if (vPerson is String && vKind != null && vPeriod != null) {
        vMissing.add(ClasseurMissing(person: vPerson, kind: vKind, period: vPeriod));
      }
    }

    return ClasseurExchange(
      generated: vGenerated is String ? DateTime.tryParse(vGenerated) : null,
      documents: vDocuments,
      missing: vMissing,
    );
  }

  static List<Map<String, Object?>> _list(Object? pRaw) => [
    if (pRaw is List<Object?>)
      for (final vItem in pRaw)
        if (vItem is Map<String, Object?>) vItem,
  ];
}

/// Période écrite par le Classeur : « 2026-03 » pour un mois, « 2026 » pour une année, ramenée
/// comme dans Jalon (janvier pour un papier annuel) ; null si illisible.
DateTime? classeurPeriod(Object? pRaw, PaperKind? pKind) {
  if (pRaw is! String || pKind == null) {
    return null;
  }
  final vMatch = RegExp(r'^(\d{4})(?:-(\d{2}))?$').firstMatch(pRaw);
  if (vMatch == null) {
    return null;
  }
  final vMonth = int.parse(vMatch.group(2) ?? '1');
  if (vMonth < 1 || vMonth > 12) {
    return null;
  }

  return periodOf(DateTime(int.parse(vMatch.group(1)!), vMonth), pKind.cadence);
}

/// Nom ramené à ses lettres et chiffres, sans accent ni majuscule : « Rémi » et « remi » se
/// retrouvent.
String simpleName(String pName) {
  const vAccents = {
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'î': 'i',
    'ï': 'i',
    'ô': 'o',
    'ö': 'o',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ÿ': 'y',
    'œ': 'oe',
    'æ': 'ae',
  };
  final rName = StringBuffer();
  for (final vChar in pName.toLowerCase().split('')) {
    final vPlain = vAccents[vChar] ?? vChar;
    if (RegExp(r'^[a-z0-9]+$').hasMatch(vPlain)) {
      rName.write(vPlain);
    }
  }

  return rName.toString();
}

/// Ce que l'import changerait : papiers à ajouter, déjà notés, personnes sans dossier, et papiers
/// que le Classeur dit manquants pour les dossiers retrouvés.
class ClasseurImport {
  const ClasseurImport({
    this.added = const [],
    this.alreadyHeld = 0,
    this.unknownPeople = const [],
    this.missing = const [],
  });

  final List<Paper> added;
  final int alreadyHeld;
  final List<String> unknownPeople;
  final List<ClasseurMissing> missing;

  bool get isEmpty => added.isEmpty && alreadyHeld == 0 && unknownPeople.isEmpty;
}

/// Rapproche le point du Classeur des dossiers et papiers de Jalon ; [pNewId] donne l'identifiant
/// de chaque papier ajouté.
ClasseurImport planClasseurImport(
  ClasseurExchange pExchange,
  List<PaperFolder> pFolders,
  List<Paper> pPapers,
  String Function() pNewId,
) {
  final vFolders = {for (final vFolder in pFolders) simpleName(vFolder.name): vFolder.id};
  final vHeld = {for (final vPaper in pPapers) _key(vPaper.folderId, vPaper.kind, vPaper.period)};
  final rAdded = <Paper>[];
  var rHeld = 0;
  final rUnknown = <String>{};
  for (final vDocument in pExchange.documents) {
    final vFolderId = vFolders[simpleName(vDocument.person)];
    if (vFolderId == null) {
      rUnknown.add(vDocument.person);
      continue;
    }
    if (!vHeld.add(_key(vFolderId, vDocument.kind, vDocument.period))) {
      rHeld++;
      continue;
    }
    rAdded.add(
      Paper(id: pNewId(), folderId: vFolderId, kind: vDocument.kind, period: vDocument.period),
    );
  }
  final rMissing = [
    for (final vMissing in pExchange.missing)
      if (vFolders.containsKey(simpleName(vMissing.person))) vMissing,
  ];

  return ClasseurImport(
    added: rAdded,
    alreadyHeld: rHeld,
    unknownPeople: rUnknown.toList()..sort(),
    missing: rMissing,
  );
}

String _key(String pFolder, PaperKind pKind, DateTime pPeriod) =>
    '$pFolder|${pKind.name}|${pPeriod.year}-${pPeriod.month}';
