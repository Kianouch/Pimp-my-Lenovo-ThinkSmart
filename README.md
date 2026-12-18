# Pimp my Lenovo ThinkSmart

Transformer trois écrans **Lenovo ThinkSmart View** (modèle CD-18781Y, Android 8.1) en tableaux muraux Home Assistant : salon, cuisine et entrée.

À l'origine, ces écrans sont verrouillés pour la visioconférence (Teams, Zoom). Le but est de les libérer, d'y faire tourner Home Assistant proprement, puis de les gérer à distance par ADB en Wi-Fi depuis un serveur de la maison.

## Où on en est

1. **Audit** des trois écrans (système, firmware, apps, performances) : à faire.
2. **Comparatif** des trois écrans : à faire.
3. **Plan d'action** écran par écran : à faire.

L'écran de la cuisine est le premier visé : l'app Home Assistant n'a pas pu y être installée, il passe par Chrome.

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
| **0.1** | 18/12/2026 | 📋 Démarrage | • Création du projet<br>• Modèle identifié : ThinkSmart View CD-18781Y, Android 8.1, trois écrans<br>• Méthode de déblocage repérée (EDL puis LineageOS 15.1) | Rien n'a encore été modifié sur les écrans |
