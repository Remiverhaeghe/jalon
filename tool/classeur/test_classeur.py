"""Tests du classeur, sur des documents fictifs écrits en texte brut."""

import json
import tempfile
import unittest
from datetime import datetime
from pathlib import Path

import classeur
import regles

PAIE = """SOCIÉTÉ FICTIVE SAS
BULLETIN DE SALAIRE
Période du 01/03/2026 au 31/03/2026
Salarié : Jean Exemple
Salaire brut 2 100,00
Net à payer avant impôt 1 650,40
"""

QUITTANCE = """Quittance de loyer
Mois de mars 2026
Locataire : Paul Fictif
Montant à payer : 640,00 €
"""

FACTURE_EDF = """EDF
Facture d'électricité du 12/04/2026
Consommation : 320 kWh
Client : Jean Exemple
Total TTC 84,17 €
"""

AVIS = """DIRECTION GÉNÉRALE DES FINANCES PUBLIQUES
Avis d'impôt 2026 sur les revenus de 2025
Jean Exemple
Revenu fiscal de référence : 24 000
"""

CONFIG = """
[[personnes]]
dossier = "jean"
mots = ["Jean Exemple"]
attendus = ["payslip", "taxNotice"]
depuis = "2026-02"

[[personnes]]
dossier = "paul"
mots = ["Paul Fictif"]
attendus = ["rentReceipt"]
depuis = "2026-03"
"""


class Regles(unittest.TestCase):
    def setUp(self):
        self.personnes = [
            regles.Personne("jean", ["Jean Exemple"]),
            regles.Personne("paul", ["Paul Fictif"]),
        ]

    def test_fiche_de_paie(self):
        lu = regles.lire(PAIE, self.personnes)
        self.assertEqual(lu.type, "payslip")
        self.assertEqual(lu.periode, "2026-03")
        self.assertEqual(lu.personne, "jean")
        self.assertEqual(lu.montant_centimes, 165040)
        self.assertEqual(lu.raisons, [])
        self.assertEqual(regles.nom_de_fichier(lu, ".PDF"), "2026-03_fiche-de-paie.pdf")

    def test_quittance_au_mois_ecrit_en_lettres(self):
        lu = regles.lire(QUITTANCE, self.personnes)
        self.assertEqual((lu.type, lu.periode, lu.personne), ("rentReceipt", "2026-03", "paul"))
        self.assertEqual(lu.montant_centimes, 64000)

    def test_facture_d_energie_avec_emetteur(self):
        lu = regles.lire(FACTURE_EDF, self.personnes)
        self.assertEqual(lu.type, "energyBill")
        self.assertEqual(lu.emetteur, "EDF")
        self.assertEqual(lu.periode, "2026-04")
        self.assertEqual(lu.montant_centimes, 8417)
        self.assertEqual(regles.nom_de_fichier(lu, ".pdf"), "2026-04_energie_edf.pdf")

    def test_papier_annuel_sans_mois(self):
        lu = regles.lire(AVIS, self.personnes)
        self.assertEqual((lu.type, lu.periode), ("taxNotice", "2026"))
        self.assertEqual(regles.nom_de_fichier(lu, ".pdf"), "2026_impots.pdf")

    def test_ce_qui_n_est_pas_sur_est_signale(self):
        self.assertEqual(regles.lire("Bonjour", self.personnes).raisons, ["type non reconnu"])
        sans_personne = regles.lire(PAIE.replace("Jean Exemple", "Inconnu"), self.personnes)
        self.assertIn("personne non reconnue", sans_personne.raisons)
        deux = regles.lire(PAIE + "\nPaul Fictif", self.personnes)
        self.assertIsNone(deux.personne)
        sans_date = regles.lire("Bulletin de salaire\nJean Exemple", self.personnes)
        self.assertIn("date non trouvée", sans_date.raisons)
        sans_mois = regles.lire("Bulletin de salaire 2026\nJean Exemple", self.personnes)
        self.assertIn("mois non trouvé", sans_mois.raisons)

    def test_type_ambigu_ou_facture_seule(self):
        self.assertIsNone(regles.reconnaitre_type("quittance, releve de compte"))
        self.assertEqual(regles.reconnaitre_type("facture n 12"), "other")
        self.assertEqual(regles.reconnaitre_type("facture edf kwh"), "energyBill")

    def test_date_la_plus_frequente(self):
        texte = regles.simple("le 03/02/2026, le 05/02/2026 et le 01/03/2026")
        self.assertEqual(regles.reconnaitre_periode(texte, "mensuel"), (2026, 2))
        self.assertEqual(regles.reconnaitre_periode("rien", "mensuel"), (None, None))
        self.assertEqual(regles.reconnaitre_periode("en 2025 et 2025", "annuel"), (2025, None))

    def test_emetteur_ajoute_par_la_configuration(self):
        self.assertEqual(regles.reconnaitre_emetteur("Agence Exemple, loyer", ["Agence Exemple"]), "Agence Exemple")
        self.assertIsNone(regles.reconnaitre_emetteur("Personne"))

    def test_manquants_mois_par_mois(self):
        personne = regles.Personne("jean", [], ["payslip", "taxNotice"], "2026-01")
        presents = {("payslip", "2026-02"), ("taxNotice", "2026")}
        self.assertEqual(
            regles.manquants(personne, presents, (2026, 3)),
            [("payslip", "2026-01"), ("payslip", "2026-03")],
        )
        self.assertEqual(regles.manquants(regles.Personne("x", []), set(), (2026, 3)), [])


