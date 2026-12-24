"""Reconnaissance d'un papier à partir de son texte : type, période, émetteur, montant, personne.

Règles simples et lisibles, sans apprentissage : des mots-clés par type, des dates écrites en
chiffres ou en lettres. Les noms des types sont ceux de Jalon (`PaperKind`), pour que le fichier
d'échange se relise sans traduction.
"""

import re
import unicodedata
from dataclasses import dataclass, field

# Type Jalon -> (nom de dossier et de fichier, rythme, mots-clés)
TYPES = {
    "payslip": ("fiche-de-paie", "mensuel", [
        "bulletin de paie", "bulletin de salaire", "salaire brut", "net a payer avant impot",
        "net social", "cotisations salariales",
    ]),
    "rentReceipt": ("quittance", "mensuel", ["quittance de loyer", "quittance", "avis d'echeance loyer"]),
    "energyBill": ("energie", "mensuel", [
        "edf", "engie", "totalenergies", "kwh", "electricite", "consommation de gaz",
        "point de livraison", "pdl",
    ]),
    "phoneBill": ("telephone-internet", "mensuel", [
        "free mobile", "freebox", "orange", "sfr", "bouygues telecom", "sosh", "forfait mobile",
        "abonnement internet", "box internet",
    ]),
    "bankStatement": ("releve-bancaire", "mensuel", [
        "releve de compte", "extrait de compte", "releve bancaire", "solde crediteur", "solde debiteur",
        "ancien solde", "nouveau solde", "releve et informations bancaires", "date valeur",
        "debit euros", "credit euros",
    ]),
    "taxNotice": ("impots", "annuel", [
        "avis d'impot", "impot sur le revenu", "taxe fonciere", "avis de situation declarative",
        "direction generale des finances publiques", "revenu fiscal de reference",
    ]),
    "insuranceCertificate": ("assurance", "annuel", [
        "attestation d'assurance", "assurance habitation", "responsabilite civile",
        "attestation multirisque",
    ]),
    "lifeInsurance": ("assurance-vie", "annuel", [
        "assurance vie", "assurance-vie", "situation de votre contrat", "valeur de votre epargne",
        "versements effectues", "plus-value de votre contrat",
    ]),
    "pensionStatement": ("retraite", "annuel", [
        "estimation retraite", "info retraite", "montant de votre retraite", "age de depart",
        "droit a l'information",
    ]),
    "energyCheque": ("cheque-energie", "annuel", ["cheque energie", "chequeenergie"]),
    "identity": ("identite", "unique", [
        "carte nationale d'identite", "passeport", "permis de conduire",
    ]),
    "other": ("divers", "unique", ["facture", "devis", "contrat", "attestation"]),
}

# Émetteurs connus, reconnus dans le texte ; la configuration peut en ajouter
EMETTEURS = [
    "EDF", "Engie", "TotalEnergies", "Free", "Orange", "SFR", "Bouygues Telecom", "Sosh", "CAF",
    "CPAM", "Pôle emploi", "France Travail", "DGFiP", "La Poste", "Crédit Agricole",
    "Caisse d'Épargne", "BNP Paribas", "Société Générale", "LCL", "Banque Postale", "MAIF", "MACIF",
    "MAAF", "AXA", "Groupama", "Veolia", "Suez",
]

MOIS = {
    "janvier": 1, "fevrier": 2, "mars": 3, "avril": 4, "mai": 5, "juin": 6, "juillet": 7,
    "aout": 8, "septembre": 9, "octobre": 10, "novembre": 11, "decembre": 12,
}

_MOIS_ANNEE = re.compile(
    r"\b(janvier|fevrier|mars|avril|mai|juin|juillet|aout|septembre|octobre|novembre|decembre)\s+(20\d{2})\b"
)
_DATE = re.compile(r"(?<!\d)(\d{1,2})[/.\-](\d{1,2})[/.\-](20\d{2})(?!\d)")
_PERIODE = re.compile(r"(periode|mois de|du)\s*:?\s*(\d{1,2})[/.\-](\d{1,2})[/.\-](20\d{2})")
_ANNEE = re.compile(r"\b(20\d{2})\b")
_MONTANT = re.compile(r"(\d[\d .  ]*\d|\d)[,.](\d{2})(?!\d)")
_MOTS_TOTAL = ["net a payer", "total ttc", "montant ttc", "total a payer", "montant a payer", "total"]


def simple(texte: str) -> str:
    """Texte sans accents ni majuscules, espaces réduits, pour comparer sans souci d'écriture."""
    sans_accents = unicodedata.normalize("NFKD", texte).encode("ascii", "ignore").decode("ascii")
    return re.sub(r"\s+", " ", sans_accents.lower()).strip()


@dataclass
class Personne:
    """Une personne dont on range les papiers, reconnue par des mots de son texte (nom, prénom)."""

    dossier: str
    mots: list[str]
    attendus: list[str] = field(default_factory=list)
    depuis: str = ""


@dataclass
class Lecture:
    """Ce que le classeur a compris d'un document ; un champ vide quand rien de sûr n'est trouvé."""

    type: str | None = None
    annee: int | None = None
    mois: int | None = None
    emetteur: str | None = None
    montant_centimes: int | None = None
    personne: str | None = None
    raisons: list[str] = field(default_factory=list)

    @property
    def periode(self) -> str | None:
        if self.annee is None:
            return None
        return f"{self.annee:04d}-{self.mois:02d}" if self.mois else f"{self.annee:04d}"


