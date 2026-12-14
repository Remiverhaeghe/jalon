# Relevés : analyser sur le PC, lire sur le téléphone

La version web de Jalon (voir [web.md](web.md)) tourne dans le navigateur du PC et lit les relevés de la même façon que l'application : rien n'est envoyé, le fichier reste sur l'ordinateur.

1. Sur le PC, ouvre la version web, écran « Relevés », choisis l'export CSV ou le PDF de la banque.
2. Lis l'analyse (familles, budgets, paiements qui reviennent, contrôle des soldes).
3. « Exporter en dossier chiffré » : choisis un mot de passe de 8 caractères au moins. Le fichier `jalon-releves-chiffre.json` ne contient que les lignes lues (jour, libellé, montant), chiffrées en AES-256-GCM ; le PDF ou le CSV d'origine n'y est pas.
4. Copie ce fichier sur le téléphone (câble, cloud personnel, courriel à soi-même).
5. Sur le téléphone, « Choisir un relevé » ouvre aussi ce dossier : il demande le mot de passe, puis l'analyse s'affiche à l'identique.

Sans le mot de passe, le fichier est illisible. Les choix de famille et les budgets restent dans les réglages de chaque appareil.
