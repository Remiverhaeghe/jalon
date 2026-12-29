"""Tests du déchiffrement : l'enveloppe est fabriquée comme le fait l'appli (recovery_crypto.dart)."""

import base64
import json
import os
import stat
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric.x25519 import X25519PrivateKey
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives.kdf.hkdf import HKDF

import dechiffrer_sauvegarde as outil


def sans_bourrage(octets: bytes) -> str:
    return base64.urlsafe_b64encode(octets).decode().rstrip("=")


def chiffrer(clair: str, graine: bytes) -> str:
    """Ce que fait `encryptForRecovery` : clé éphémère, HKDF, AES-GCM (étiquette en fin de texte)."""
    publique = X25519PrivateKey.from_private_bytes(graine).public_key()
    ephemere = X25519PrivateKey.generate()
    secret = ephemere.exchange(publique)
    cle = HKDF(algorithm=hashes.SHA256(), length=32, salt=None, info=outil.INFO).derive(secret)
    nonce = os.urandom(12)
    donnees = AESGCM(cle).encrypt(nonce, clair.encode(), None)
    return json.dumps(
        {
            "format": outil.FORMAT,
            "version": outil.VERSION,
            "ephemeral": sans_bourrage(
                ephemere.public_key().public_bytes(
                    serialization.Encoding.Raw, serialization.PublicFormat.Raw
                )
            ),
            "nonce": base64.b64encode(nonce).decode(),
            "data": base64.b64encode(donnees).decode(),
        }
    )