def reconnaitre_type(texte_simple: str) -> str | None:
    """Type au plus grand nombre de mots-clés trouvés ; « other » ne gagne que s'il est seul."""
    scores = {}
    for nom, (_, _, mots) in TYPES.items():
        trouves = sum(1 for mot in mots if mot in texte_simple)
        if trouves:
            scores[nom] = trouves
    precis = {nom: score for nom, score in scores.items() if nom != "other"}
    if precis:
        meilleur = max(precis.values())
        gagnants = [nom for nom, score in precis.items() if score == meilleur]
        return gagnants[0] if len(gagnants) == 1 else None
    return "other" if "other" in scores else None


def reconnaitre_periode(texte_simple: str, rythme: str) -> tuple[int | None, int | None]:
    """Année et mois du papier : la période annoncée d'abord, puis un mois écrit en lettres, puis la
    date la plus fréquente. Un papier annuel ne garde que l'année."""
    annee = mois = None
    periode = _PERIODE.search(texte_simple)
    if periode:
        mois, annee = int(periode.group(3)), int(periode.group(4))
    else:
        en_lettres = _MOIS_ANNEE.search(texte_simple)
        if en_lettres:
            mois, annee = MOIS[en_lettres.group(1)], int(en_lettres.group(2))
        else:
            dates = [(int(a), int(m)) for _, m, a in _DATE.findall(texte_simple) if 1 <= int(m) <= 12]
            if dates:
                annee, mois = max(set(dates), key=dates.count)
            else:
                annees = _ANNEE.findall(texte_simple)
                # La plus citée ; à égalité, la première écrite (l'année du papier vient en tête)
                annee = (
                    int(max(set(annees), key=lambda a: (annees.count(a), -annees.index(a))))
                    if annees
                    else None
                )
    if mois is not None and not 1 <= mois <= 12:
        mois = None
    if rythme != "mensuel":
        mois = None
    return annee, mois


def reconnaitre_emetteur(texte: str, ajouts: list[str] | None = None) -> str | None:
    """Premier émetteur connu cité dans le texte, les ajouts de la configuration d'abord."""
    texte_simple = simple(texte)
    for nom in [*(ajouts or []), *EMETTEURS]:
        if re.search(rf"\b{re.escape(simple(nom))}\b", texte_simple):
            return nom
    return None


def reconnaitre_montant(texte_simple: str) -> int | None:
    """Montant de la ligne du total (le mot le plus sûr d'abord), en centimes."""
    lignes = texte_simple.split("\n") if "\n" in texte_simple else [texte_simple]
    for mot in _MOTS_TOTAL:
        for ligne in lignes:
            position = ligne.find(mot)
            if position >= 0:
                montants = _MONTANT.findall(ligne[position:])
                if montants:
                    entier, decimales = montants[0]
                    chiffres = re.sub(r"\D", "", entier)
                    return int(chiffres) * 100 + int(decimales)
    return None


def reconnaitre_personne(texte_simple: str, personnes: list[Personne]) -> str | None:
    """Dossier de la seule personne dont un mot apparaît ; aucune ou plusieurs : rien de sûr."""
    trouvees = [p.dossier for p in personnes if any(simple(mot) in texte_simple for mot in p.mots)]
    return trouvees[0] if len(set(trouvees)) == 1 else None


def lire(texte: str, personnes: list[Personne], emetteurs: list[str] | None = None) -> Lecture:
    """Tout ce que le texte d'un document permet de reconnaître, avec ce qui manque."""
    texte_simple_lignes = "\n".join(simple(ligne) for ligne in texte.splitlines())
    texte_simple = simple(texte)
    lecture = Lecture()
    lecture.type = reconnaitre_type(texte_simple)
    if lecture.type is None:
        lecture.raisons.append("type non reconnu")
        return lecture
    rythme = TYPES[lecture.type][1]
    lecture.annee, lecture.mois = reconnaitre_periode(texte_simple, rythme)
    if lecture.annee is None:
        lecture.raisons.append("date non trouvée")
    elif rythme == "mensuel" and lecture.mois is None:
        lecture.raisons.append("mois non trouvé")
    lecture.emetteur = reconnaitre_emetteur(texte, emetteurs)
    lecture.montant_centimes = reconnaitre_montant(texte_simple_lignes)
    lecture.personne = reconnaitre_personne(texte_simple, personnes)
    if lecture.personne is None:
        lecture.raisons.append("personne non reconnue")
    return lecture


def nom_de_fichier(lecture: Lecture, extension: str) -> str:
    """Nom rangé : `2026-03_fiche-de-paie_edf.pdf` ; sans émetteur, le type seul."""
    dossier_type = TYPES[lecture.type][0]
    morceaux = [lecture.periode or "sans-date", dossier_type]
    if lecture.emetteur:
        morceaux.append(re.sub(r"[^a-z0-9]+", "-", simple(lecture.emetteur)).strip("-"))
    return "_".join(morceaux) + extension.lower()


def manquants(
    personne: Personne,
    presents: set[tuple[str, str]],
    jusqua: tuple[int, int],
) -> list[tuple[str, str]]:
    """Papiers attendus et absents de [personne] : un par mois (ou par an) depuis `depuis` jusqu'au
    mois [jusqua] compris. [presents] contient les couples (type, période) déjà rangés."""
    if not personne.depuis:
        return []
    annee, mois = (int(x) for x in personne.depuis.split("-"))
    resultat = []
    for type_jalon in personne.attendus:
        rythme = TYPES.get(type_jalon, ("", "unique", []))[1]
        a, m = annee, mois
        while (a, m) <= jusqua:
            periode = f"{a:04d}-{m:02d}" if rythme == "mensuel" else f"{a:04d}"
            if rythme in ("mensuel", "annuel") and (type_jalon, periode) not in presents:
                if (type_jalon, periode) not in resultat:
                    resultat.append((type_jalon, periode))
            if rythme == "mensuel":
                a, m = (a + 1, 1) if m == 12 else (a, m + 1)
            else:
                a, m = a + 1, 1
    return resultat
