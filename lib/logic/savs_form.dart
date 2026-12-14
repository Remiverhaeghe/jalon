/// Dossier de demande d'accompagnement SAVS/SAMSAH : les rubriques courantes d'un dossier de
/// pré-admission, en français comme le document qu'il sert à remplir. Les réponses vivent dans les
/// réglages du téléphone ; le modèle ne contient aucune donnée personnelle.
library;

import 'people.dart';

enum SavsKind { text, multiline, date, choice, multi }

class SavsField {
  const SavsField(this.id, this.label, this.kind, [this.options = const []]);

  /// Identifiant stable, `rubrique.champ` ; le champ sert au remplissage depuis une fiche.
  final String id;
  final String label;
  final SavsKind kind;

  /// Choix proposés pour [SavsKind.choice] et [SavsKind.multi].
  final List<String> options;

  /// Partie après le point : `last`, `first`, `name`, `birth`, `place`, `address`, `phone`,
  /// `mobile`, `email`.
  String get slotField => id.substring(id.indexOf('.') + 1);
}

class SavsSection {
  const SavsSection(this.id, this.title, this.fields, {this.fromPerson = false});

  final String id;
  final String title;
  final List<SavsField> fields;

  /// La rubrique décrit une personne : « Remplir depuis une fiche » est proposé.
  final bool fromPerson;
}

const _yesNo = ['Oui', 'Non'];
const _orientation = ['Oui', 'Non', 'En cours'];

SavsField _t(String pId, String pLabel) => SavsField(pId, pLabel, SavsKind.text);
SavsField _l(String pId, String pLabel) => SavsField(pId, pLabel, SavsKind.multiline);
SavsField _d(String pId, String pLabel) => SavsField(pId, pLabel, SavsKind.date);
SavsField _c(String pId, String pLabel, List<String> pOptions) =>
    SavsField(pId, pLabel, SavsKind.choice, pOptions);
SavsField _m(String pId, String pLabel, List<String> pOptions) =>
    SavsField(pId, pLabel, SavsKind.multi, pOptions);

List<SavsField> _contact(String pSlot, {bool withBirth = false}) => [
  _t('$pSlot.last', 'Nom'),
  _t('$pSlot.first', 'Prénom'),
  if (withBirth) _d('$pSlot.birth', 'Date de naissance'),
  if (withBirth) _t('$pSlot.place', 'Lieu de naissance'),
  _l('$pSlot.address', 'Adresse'),
  _t('$pSlot.phone', 'Téléphone'),
  _t('$pSlot.mobile', 'Portable'),
  _t('$pSlot.email', 'Adresse mail'),
];

List<SavsField> _relative(String pSlot) => [
  _t('$pSlot.name', 'Nom et prenom'),
  _l('$pSlot.address', 'Adresse'),
  _t('$pSlot.phone', 'Téléphone'),
  _t('$pSlot.mobile', 'Portable'),
];

/// Un formulaire à remplir : ses rubriques, son titre et le nom du PDF produit.
class FormSpec {
  const FormSpec(this.id, this.title, this.fileName, this.sections);

  final String id;
  final String title;
  final String fileName;
  final List<SavsSection> sections;
}

