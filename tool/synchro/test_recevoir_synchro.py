import tempfile
import threading
import unittest
import urllib.error
import urllib.request
from http.server import ThreadingHTTPServer
from pathlib import Path

import recevoir_synchro as r


class TestRecepteur(unittest.TestCase):
    def setUp(self) -> None:
        self.dossier = Path(tempfile.mkdtemp())
        self.serveur = ThreadingHTTPServer(("127.0.0.1", 0), r.fabriquer_gestionnaire(self.dossier, "jeton-fictif"))
        self.port = self.serveur.server_address[1]
        threading.Thread(target=self.serveur.serve_forever, daemon=True).start()

    def avec_web(self):
        racine = Path(tempfile.mkdtemp())
        (racine / "index.html").write_text("<html>jalon</html>")
        (racine / "main.dart.js").write_text("//js")
        (racine.parent / "secret.txt").write_text("hors du dossier")
        self.serveur.shutdown()
        self.serveur.server_close()
        self.serveur = ThreadingHTTPServer(
            ("127.0.0.1", 0), r.fabriquer_gestionnaire(self.dossier, "jeton-fictif", racine)
        )
        self.port = self.serveur.server_address[1]
        threading.Thread(target=self.serveur.serve_forever, daemon=True).start()
        return racine

    def test_la_version_web_est_servie_sans_jeton_mais_pas_hors_du_dossier(self):
        self.avec_web()
        self.assertEqual(self.appeler("GET", "/", jeton="")[1], b"<html>jalon</html>")
        self.assertEqual(self.appeler("GET", "/main.dart.js", jeton="")[0], 200)
        self.assertEqual(self.appeler("GET", "/../secret.txt", jeton="")[0], 401)
        self.assertEqual(self.appeler("GET", "/%2e%2e/secret.txt", jeton="")[0], 401)
        # La synchro, elle, exige toujours le jeton
        self.assertEqual(self.appeler("GET", jeton="")[0], 401)

    def test_sans_dossier_web_rien_n_est_servi(self):
        self.assertEqual(self.appeler("GET", "/", jeton="")[0], 401)

    def tearDown(self) -> None:
        self.serveur.shutdown()
        self.serveur.server_close()

    def appeler(self, methode, chemin="/synchro?appli=jalon", jeton="jeton-fictif", corps=None):
        requete = urllib.request.Request(f"http://127.0.0.1:{self.port}{chemin}", data=corps, method=methode)
        if jeton:
            requete.add_header("Authorization", f"Bearer {jeton}")
        try:
            with urllib.request.urlopen(requete) as reponse:
                return reponse.status, reponse.read()
        except urllib.error.HTTPError as erreur:
            return erreur.code, erreur.read()

    def test_rien_au_depart_puis_aller_retour(self):
        self.assertEqual(self.appeler("GET")[0], 404)
        self.assertEqual(self.appeler("PUT", corps=b'{"enc":1}')[0], 200)
        self.assertEqual(self.appeler("GET"), (200, b'{"enc":1}'))
        self.assertEqual((self.dossier / "jalon.json").read_bytes(), b'{"enc":1}')

    def test_le_jeton_est_exige(self):
        self.assertEqual(self.appeler("GET", jeton="")[0], 401)
        self.assertEqual(self.appeler("PUT", jeton="autre", corps=b"x")[0], 401)
        self.assertFalse((self.dossier / "jalon.json").exists())

    def test_nom_d_appli_nettoye_et_chemin_inconnu(self):
        self.assertEqual(self.appeler("GET", "/synchro?appli=../etc")[0], 404)
        self.assertEqual(self.appeler("GET", "/autre?appli=jalon")[0], 404)

    def test_options_pour_la_version_web(self):
        statut, _ = self.appeler("OPTIONS", jeton="")
        self.assertEqual(statut, 204)

    def test_adresses_privees(self):
        self.assertTrue(r.est_prive("192.168.1.20"))
        self.assertTrue(r.est_prive("10.0.0.5"))
        self.assertFalse(r.est_prive("8.8.8.8"))
        self.assertFalse(r.est_prive("pas une adresse"))


if __name__ == "__main__":
    unittest.main()
