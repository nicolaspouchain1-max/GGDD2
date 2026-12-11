# ZigZag Walk

Appli iOS : choisis une durée de marche, elle calcule ton point d'arrivée en suivant le cycle
**1ère à gauche, 1ère à gauche, 1ère à droite, 1ère à droite**, en boucle (données OpenStreetMap).

## Obtenir l'.ipa
1. Crée un dépôt GitHub (public = minutes Actions gratuites illimitées) et pousse tout ce dossier sur la branche `main`.
2. Onglet **Actions** → workflow **Build IPA** (il se lance au push, ou via *Run workflow*).
3. Une fois terminé (vert), ouvre l'exécution → **Artifacts** → télécharge `ZigZagWalk-ipa` (zip contenant `ZigZagWalk.ipa`).

## L'installer sur l'iPhone (gratuit)
L'.ipa n'est pas signé : il faut le signer avec ton Apple ID avec **Sideloadly** (Windows/Mac) ou **AltStore**.
1. Installe Sideloadly (sideloadly.io), branche l'iPhone, glisse `ZigZagWalk.ipa`, entre ton Apple ID, *Start*.
2. iPhone : Réglages → Confidentialité et sécurité → **Mode développeur** (activer, redémarrer).
3. Réglages → Général → VPN et gestion de l'appareil → fais confiance à ton Apple ID.
4. Compte gratuit : l'app expire au bout de **7 jours** (il suffit de la réinstaller ; AltStore peut la rafraîchir automatiquement).

## Régler les règles du jeu
Tout est dans `Sources/WalkEngine.swift` : cycle, seuil « tout droit », demi-tour, etc.
