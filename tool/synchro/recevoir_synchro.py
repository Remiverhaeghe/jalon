#!/usr/bin/env python3
"""Récepteur de synchronisation de Jalon : garde, pour chaque appli, la dernière version chiffrée
envoyée par le téléphone ou la version web, et la rend à qui la demande avec le jeton.

Le récepteur ne voit jamais les données en clair : le fichier est chiffré par le mot de passe de
synchronisation, que seuls le téléphone et la version web connaissent. Python 3, sans dépendance.

    python3 recevoir_synchro.py --dossier D:\\synchro --jeton <le même que le pont PC>
"""

from __future__ import annotations

import argparse
import hmac
import ipaddress
import os
import re
import secrets
import sys
import tempfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

PORT_PAR_DEFAUT = 8766
TAILLE_MAX = 25 * 1024 * 1024
APPLI_VALIDE = re.compile(r"^[a-z0-9-]{1,32}$")


def est_prive(adresse: str) -> bool:
    """Vrai pour une machine du réseau de la maison (ou la machine elle-même)."""
    try:
        ip = ipaddress.ip_address(adresse)
    except ValueError:
        return False
    return ip.is_private or ip.is_loopback


def ecrire_atomique(chemin: Path, octets: bytes) -> None:
    """Écrit à côté puis renomme : jamais de fichier à moitié écrit."""
    chemin.parent.mkdir(parents=True, exist_ok=True)
    descripteur, temporaire = tempfile.mkstemp(dir=chemin.parent, prefix=".synchro-")
    try:
        with os.fdopen(descripteur, "wb") as fichier:
            fichier.write(octets)
        os.replace(temporaire, chemin)
    except BaseException:
        if os.path.exists(temporaire):
            os.unlink(temporaire)
        raise


def fabriquer_gestionnaire(dossier: Path, jeton: str):
    class Gestionnaire(BaseHTTPRequestHandler):
        server_version = "RecepteurSynchro"

        def log_message(self, format: str, *args) -> None:  # noqa: A002
            # Jamais le jeton ni le contenu : seulement la méthode et le code
            sys.stderr.write("%s %s\n" % (self.command, args[1] if len(args) > 1 else ""))

        def _repondre(self, code: int, corps: bytes = b"", type_: str = "text/plain") -> None:
            self.send_response(code)
            self.send_header("Content-Type", type_ + "; charset=utf-8")
            self.send_header("Content-Length", str(len(corps)))
            # La version web, servie d'ailleurs, appelle ce récepteur : jamais de cookie
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Access-Control-Allow-Headers", "Authorization, Content-Type")
            self.send_header("Access-Control-Allow-Methods", "GET, PUT, OPTIONS")
            self.end_headers()
            self.wfile.write(corps)

        def _chemin(self) -> Path | None:
            requete = urlparse(self.path)
            if requete.path != "/synchro":
                return None
            appli = parse_qs(requete.query).get("appli", [""])[0]
            if not APPLI_VALIDE.match(appli):
                return None
            return dossier / f"{appli}.json"

        def _autorise(self) -> bool:
            if not est_prive(self.client_address[0]):
                return False
            recu = self.headers.get("Authorization", "")
            return hmac.compare_digest(recu, f"Bearer {jeton}")

        def do_OPTIONS(self) -> None:  # noqa: N802
            self._repondre(204)

        def do_GET(self) -> None:  # noqa: N802
            if not self._autorise():
                return self._repondre(401, b"refuse")
            chemin = self._chemin()
            if chemin is None:
                return self._repondre(404, b"inconnu")
            if not chemin.is_file():
                return self._repondre(404, b"rien")
            return self._repondre(200, chemin.read_bytes(), "application/json")

        def do_PUT(self) -> None:  # noqa: N802
            if not self._autorise():
                return self._repondre(401, b"refuse")
            chemin = self._chemin()
            if chemin is None:
                return self._repondre(404, b"inconnu")
            try:
                taille = int(self.headers.get("Content-Length", "-1"))
            except ValueError:
                taille = -1
            if taille < 0 or taille > TAILLE_MAX:
                return self._repondre(413, b"trop gros")
            ecrire_atomique(chemin, self.rfile.read(taille))
            return self._repondre(200, b"ok")

    return Gestionnaire


def main(arguments: list[str] | None = None) -> int:
    analyseur = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    analyseur.add_argument("--dossier", required=True, type=Path)
    analyseur.add_argument("--port", type=int, default=PORT_PAR_DEFAUT)
    analyseur.add_argument("--jeton", default="")
    args = analyseur.parse_args(arguments)
    jeton = args.jeton or secrets.token_urlsafe(18)
    if len(jeton) < 8:
        print("Le jeton doit faire 8 caractères au moins.", file=sys.stderr)
        return 2
    args.dossier.mkdir(parents=True, exist_ok=True)
    serveur = ThreadingHTTPServer(("0.0.0.0", args.port), fabriquer_gestionnaire(args.dossier, jeton))
    print(f"Synchro à l'écoute sur le port {args.port}, dossier {args.dossier}")
    if not args.jeton:
        print(f"Jeton : {jeton}")
    try:
        serveur.serve_forever()
    except KeyboardInterrupt:
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