final List<SavsSection> savsSections = [
  SavsSection('request', 'Personne qui instruit la demande', [
    _d('request.date', 'Date de la demande'),
    ..._contact('request'),
    _t('request.link', 'Lien avec la personne'),
  ], fromPerson: true),
  SavsSection('person', 'Renseignements administratifs', [
    _c('person.civility', 'Civilité', ['Monsieur', 'Madame']),
    ..._contact('person', withBirth: true),
    _t('person.maiden', 'Nom de naissance (jeune fille)'),
  ], fromPerson: true),
  SavsSection('family', 'Situation familiale', [
    _c('family.status', 'Situation familiale', [
      'Célibataire',
      'Marié(e)',
      'Pacsé(e)',
      'Vie maritale',
      'Séparé(e)',
      'Divorcé(e)',
      'Veuf(ve)',
    ]),
    _t('family.children', "Nombre d'enfants"),
    _c('family.dependent', 'Enfants à charge', _yesNo),
  ]),
  SavsSection('home', 'Domicile', [
    _c('home.kind', 'Domicile', [
      'Personnel',
      'Parental',
      'Locataire (bailleur social)',
      'Locataire (bailleur privé)',
      'Propriétaire',
      'Autre',
    ]),
    _t('home.other', 'Autre, précisez'),
  ]),
  SavsSection('admin', 'Situation administrative', [
    _t('admin.mdph', 'N° de dossier M.D.P.H.'),
    _c('admin.savs', 'Orientation S.A.V.S. notifiée par la M.D.P.H.', _orientation),
    _c('admin.samsah', 'Orientation SAMSAH notifiée par la M.D.P.H.', _orientation),
    _d('admin.filed', 'Date du dépôt du dossier à la M.D.P.H.'),
    _d('admin.from', 'Validité : du'),
    _d('admin.to', 'Validité : au'),
    _t('admin.social', 'N° de sécurité sociale'),
    _l('admin.mutual', 'Mutuelle (nom et coordonnees)'),
    _t('admin.cmu', 'CMU-C / Complémentaire santé solidaire'),
  ]),
  SavsSection('legal', 'Situation juridique', [
    _c('legal.régime', 'Régime de protection', [
      'Tutelle',
      'Curatelle simple',
      'Curatelle renforcée',
      'Sauvegarde de justice',
      'MASP',
      'Sans régime de protection',
    ]),
    _t('legal.entrusted', 'Mesure confiée à'),
    _l('legal.address', 'Adresse du mandataire judiciaire / association tutelaire'),
    _t('legal.phone', 'Téléphone'),
    _t('legal.fax', 'Fax'),
  ]),
  SavsSection('spouse', 'Conjoint', [
    _t('spouse.name', 'Nom et prenom'),
    _l('spouse.address', 'Adresse'),
    _t('spouse.phone', 'Téléphone'),
    _t('spouse.mobile', 'Portable'),
    _t('spouse.email', 'Adresse mail'),
  ], fromPerson: true),
  SavsSection('father', 'Père', _relative('father'), fromPerson: true),
  SavsSection('mother', 'Mère', _relative('mother'), fromPerson: true),
  for (var vIndex = 1; vIndex <= 4; vIndex++)
    SavsSection('sibling$vIndex', 'Fratrie $vIndex', _relative('sibling$vIndex'), fromPerson: true),
  SavsSection('income', 'Sources de revenu', [
    _m('income.sources', 'Sources de revenu', [
      'Salaire',
      'Prestations familiales',
      'Revenu de solidarité active',
      'Allocation chômage',
      'Allocation logement',
      'Allocation adulte handicapé (taux plein)',
      'Allocation adulte handicapé (majorée)',
      'PCH',
      "Pension d'invalidité",
      'Retraite',
      'Autres',
    ]),
    _t('income.other', 'Autres, précisez'),
  ]),
  SavsSection('path', 'Parcours de la personne', [
    _c('path.esat', 'E.S.A.T.', _yesNo),
    _c('path.protected', 'Emploi protégé', _yesNo),
    _l('path.institutional', 'Parcours institutionnel'),
  ]),
  SavsSection('network', 'Réseau de la personne', [
    _l('network.friends', 'Amical'),
    _l('network.family', 'Familial'),
    _l('network.social', 'Suivi social mis en place'),
  ]),
  SavsSection('medical', 'Fiche médicale', [
    _l('medical.history', 'Antécédents médicaux'),
    _m('medical.follow', 'Suivi médical en cours et intervenants', [
      'Diabétologue',
      'Ophtalmologue',
      'Cardiologue',
      'Pneumologue',
      'Dermatologue',
      'Autres',
    ]),
    _t('medical.other', 'Autres, précisez'),
    _l('medical.treatment', 'Traitement en cours'),
  ]),
  SavsSection('wishes', 'Attentes et demandes', [
    _l('wishes.person', 'Attentes de la personne'),
    _l('wishes.delegate', 'Demandes du délégué ou représentant légal'),
  ]),
];

/// Réponses tirées d'une fiche pour la rubrique [pSection] : seuls les champs que la rubrique
/// possède sont remplis.
Map<String, String> fillFromPerson(SavsSection pSection, Person pPerson) {
  final vValues = <String, String>{
    'last': pPerson.lastName.toUpperCase(),
    'first': pPerson.firstName,
    'name': [
      pPerson.lastName.toUpperCase(),
      pPerson.firstName,
    ].where((pPart) => pPart.isNotEmpty).join(' '),
    'birth': pPerson.birthDate == null ? '' : formatFrenchDate(pPerson.birthDate!),
    'place': pPerson.birthPlace,
    'address': pPerson.address,
    'phone': pPerson.phone,
    'mobile': pPerson.mobile,
    'email': pPerson.email,
  };
  final rFilled = <String, String>{};
  for (final vField in pSection.fields) {
    final vValue = vValues[vField.slotField];
    if (vValue != null && vValue.isNotEmpty && vField.kind != SavsKind.choice) {
      rFilled[vField.id] = vValue;
    }
  }

  return rFilled;
}

