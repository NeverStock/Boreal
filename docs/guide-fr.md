# Guide de Boreal

[English](guide.md) | [Deutsch](guide-de.md) | [Español](guide-es.md) | **Français** | [Italiano](guide-it.md) | [Polski](guide-pl.md) | [Português](guide-pt.md) | [Türkçe](guide-tr.md)<br>
[Русский](guide-ru.md) | [Українська](guide-uk.md) | [Հայերեն](guide-hy.md) | [हिन्दी](guide-hi.md) | [简体中文](guide-zh-Hans.md) | [繁體中文](guide-zh-Hant.md) | [日本語](guide-ja.md) | [한국어](guide-ko.md)

## Démarrer la surveillance

1. Téléchargez le DMG et son fichier SHA-256 depuis la [dernière version](https://github.com/NeverStock/Boreal/releases/latest). [Vérifiez l’image](../SECURITY.md) avant de l’ouvrir. Cette version expérimentale n’a ni signature Developer ID ni notarisation Apple. Gardez Gatekeeper actif. Arrêtez-vous si la source est douteuse, si la somme diffère ou si macOS signale un logiciel malveillant ou un fichier endommagé.

   Pour Boreal 2.30, enregistrez les deux fichiers dans Téléchargements. Exécutez cette commande dans Terminal et vérifiez que le résultat est `Boreal-2.30.dmg: OK`.

   ```sh
   cd ~/Downloads && shasum -a 256 -c Boreal-2.30.dmg.sha256
   ```

2. Sous macOS 13 ou ultérieur, ouvrez le DMG et double-cliquez sur **Boreal Installer**. Le globe permet de changer la langue proposée par macOS. Choisissez **Surveillance** → **Installer Boreal** → **Ouvrir Boreal**. Boreal s’installe dans `~/Applications` sans droits d’administration. macOS gère les ventilateurs. Quittez l’installeur et éjectez l’image.

Cliquez sur l’icône de la barre des menus. Le graphique retrace les températures du CPU et du GPU sur la dernière minute. Sur les Mac à puce Apple compatibles, **Puissance SoC** estime la puissance instantanée de la puce en watts. Cette valeur ne mesure ni la consommation du Mac entier ni la décharge de la batterie.

**0 tr/min** indique un ventilateur à l’arrêt. Un tiret indique une mesure indisponible. La section disparaît sur les Mac sans ventilateur. Voir les [capteurs disponibles](../COMPATIBILITY.md#reading-the-display).

## Personnaliser la barre des menus

Cliquez sur la roue dentée ou appuyez sur **⌘,** pour ouvrir **Réglages**. Sous **Langue**, choisissez **Système** ou une langue. Sous **Barre des menus**, trois choix sont possibles.

- **Icône et données** — Affiche l’icône et les mesures. Vous pouvez masquer la puissance de la puce séparément.
- **Icône seule** — Conserve l’icône sans les chiffres.
- **Tout masquer** — Masque l’ensemble. Rouvrez Boreal depuis Applications pour retrouver la fenêtre.

L’icône suit le ventilateur le plus rapide, même sous le contrôle de macOS. Elle s’arrête si aucune vitesse positive n’est mesurée. L’animation se suspend si l’icône est masquée, si l’écran est en veille ou si la réduction des animations est activée. Une alerte est prioritaire si Boreal ne peut pas confirmer la reprise du contrôle par macOS.

Fermer la dernière fenêtre libère le processus d’affichage. La surveillance continue. Appuyez sur **⌘Q** pour quitter.

## La chaleur limite-t-elle les performances du Mac ?

Cliquez sur **Bridage thermique** sous le graphique pour consulter l’état thermique de macOS et, si disponibles, les limites de vitesse et de temps CPU ainsi que la limite thermique du GPU.

| État | Signification |
| --- | --- |
| **Non détecté** | Aucun indice actuel. Un bref ralentissement ou une limite sur un seul cœur peut passer inaperçu. |
| **Mesure…** | Boreal établit une référence pour la comparaison. |
| **Actif** | macOS signale une pression thermique grave ou critique qui affecte les performances. |
| **Actif (GPU)** | Le contrôleur thermique du GPU signale un plafond de performances. |
| **Baisse de performances** | Sous forte charge, le même groupe de cœurs passe plusieurs fois à des niveaux de performances inférieurs. |
| **Probable (CPU)** | La baisse coïncide avec une pression thermique accrue ou persiste lorsque le CPU est chaud. Il s’agit d’une estimation. |
| **Limite CPU confirmée** | macOS limite la vitesse ou le temps CPU à moins de 100 %. La gestion de l’alimentation peut aussi en être la cause. |
| **Aucune donnée** | La mesure est indisponible. |

Sur `Mac17,9`, **CPU en charge** est expérimental. Le contrôle a lieu environ toutes les 4 secondes en charge et toutes les 2 secondes à chaud. Il se suspend à faible charge. Le vert indique l’absence de signe, le jaune un ralentissement, l’orange une limitation probable et le rouge une limite confirmée. La pression thermique et les limites du GPU priment dans le résumé. La seule mention **Signal de limite CPU** ne prouve pas un ralentissement.

Avec un profil de ventilation vérifié, à froid, le graphique peut regrouper deux mesures toutes les 2 secondes. Les deux points sont conservés. La régulation et le diagnostic continuent à chaque cycle. Hausse de charge, alertes et changements de mode s’affichent immédiatement. La surveillance seule garde son rythme habituel.

Le contrôle supplémentaire du CPU nécessite une fenêtre visible. La température seule ne déclenche pas l’indicateur. Voir les [signaux pris en compte](../COMPATIBILITY.md#throttling-signals).

## Contrôle expérimental des ventilateurs

Le mode **Surveillance et contrôle des ventilateurs** est réservé au MacBook Pro M5 Pro identifié par `Mac17,9` en mode arm64 natif. Il nécessite une installation distincte avec droits d’administration. Lisez le [guide de configuration et de récupération](../CONTROL.md) au préalable. Pour un usage courant ou un rapport de compatibilité, choisissez **Surveillance**.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="../images/guides/fr-dark.png">
    <img src="../images/guides/fr-light.png" width="480" alt="Simulation avec seuil à 85 °C, démarrage anticipé et retour au contrôle de macOS à 77 °C">
  </picture>
</p>

Activez **Refroidissement automatique** et choisissez 75, 80 ou 85 °C sous **Seuil principal**. Si le retour automatique est activé, macOS reprend la main après 10 secondes à la température de retour ou en dessous. Si la charge remonte, la vérification peut prendre jusqu’à 3 secondes de plus. Sans retour automatique, le refroidissement seul ne suffit pas. Pour rendre la main à macOS, désactivez **Refroidissement automatique** et vérifiez que le transfert a réussi.

Le commutateur **Retour à macOS** active ou désactive le retour automatique. Cliquez sur la température et entrez un entier. Validez avec **Return** ou en quittant le champ. **Esc** annule. Une saisie invalide rétablit la valeur précédente. À 85 °C, la plage est de 55–84 °C par pas de 1 °C. Modifier le seuil conserve l’écart.

La [courbe](../images/guides/fr-curve.png) utilise la température la plus élevée entre CPU et GPU. Avec un seuil à 85 °C et un retour à 77 °C, le mode **Anticipée** peut lancer le refroidissement à 78 °C si la puce consomme au moins 35 W pendant 3 secondes.

La courbe règle les ventilateurs. Les limites thermiques d’usine restent inchangées. Les pics dépendent de la charge et du refroidissement disponible. Comparez températures, performances et vitesses dans le [test de trois minutes sur M5 Pro](benchmark.md).

## Rechercher les mises à jour

Depuis la version 2.30, Boreal recherche chaque jour les versions stables sur GitHub tant que l’app fonctionne. Désactivez **Vérifier les mises à jour chaque jour** dans les réglages pour arrêter ces vérifications. Utilisez **Rechercher les mises à jour…** dans les réglages ou par clic droit sur l’icône. Avec la version 2.29 ou antérieure, [téléchargez l’installeur](https://github.com/NeverStock/Boreal/releases/latest) une fois manuellement.

1. Consultez les versions, la taille et les notes dans la langue de publication sur GitHub. Choisissez **Plus tard** pour différer ou **Voir sur GitHub** pour les détails.
2. Cliquez sur **Télécharger**. Boreal compare la taille et le SHA-256 du DMG aux données de GitHub. Cela vérifie l’intégrité du fichier sans établir l’identité de l’éditeur. Lisez les [consignes de sécurité](../SECURITY.md#release-checks).
3. Si la source est fiable, cliquez sur **Ouvrir l’installeur**. Boreal vérifie de nouveau l’image et demande à macOS d’ouvrir l’installeur. Gardez Gatekeeper actif. Arrêtez-vous en cas d’alerte de logiciel malveillant ou de fichier endommagé.
4. Pour les ventilateurs, suivez d’abord la [procédure protégée](../CONTROL.md#set-up-from-the-disk-image) et vérifiez que macOS a repris le contrôle. Quittez Boreal avec **⌘Q** avant de choisir **Mettre à jour Boreal**. Les fichiers protégés exigent une autorisation d’administration. Rouvrez Boreal, quittez l’installeur et éjectez l’image.

## Mettre à jour ou supprimer Boreal

Conservez un DMG fiable. Ces étapes concernent **Surveillance** dans `~/Applications`. Pour une installation protégée, consultez le [guide de récupération](../CONTROL.md).

- Quittez Boreal, [vérifiez le nouveau DMG](../SECURITY.md), ouvrez **Boreal Installer** et choisissez **Mettre à jour Boreal**. La version précédente est enregistrée dans `~/Applications/.Boreal.previous`. Déplacez cette sauvegarde avant la prochaine mise à jour.
- Quittez Boreal et choisissez **Actions** → **Annuler la mise à jour** dans l’installeur. La version actuelle devient la sauvegarde.
- Désactivez **Ouvrir à la connexion**, quittez Boreal et choisissez **Actions** → **Supprimer Boreal…**. Réglages et sauvegardes sont conservés.

## Signaler la compatibilité

Ouvrez [Issues → New issue → Mac compatibility report](https://github.com/NeverStock/Boreal/issues/new?template=01-mac-compatibility.yml). Les retours sur les Mac sans ventilateur et les Mac Intel sont particulièrement utiles. Suivez le [guide](../COMPATIBILITY.md#share-a-result) et retirez les numéros de série, noms d’utilisateur et données personnelles.

[Retour à Boreal](../README.md) | [Notes de version](../CHANGELOG.md) | [Signaler une faille](../SECURITY.md#reporting)
