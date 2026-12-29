#!/usr/bin/env python3
"""Déchiffre une sauvegarde hebdomadaire de Jalon déposée sur le PC (`jalon-sauvegarde-hebdo-…json`).

La sauvegarde est chiffrée pour une clé de récupération que l'appli a montrée une seule fois :
échange de clés X25519 avec une clé éphémère, dérivation HKDF-SHA256, chiffrement AES-256-GCM
(voir lib/logic/recovery_crypto.dart). Le script écrit le contenu en clair (le même JSON que la
sauvegarde chiffrée par mot de passe, une fois ouverte) à côté du fichier, lisible par vous seul.
Un fichier `jalon-papier-…json` (un papier envoyé seul depuis l'appli) est réécrit tel qu'il était
(PDF ou photo), sous son nom et dans ses sous-dossiers (sujet, sorte, année : « Travail\\Bulletin de
paie\\2026\\Bulletin de paie 2026-04.pdf ») ; un papier déjà rangé n'est jamais écrasé.

    python3 dechiffrer_sauvegarde.py jalon-sauvegarde-hebdo-20261218-120000.json
    python3 dechiffrer_sauvegarde.py jalon-papier-*.json --sortie D:\\Jalon

Plusieurs fichiers se déchiffrent d'un coup : la clé n'est demandée qu'une fois.

La clé est demandée sans être affichée : elle ne passe ni par la ligne de commande ni par un
historique. Dépendance : `pip install cryptography`.
"""

import argparse
import base64
import getpass
import json
import os
import re
import sys
from pathlib import Path

from cryptography.exceptions import InvalidTag
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric.x25519 import X25519PrivateKey, X25519PublicKey
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives.kdf.hkdf import HKDF

FORMAT = "jalon-sauvegarde-chiffree"
VERSION = 1
INFO = b"jalon-sauvegarde-chiffree-v1"


class SauvegardeIllisible(Exception):
    """Mauvaise clé, fichier modifié ou fichier qui n'est pas une sauvegarde de Jalon."""


def _decoder(texte: str) -> bytes:
    propre = "".join(texte.split())
    return base64.urlsafe_b64decode(propre + "=" * (-len(propre) % 4))


def dechiffrer(enveloppe: str, cle_de_recuperation: str) -> str:
    """Texte clair de [enveloppe], ou SauvegardeIllisible."""
    try:
        racine = json.loads(enveloppe)
        if (
            not isinstance(racine, dict)
            or racine.get("format") != FORMAT
            or racine.get("version") != VERSION
        ):
            raise SauvegardeIllisible("ce fichier n'est pas une sauvegarde hebdomadaire de Jalon")
        graine = _decoder(cle_de_recuperation)
        if len(graine) != 32:
            raise SauvegardeIllisible("la clé de récupération n'a pas la bonne longueur")
        ephemere = X25519PublicKey.from_public_bytes(_decoder(racine["ephemeral"]))
        secret = X25519PrivateKey.from_private_bytes(graine).exchange(ephemere)
        cle = HKDF(algorithm=hashes.SHA256(), length=32, salt=None, info=INFO).derive(secret)
        clair = AESGCM(cle).decrypt(
            base64.b64decode(racine["nonce"]), base64.b64decode(racine["data"]), None
        )
        return clair.decode("utf-8")
    except SauvegardeIllisible:
        raise
    except (InvalidTag, ValueError, KeyError, TypeError) as erreur:
        raise SauvegardeIllisible("clé fausse ou fichier modifié") from erreur


def ecrire_prive(chemin: Path, texte: str) -> None:
    """Écrit le fichier lisible par son seul propriétaire (il contient les papiers et le coffre)."""
    ecrire_octets_prive(chemin, texte.encode("utf-8"))


def ecrire_octets_prive(chemin: Path, octets: bytes) -> None:
    descripteur = os.open(chemin, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(descripteur, "wb") as fichier:
        fichier.write(octets)


_INTERDITS = re.compile(r'[<>:"/\\|?*\x00-\x1f]')


_RESERVES = {"con", "prn", "aux", "nul", *(f"com{n}" for n in range(1, 10)), *(f"lpt{n}" for n in range(1, 10))}


def nom_sur(brut: object) -> str:
    """Un nom de fichier ou de dossier sans rien qui sorte du dossier de rangement ni gêne Windows
    (caractères interdits, point ou espace final, noms réservés comme CON ou NUL)."""
    nom = _INTERDITS.sub("", str(brut)).strip().strip(".").strip()
    if nom in ("", ".", ".."):
        return ""
    nom = nom[:120]
    return f"_{nom}" if nom.split(".")[0].strip().lower() in _RESERVES else nom


def papier_de(clair: str) -> tuple[Path, bytes] | None:
    """Chemin relatif (sous-dossiers puis nom) et contenu du papier quand [clair] est l'enveloppe
    d'un papier envoyé seul, sinon None. Aucun morceau du chemin ne peut remonter ou sortir."""
    try:
        racine = json.loads(clair)
        papier = racine["papier"]
        nom = nom_sur(Path(str(papier["nom"])).name)
        dossiers = papier.get("dossier", [])
        if not nom or not isinstance(dossiers, list):
            return None
        morceaux = [m for m in (nom_sur(d) for d in dossiers) if m]
        return (Path(*morceaux, nom), base64.b64decode(papier["donnees"], validate=True))
    except (ValueError, KeyError, TypeError, AttributeError):
        return None


def chemin_libre(chemin: Path) -> Path:
    """[chemin], ou le même avec « (2) », « (3) »… : un papier déjà rangé n'est jamais écrasé."""
    if not chemin.exists():
        return chemin
    for rang in range(2, 1000):
        autre = chemin.with_name(f"{chemin.stem} ({rang}){chemin.suffix}")
        if not autre.exists():
            return autre
    raise OSError("trop de fichiers du même nom")


def ranger(fichier: Path, cle: str, sortie: Path | None) -> bool:
    """Déchiffre [fichier] : un papier est rangé dans ses sous-dossiers, le reste écrit à côté."""
    try:
        clair = dechiffrer(fichier.read_text(encoding="utf-8"), cle)
    except (SauvegardeIllisible, OSError, UnicodeDecodeError) as erreur:
        print(f"Impossible ({fichier.name}) : {erreur}", file=sys.stderr)
        return False
    papier = papier_de(clair)
    if papier is not None:
        destination = chemin_libre((sortie or fichier.parent) / papier[0])
        destination.parent.mkdir(parents=True, exist_ok=True)
        ecrire_octets_prive(destination, papier[1])
        print(f"Papier déchiffré : {destination}")
        return True
    destination = (sortie or fichier.parent) / (fichier.stem + "-clair.json")
    ecrire_prive(destination, clair)
    print(f"Sauvegarde déchiffrée : {destination}")
    return True


def main(arguments: list[str] | None = None) -> int:
    lecteur = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    lecteur.add_argument("fichiers", type=Path, nargs="+", help="jalon-sauvegarde-hebdo-….json")
    lecteur.add_argument("--sortie", type=Path, help="dossier de rangement (par défaut : à côté)")
    options = lecteur.parse_args(arguments)
    cle = getpass.getpass("Clé de récupération : ")
    reussis = [ranger(fichier, cle, options.sortie) for fichier in options.fichiers]
    return 0 if all(reussis) else 1


if __name__ == "__main__":
    sys.exit(main())