/// Choix cochés d'un champ à choix multiples, rangés dans une seule chaîne.
const multiSeparator = '|';

Set<String> selectedOptions(String? pAnswer) => {
  if (pAnswer != null && pAnswer.isNotEmpty) ...pAnswer.split(multiSeparator),
};

/// Nombre de champs répondus sur le total, pour dire où en est le dossier.
({int done, int total}) savsProgress(
  Map<String, String> pAnswers, {
  List<SavsSection>? pSections,
}) {
  var vTotal = 0;
  var vDone = 0;
  for (final vSection in pSections ?? savsSections) {
    for (final vField in vSection.fields) {
      vTotal++;
      if ((pAnswers[vField.id] ?? '').trim().isNotEmpty) {
        vDone++;
      }
    }
  }

  return (done: vDone, total: vTotal);
}

/// Dossier de demande d'accompagnement SAVS/SAMSAH.
final savsSpec = FormSpec('savs', 'Dossier SAVS / SAMSAH', 'dossier-savs-samsah.pdf', savsSections);

final List<SavsSection> mdphSections = [
  SavsSection('applicant', 'Demandeur', [
    ..._contact('applicant', withBirth: true),
    _t('applicant.social', 'N° de sécurité sociale'),
    _t('applicant.mdph', 'N° de dossier MDPH (si déjà connu)'),
  ], fromPerson: true),
  SavsSection('request', 'Nature de la demande', [
    _c('request.kind', 'Demande', ['Première demande', 'Renouvellement', 'Révision']),
    _m('request.rights', 'Droits demandés', [
      'Allocation adulte handicapé (AAH)',
      'Prestation de compensation du handicap (PCH)',
      'Reconnaissance de travailleur handicapé (RQTH)',
      'Carte mobilité inclusion (CMI)',
      'Orientation SAVS / SAMSAH',
      'Orientation ESAT',
      'Autres',
    ]),
    _t('request.other', 'Autres, précisez'),
    _d('request.end', 'Fin de validité des droits actuels'),
  ]),
  SavsSection('daily', 'Vie quotidienne', [
    _l('daily.alone', 'Ce que la personne fait seule'),
    _l('daily.help', "Ce pour quoi elle a besoin d'aide, et qui l'aide"),
    _l('daily.difficulties', 'Difficultés rencontrées au quotidien'),
  ]),
  SavsSection('project', 'Projet de vie', [
    _l('project.life', 'Ce que la personne souhaite pour sa vie (logement, loisirs, relations)'),
    _l('project.work', 'Projet professionnel ou d\'activité'),
    _l('project.needs', 'Aides et accompagnements souhaités'),
  ]),
  SavsSection('doctor', 'Médecin et pièces', [
    _t('doctor.name', 'Médecin qui remplit le certificat médical'),
    _t('doctor.phone', 'Téléphone du cabinet'),
    _d('doctor.date', 'Date du certificat médical'),
    _m('doctor.papers', 'Pièces réunies', [
      "Pièce d'identité",
      'Justificatif de domicile',
      "Avis d'imposition",
      'Certificat médical de moins de 6 mois',
      'Notification précédente de la MDPH',
      'Justificatifs de ressources',
    ]),
  ]),
  SavsSection('legal', 'Représentant légal', [
    _c('legal.regime', 'Régime de protection', [
      'Aucun',
      'Tutelle',
      'Curatelle',
      'Sauvegarde de justice',
      'Habilitation familiale',
    ]),
    _t('legal.name', 'Nom et coordonnées du représentant'),
  ]),
];

/// Aide-mémoire pour préparer le dossier MDPH : il ne remplace pas le formulaire officiel, il
/// rassemble ce qu'il faut y recopier.
final mdphSpec = FormSpec(
  'mdph',
  'Préparer le dossier MDPH',
  'preparation-dossier-mdph.pdf',
  mdphSections,
);
