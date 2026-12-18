# Pimp my Lenovo ThinkSmart

Transformer trois écrans **Lenovo ThinkSmart View** (modèle CD-18781Y, Android 8.1) en tableaux muraux Home Assistant : salon, cuisine et entrée.

À l'origine, ces écrans sont verrouillés pour la visioconférence (Teams, Zoom). Le but est de les libérer, d'y faire tourner Home Assistant proprement, puis de les gérer à distance par ADB en Wi-Fi depuis un serveur de la maison.

## Où on en est

1. **Audit** des trois écrans : fait (18/12/2026).
2. **Comparatif** des trois écrans : fait, voir ci-dessous.
3. **Plan d'action** écran par écran : à faire.

Matériel identique sur les trois (Snapdragon 8 cœurs, 2 Go de mémoire, écran 8 pouces 800×1280). Seul le logiciel diffère :

| | Cuisine | Entrée | Salon |
|---|---|---|---|
| Système | Teams d'origine (2020) | Teams, rooté Magisk | Kingston OS de test (userdebug) |
| Moteur web | WebView 61 (2017) ❌ | Bromite 108 ✅ | WebView 116 ✅ |
| App Home Assistant | ❌ impossible | ✅ | ✅ |
| Stockage libre | 1,5 Go | ⚠️ 159 Mo | ⚠️ 117 Mo |

**Pourquoi l'app HA ne marchait pas dans la cuisine** : le firmware Teams impose un moteur web de 2017 (WebView 61), trop vieux pour l'interface actuelle de Home Assistant. Installer une WebView récente ne suffit pas, le firmware la refuse. Il faut le root pour l'autoriser.

## Méthode envisagée

1. Branchement unique en USB-C au serveur (port USB 2).
2. Démarrage en mode EDL : appareil éteint, les deux boutons de volume enfoncés à l'allumage. L'écran reste noir.
3. Retour au firmware d'origine, puis installation de LineageOS 15.1 avec le Play Store ([guide de référence](https://github.com/pgale/lineage_15.1_Installation_TSV)).
4. Activation du débogage ADB par le réseau, puis app Home Assistant ou Fully Kiosk.

Cette méthode **efface entièrement** l'écran. Alternative étudiée : postmarketOS (Wi-Fi plus stable, son et navigateur moins aboutis). Discussion de la communauté : [forum Home Assistant](https://community.home-assistant.io/t/lenovo-thinksmart-view-rom-os-development/676324).

## Avertissement

Projet personnel, sans lien avec Lenovo. À tester à vos risques.

## Journal des versions

La plus récente en haut.

| Version | Date | Thème | Ce qui a changé | Résultat |
|:---:|:---:|---|---|---|
| **0.2** | 18/12/2026 | 🔍 Audit | • Audit en lecture seule des trois écrans par ADB en USB<br>• Cause trouvée pour la cuisine : moteur web de 2017 imposé par le firmware<br>• Comparatif des trois écrans | Rien n'a été modifié sur les écrans |
| **0.1** | 18/12/2026 | 📋 Démarrage | • Création du projet<br>• Modèle identifié : ThinkSmart View CD-18781Y, Android 8.1, trois écrans<br>• Méthode de déblocage repérée (EDL puis LineageOS 15.1) | Rien n'a encore été modifié sur les écrans |
