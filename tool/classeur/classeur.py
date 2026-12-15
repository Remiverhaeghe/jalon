"""Classeur : range les papiers déposés dans le dossier d'entrée du NAS (simulé sur le PC).

    python classeur.py --racine D:\\NAS            # range une fois
    python classeur.py --racine D:\\NAS --essai    # montre ce qui serait fait, sans rien déplacer
    python classeur.py --racine D:\\NAS --surveiller 60   # recommence toutes les 60 secondes

Organisation de la racine :
    entree/        les documents à ranger (PDF, photos, texte)
    papiers/       rangés par personne, année et type : papiers/<personne>/<année>/<type>/<nom>
    a-verifier/    ce qui n'a pas été reconnu, avec une note qui dit pourquoi
    doublons/      un document déjà rangé (même contenu)
    echange/       jalon-papiers.json, lu par Jalon
    journal/       une ligne par document traité
    classeur.toml  les personnes, leurs mots et les papiers attendus

Rien n'est effacé : les documents sont déplacés, jamais supprimés.
"""

import argparse
import hashlib
import json
import shutil
import sys
import time
import tomllib
from datetime import datetime
from pathlib import Path

import lecture
import regles

FORMAT_ECHANGE = "jalon-papiers"


def charger_config(racine: Path) -> tuple[list[regles.Personne], list[str]]:
    """Personnes et émetteurs ajoutés depuis classeur.toml ; vide si le fichier manque."""
    fichier = racine / "classeur.toml"
    if not fichier.exists():
        return [], []
    donnees = tomllib.loads(fichier.read_text(encoding="utf-8"))
    personnes = [
        regles.Personne(
            dossier=p["dossier"],
            mots=list(p.get("mots", [])),
            attendus=list(p.get("attendus", [])),
            depuis=str(p.get("depuis", "")),
        )
        for p in donnees.get("personnes", [])
    ]
    return personnes, list(donnees.get("emetteurs", []))


def empreinte(chemin: Path) -> str:
    return hashlib.sha256(chemin.read_bytes()).hexdigest()


def libre(cible: Path) -> Path:
    """Chemin qui n'existe pas encore : `-2`, `-3`… ajouté avant l'extension si besoin."""
    if not cible.exists():
        return cible
    rang = 2
    while True:
        autre = cible.with_name(f"{cible.stem}-{rang}{cible.suffix}")
        if not autre.exists():
            return autre
        rang += 1