class TestDechiffrer(unittest.TestCase):
    def setUp(self):
        self.graine = os.urandom(32)
        self.cle = sans_bourrage(self.graine)

    def test_aller_retour(self):
        enveloppe = chiffrer('{"items":"é€"}', self.graine)
        self.assertEqual(outil.dechiffrer(enveloppe, self.cle), '{"items":"é€"}')

    def test_la_cle_lue_par_groupes_de_huit_caracteres_est_acceptee(self):
        enveloppe = chiffrer("secret", self.graine)
        groupes = " ".join(self.cle[i : i + 8] for i in range(0, len(self.cle), 8))
        self.assertEqual(outil.dechiffrer(enveloppe, groupes), "secret")

    def test_mauvaise_cle(self):
        enveloppe = chiffrer("secret", self.graine)
        with self.assertRaises(outil.SauvegardeIllisible):
            outil.dechiffrer(enveloppe, sans_bourrage(os.urandom(32)))

    def test_cle_trop_courte_ou_illisible(self):
        enveloppe = chiffrer("secret", self.graine)
        for cle in ("abc", "", "!!!"):
            with self.assertRaises(outil.SauvegardeIllisible):
                outil.dechiffrer(enveloppe, cle)

    def test_fichier_modifie(self):
        racine = json.loads(chiffrer("secret", self.graine))
        racine["data"] = base64.b64encode(b"x" * 40).decode()
        with self.assertRaises(outil.SauvegardeIllisible):
            outil.dechiffrer(json.dumps(racine), self.cle)

    def test_ce_qui_n_est_pas_une_sauvegarde_est_refuse(self):
        for texte in ("pas du json", "[]", '{"format":"autre"}', '{"format":"%s"}' % outil.FORMAT):
            with self.assertRaises(outil.SauvegardeIllisible):
                outil.dechiffrer(texte, self.cle)

    def test_main_ecrit_le_clair_lisible_par_son_proprietaire_seul(self):
        with tempfile.TemporaryDirectory() as dossier:
            fichier = Path(dossier) / "jalon-sauvegarde-hebdo-1.json"
            fichier.write_text(chiffrer('{"items":"x"}', self.graine), encoding="utf-8")
            with mock.patch("getpass.getpass", return_value=self.cle):
                self.assertEqual(outil.main([str(fichier)]), 0)
            sortie = Path(dossier) / "jalon-sauvegarde-hebdo-1-clair.json"
            self.assertEqual(sortie.read_text(encoding="utf-8"), '{"items":"x"}')
            self.assertEqual(stat.S_IMODE(sortie.stat().st_mode), 0o600)

    def test_un_papier_envoye_seul_est_reecrit_tel_quel(self):
        contenu = b"%PDF-1.4 fictif \x00\xff"
        enveloppe = json.dumps(
            {"papier": {"nom": "../x-1.pdf", "donnees": base64.b64encode(contenu).decode()}}
        )
        with tempfile.TemporaryDirectory() as dossier:
            fichier = Path(dossier) / "jalon-papier-1.json"
            fichier.write_text(chiffrer(enveloppe, self.graine), encoding="utf-8")
            with mock.patch("getpass.getpass", return_value=self.cle):
                self.assertEqual(outil.main([str(fichier)]), 0)
            sortie = Path(dossier) / "x-1.pdf"
            self.assertEqual(sortie.read_bytes(), contenu)
            self.assertEqual(stat.S_IMODE(sortie.stat().st_mode), 0o600)

    def _enveloppe(self, nom, dossier, contenu=b"%PDF fictif"):
        papier = {"nom": nom, "donnees": base64.b64encode(contenu).decode()}
        if dossier is not None:
            papier["dossier"] = dossier
        return json.dumps({"papier": papier})

    def test_un_papier_se_range_dans_ses_sous_dossiers(self):
        with tempfile.TemporaryDirectory() as dossier:
            fichier = Path(dossier) / "jalon-papier-1.json"
            clair = self._enveloppe("Bulletin 2026-04.pdf", ["Travail", "Bulletin", "2026"])
            fichier.write_text(chiffrer(clair, self.graine), encoding="utf-8")
            with mock.patch("getpass.getpass", return_value=self.cle):
                self.assertEqual(outil.main([str(fichier)]), 0)
            sortie = Path(dossier) / "Travail" / "Bulletin" / "2026" / "Bulletin 2026-04.pdf"
            self.assertEqual(sortie.read_bytes(), b"%PDF fictif")

    def test_un_papier_deja_range_n_est_jamais_ecrase(self):
        with tempfile.TemporaryDirectory() as dossier:
            fichier = Path(dossier) / "jalon-papier-1.json"
            fichier.write_text(chiffrer(self._enveloppe("a.pdf", ["Maison"]), self.graine), encoding="utf-8")
            (Path(dossier) / "Maison").mkdir()
            (Path(dossier) / "Maison" / "a.pdf").write_bytes(b"ancien")
            with mock.patch("getpass.getpass", return_value=self.cle):
                self.assertEqual(outil.main([str(fichier)]), 0)
            self.assertEqual((Path(dossier) / "Maison" / "a.pdf").read_bytes(), b"ancien")
            self.assertEqual((Path(dossier) / "Maison" / "a (2).pdf").read_bytes(), b"%PDF fictif")

    def test_aucun_morceau_du_chemin_ne_sort_du_dossier(self):
        chemin, _ = outil.papier_de(self._enveloppe("..\\x.pdf", ["..", "a/b", "C:", "."]))
        self.assertEqual(chemin, Path("ab", "C", "x.pdf"))
        self.assertFalse(chemin.is_absolute())
        self.assertNotIn("..", chemin.parts)

    def test_les_noms_reserves_de_windows_sont_ecartes(self):
        chemin, _ = outil.papier_de(self._enveloppe("NUL.pdf", ["con", "COM1", "Travail "]))
        self.assertEqual(chemin, Path("_con", "_COM1", "Travail", "_NUL.pdf"))
        self.assertEqual(outil.nom_sur("a.pdf. "), "a.pdf")
        self.assertEqual(outil.nom_sur("Console"), "Console")

    def test_un_dossier_qui_n_est_pas_une_liste_est_refuse(self):
        self.assertIsNone(outil.papier_de(self._enveloppe("a.pdf", "Travail")))

    def test_plusieurs_fichiers_une_seule_cle_et_un_dossier_de_sortie(self):
        with tempfile.TemporaryDirectory() as dossier, tempfile.TemporaryDirectory() as ailleurs:
            noms = []
            for rang in (1, 2):
                fichier = Path(dossier) / f"jalon-papier-{rang}.json"
                clair = self._enveloppe(f"p{rang}.pdf", ["Argent"])
                fichier.write_text(chiffrer(clair, self.graine), encoding="utf-8")
                noms.append(str(fichier))
            with mock.patch("getpass.getpass", return_value=self.cle) as demande:
                self.assertEqual(outil.main([*noms, "--sortie", ailleurs]), 0)
                demande.assert_called_once()
            self.assertTrue((Path(ailleurs) / "Argent" / "p1.pdf").exists())
            self.assertTrue((Path(ailleurs) / "Argent" / "p2.pdf").exists())

    def test_papier_de_refuse_ce_qui_n_est_pas_une_enveloppe(self):
        for texte in ("pas du json", "[]", '{"papier":{}}', '{"papier":{"nom":"","donnees":""}}'):
            self.assertIsNone(outil.papier_de(texte))

    def test_main_echoue_proprement(self):
        with tempfile.TemporaryDirectory() as dossier:
            fichier = Path(dossier) / "x.json"
            fichier.write_text(chiffrer("secret", self.graine), encoding="utf-8")
            with mock.patch("getpass.getpass", return_value="mauvaise"):
                self.assertEqual(outil.main([str(fichier)]), 1)
            with mock.patch("getpass.getpass", return_value=self.cle):
                self.assertEqual(outil.main([str(Path(dossier) / "absent.json")]), 1)
            self.assertFalse((Path(dossier) / "x-clair.json").exists())


if __name__ == "__main__":
    unittest.main()
