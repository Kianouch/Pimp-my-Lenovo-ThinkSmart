# Recette commune (modèle)

Base retenue : **firmware Teams d'origine + root Magisk + moteur web récent**, comme l'écran de l'entrée. Elle s'applique sans effacer à tout écran qui sort de chez Lenovo avec le firmware Teams, donc aussi aux prochains achetés.

Chaque écran a son fichier de variables (`ecran.exemple.conf` → `<nom>.conf`). La recette est la même pour tous :

1. **Audit** en lecture seule (USB) et création du dossier de l'écran.
2. **Root** : lecture de la partition de démarrage en mode EDL, copie de secours, patch Magisk, réécriture. Rien d'autre n'est effacé.
3. **Moteur web** récent rendu obligatoire (module Magisk).
4. **Services** : microG + Play Store, ou Aurora.
5. **Nettoyage** : retrait du kiosque Kingston, de Teams, d'Intune et du MDM Lenovo.
6. **Apps** : socle commun (Home Assistant, Emby, Firefox) + options de `APPS`. L'app Home Assistant sert d'écran d'accueil et reste affichée 24 h/24, logo HA au démarrage.
7. **Réglages** : nom, luminosité, veille, densité.
8. **ADB en Wi-Fi permanent**, puis débranchement : la suite se fait sans câble.
9. **Home Assistant** : connexion de l'app (à faire sur l'écran), nom et pièce dans HA.

Les écrans qui ne sont pas sur le firmware Teams (comme le salon, version de test Kingston) sont alignés sur le même résultat sans changer leur système.