class Classeur:
    """Un passage sur le dossier d'entrée ; [essai] ne fait que décrire ce qui serait fait."""

    def __init__(self, racine: Path, essai: bool = False, maintenant: datetime | None = None):
        self.racine = racine
        self.essai = essai
        self.maintenant = maintenant or datetime.now()
        self.personnes, self.emetteurs = charger_config(racine)
        self.index_fichier = racine / ".classeur" / "index.json"
        self.index = self._lire_index()
        self.lignes: list[str] = []

    def _lire_index(self) -> dict:
        if self.index_fichier.exists():
            return json.loads(self.index_fichier.read_text(encoding="utf-8"))
        return {}

    def _deplacer(self, source: Path, cible: Path) -> Path:
        cible = libre(cible)
        if not self.essai:
            cible.parent.mkdir(parents=True, exist_ok=True)
            shutil.move(str(source), str(cible))
        return cible

    def _noter(self, texte: str) -> None:
        self.lignes.append(f"{self.maintenant:%Y-%m-%d %H:%M} {texte}")

    def ranger_un(self, source: Path) -> str:
        """Range un document ; rend « rangé », « à vérifier » ou « doublon »."""
        signature = empreinte(source)
        if signature in self.index:
            cible = self._deplacer(source, self.racine / "doublons" / source.name)
            self._noter(f"doublon : {source.name} (déjà rangé : {self.index[signature]['chemin']})")
            return "doublon"
        lu = regles.lire(lecture.texte(source), self.personnes, self.emetteurs)
        if lu.raisons:
            cible = self._deplacer(source, self.racine / "a-verifier" / source.name)
            if not self.essai:
                note = cible.with_suffix(cible.suffix + ".pourquoi.txt")
                note.write_text("\n".join(lu.raisons) + "\n", encoding="utf-8")
            self._noter(f"à vérifier : {source.name} ({', '.join(lu.raisons)})")
            return "à vérifier"
        dossier_type = regles.TYPES[lu.type][0]
        cible = self._deplacer(
            source,
            self.racine / "papiers" / lu.personne / f"{lu.annee:04d}" / dossier_type
            / regles.nom_de_fichier(lu, source.suffix),
        )
        relatif = cible.relative_to(self.racine).as_posix()
        self.index[signature] = {
            "chemin": relatif,
            "personne": lu.personne,
            "type": lu.type,
            "periode": lu.periode,
            "emetteur": lu.emetteur,
            "montant": lu.montant_centimes,
            "range": f"{self.maintenant:%Y-%m-%d}",
        }
        self._noter(f"rangé : {source.name} -> {relatif}")
        return "rangé"

    def passer(self) -> dict[str, int]:
        """Range tout le dossier d'entrée, puis écrit l'index, l'échange et le journal."""
        entree = self.racine / "entree"
        compte = {"rangé": 0, "à vérifier": 0, "doublon": 0}
        if entree.exists():
            for source in sorted(p for p in entree.rglob("*") if p.is_file()):
                if source.suffix.lower() not in lecture.EXTENSIONS:
                    continue
                compte[self.ranger_un(source)] += 1
        if not self.essai:
            self._ecrire()
        return compte

    def manquants(self) -> list[dict]:
        """Papiers attendus et absents, jusqu'au mois dernier compris."""
        presents: dict[str, set[tuple[str, str]]] = {}
        for doc in self.index.values():
            presents.setdefault(doc["personne"], set()).add((doc["type"], doc["periode"]))
        mois_dernier = (
            (self.maintenant.year - 1, 12)
            if self.maintenant.month == 1
            else (self.maintenant.year, self.maintenant.month - 1)
        )
        return [
            {"personne": p.dossier, "type": type_jalon, "periode": periode}
            for p in self.personnes
            for type_jalon, periode in regles.manquants(p, presents.get(p.dossier, set()), mois_dernier)
        ]

    def echange(self) -> dict:
        """Contenu de jalon-papiers.json : documents rangés et papiers manquants."""
        return {
            "format": FORMAT_ECHANGE,
            "version": 1,
            "genere": self.maintenant.isoformat(timespec="seconds"),
            "documents": sorted(self.index.values(), key=lambda d: (d["personne"], d["periode"] or "")),
            "manquants": self.manquants(),
        }

    def _ecrire(self) -> None:
        self.index_fichier.parent.mkdir(parents=True, exist_ok=True)
        self.index_fichier.write_text(json.dumps(self.index, ensure_ascii=False, indent=1), encoding="utf-8")
        echange = self.racine / "echange" / "jalon-papiers.json"
        echange.parent.mkdir(parents=True, exist_ok=True)
        echange.write_text(json.dumps(self.echange(), ensure_ascii=False, indent=1), encoding="utf-8")
        manque = self.manquants()
        rapport = self.racine / "echange" / "manquants.txt"
        rapport.write_text(
            "".join(f"{m['personne']} : {regles.TYPES[m['type']][0]} {m['periode']}\n" for m in manque)
            or "Rien ne manque.\n",
            encoding="utf-8",
        )
        if self.lignes:
            journal = self.racine / "journal" / f"classeur-{self.maintenant:%Y%m%d}.txt"
            journal.parent.mkdir(parents=True, exist_ok=True)
            with journal.open("a", encoding="utf-8") as sortie:
                sortie.write("\n".join(self.lignes) + "\n")


def principal(arguments: list[str]) -> int:
    parseur = argparse.ArgumentParser(description="Range les papiers déposés dans le NAS simulé.")
    parseur.add_argument("--racine", type=Path, required=True, help="dossier du NAS, par exemple D:\\NAS")
    parseur.add_argument("--essai", action="store_true", help="montre sans rien déplacer")
    parseur.add_argument("--surveiller", type=int, default=0, help="recommence toutes les N secondes")
    options = parseur.parse_args(arguments)
    (options.racine / "entree").mkdir(parents=True, exist_ok=True)
    while True:
        classeur = Classeur(options.racine, essai=options.essai)
        compte = classeur.passer()
        for ligne in classeur.lignes:
            print(ligne)
        print(f"{compte['rangé']} rangé(s), {compte['à vérifier']} à vérifier, {compte['doublon']} doublon(s)")
        if options.surveiller <= 0:
            return 0
        time.sleep(options.surveiller)


if __name__ == "__main__":
    sys.exit(principal(sys.argv[1:]))