class Rangement(unittest.TestCase):
    def setUp(self):
        self._dossier = tempfile.TemporaryDirectory()
        self.racine = Path(self._dossier.name)
        (self.racine / "entree").mkdir()
        (self.racine / "classeur.toml").write_text(CONFIG, encoding="utf-8")
        self.maintenant = datetime(2026, 4, 20, 9, 30)

    def tearDown(self):
        self._dossier.cleanup()

    def deposer(self, nom, contenu):
        (self.racine / "entree" / nom).write_text(contenu, encoding="utf-8")

    def passer(self, essai=False):
        return classeur.Classeur(self.racine, essai=essai, maintenant=self.maintenant).passer()

    def test_range_renomme_et_ecrit_l_echange(self):
        self.deposer("scan001.txt", PAIE)
        self.deposer("IMG_2.txt", QUITTANCE)
        self.deposer("note.txt", "liste de courses")
        self.deposer("ignore.docx", "pas lu")

        compte = self.passer()

        self.assertEqual(compte, {"rangé": 2, "à vérifier": 1, "doublon": 0})
        self.assertTrue((self.racine / "papiers/jean/2026/fiche-de-paie/2026-03_fiche-de-paie.txt").exists())
        self.assertTrue((self.racine / "papiers/paul/2026/quittance/2026-03_quittance.txt").exists())
        self.assertTrue((self.racine / "a-verifier/note.txt").exists())
        self.assertIn("type non reconnu", (self.racine / "a-verifier/note.txt.pourquoi.txt").read_text(encoding="utf-8"))
        self.assertTrue((self.racine / "entree/ignore.docx").exists())

        echange = json.loads((self.racine / "echange/jalon-papiers.json").read_text(encoding="utf-8"))
        self.assertEqual(echange["format"], "jalon-papiers")
        self.assertEqual([d["type"] for d in echange["documents"]], ["payslip", "rentReceipt"])
        self.assertEqual(echange["documents"][0]["montant"], 165040)
        self.assertIn({"personne": "jean", "type": "payslip", "periode": "2026-02"}, echange["manquants"])
        self.assertIn({"personne": "jean", "type": "taxNotice", "periode": "2026"}, echange["manquants"])
        self.assertNotIn({"personne": "paul", "type": "rentReceipt", "periode": "2026-03"}, echange["manquants"])
        self.assertIn("jean : fiche-de-paie 2026-02", (self.racine / "echange/manquants.txt").read_text(encoding="utf-8"))
        journal = (self.racine / "journal/classeur-20260420.txt").read_text(encoding="utf-8")
        self.assertIn("rangé : scan001.txt -> papiers/jean/2026/fiche-de-paie/2026-03_fiche-de-paie.txt", journal)

    def test_un_doublon_ne_remplace_rien(self):
        self.deposer("a.txt", PAIE)
        self.passer()
        self.deposer("b.txt", PAIE)

        self.assertEqual(self.passer()["doublon"], 1)
        self.assertTrue((self.racine / "doublons/b.txt").exists())

    def test_deux_papiers_du_meme_mois_ne_s_ecrasent_pas(self):
        self.deposer("a.txt", PAIE)
        self.deposer("b.txt", PAIE + "\nPrime exceptionnelle")
        self.passer()

        dossier = self.racine / "papiers/jean/2026/fiche-de-paie"
        self.assertEqual(sorted(p.name for p in dossier.iterdir()), ["2026-03_fiche-de-paie-2.txt", "2026-03_fiche-de-paie.txt"])

    def test_l_essai_ne_deplace_rien(self):
        self.deposer("a.txt", PAIE)
        classeur_essai = classeur.Classeur(self.racine, essai=True, maintenant=self.maintenant)

        self.assertEqual(classeur_essai.passer()["rangé"], 1)
        self.assertTrue((self.racine / "entree/a.txt").exists())
        self.assertFalse((self.racine / "papiers").exists())
        self.assertIn("rangé : a.txt", classeur_essai.lignes[0])

    def test_sans_configuration_tout_va_a_verifier(self):
        (self.racine / "classeur.toml").unlink()
        self.deposer("a.txt", PAIE)

        self.assertEqual(self.passer()["à vérifier"], 1)

    def test_janvier_compte_jusqu_a_decembre(self):
        self.maintenant = datetime(2027, 1, 5)
        manque = classeur.Classeur(self.racine, maintenant=self.maintenant).manquants()
        self.assertIn({"personne": "jean", "type": "payslip", "periode": "2026-12"}, manque)

    def test_ligne_de_commande(self):
        self.deposer("a.txt", PAIE)
        self.assertEqual(classeur.principal(["--racine", str(self.racine), "--essai"]), 0)
        self.assertTrue((self.racine / "entree/a.txt").exists())



class Lecture(unittest.TestCase):
    def test_formats(self):
        import lecture

        with tempfile.TemporaryDirectory() as dossier:
            racine = Path(dossier)
            (racine / "a.txt").write_text("Quittance", encoding="utf-8")
            (racine / "b.docx").write_text("x", encoding="utf-8")
            (racine / "c.pdf").write_bytes(b"pas un vrai pdf")
            (racine / "d.jpg").write_bytes(b"pas une vraie photo")

            self.assertEqual(lecture.texte(racine / "a.txt"), "Quittance")
            self.assertEqual(lecture.texte(racine / "b.docx"), "")
            # PDF abîmé ou pypdf absent, photo illisible ou Tesseract absent : texte vide
            self.assertEqual(lecture.texte(racine / "c.pdf").strip(), "")
            self.assertEqual(lecture.texte(racine / "d.jpg").strip(), "")


if __name__ == "__main__":
    unittest.main()
