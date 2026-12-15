# Mode héroïque

La première légendaire obtenue débloque la difficulté héroïque pour les sept classes.
Les 23 légendaires se débloquent au fil de 20 histoires de classe.
La référence d’équilibrage est une classe avec légendaire équipée. Partir sans légendaire reste un défi volontaire.
Les [mesures par classe](feuille-de-route.md) sont postérieures à la première série ci-dessous.
La voie de départ et la difficulté sont indépendantes. Le mode normal reste disponible. Une campagne héroïque gagnée ouvre le [Mythique](mythique.md) pour le compte. Le tirage des [boss alternatifs](boss-alternatifs.md) concerne les trois difficultés.

## Règles des boss

La carte annonce un boss parmi deux par zone. Ce tableau présente les sept adversaires historiques. Les [sept variantes et leurs contres](boss-alternatifs.md) ont chacune un pouvoir distinct.

Le survol du boss sur la carte révèle sa règle. En combat, le bandeau remplace les
pastilles d'étape par le nom du pouvoir et son état. Le compteur passe au rouge avant
la carte qui déclenche la réaction. Les infobulles du boss et de son intention donnent
le détail. Un boss étourdi ne réagit pas.

| Zone | Pouvoir | Effet et réponse possible |
| --- | --- | --- |
| Westfall | Ambush | VanCleef frappe avant la troisième carte du tour pour 5 dégâts de base. La première riposte appelle un saboteur qui pose sa mèche puis protège son chef. Interrompre la mèche gagne du temps. Éliminer le saboteur supprime les ripostes suivantes jusqu’à la fin du combat. |
| Duskwood | Plague Script | Tant que Unholy Shield réduit de moitié les dégâts, Morbent gagne aussi 6 Absorb en début de tour et ajoute Fevered Plague à la main avant la deuxième compétence du tour. Jouer Morbent’s Bane en première compétence détruit le bouclier avant la malédiction. Après le changement de phase, interrompre sa nouvelle incantation. |
| Wetlands | Blood Oath | Chaque allié vivant donne 5 Absorb au chef au début du tour du joueur. Tuer le dernier allié brise l’armure de Nek’rosh pendant un tour. Garder une attaque pour en profiter, y compris à l’arrivée des renforts. |
| Stranglethorn Vale | Twisted Offering | Avant la troisième carte, Jin’do lance Hex sur la carte la plus chère encore en main. Jouer Hexed parmi les trois premières cartes empêche cette réaction pour le tour et restaure la carte originale. Son intention Hex habituelle reste indépendante. |
| Swamp of Sorrows | Nightmare | Jouer la troisième carte pendant le sommeil de Somnus coûte 5 PV. Le réveiller à temps évite ce prix. Pendant le second sommeil, éliminer un de ses dragonnets avant la troisième carte permet de le laisser dormir sans payer ces PV ce tour. |
| Burning Steppes | Flashpoint | Chaque série de quatre cartes dans le même tour avance Wildfire d’un cran. Une fois le feu allumé, la brûlure augmente de 2. Tuer un Ember Worg annule le prochain Flashpoint de ce tour. Une seule protection peut attendre. |
| Blackrock Mountain | Shadow Echo | Les paliers de Nefarian changent la riposte. Le bandeau indique le dernier type de carte joué ou la réponse à la légendaire. En dernière phase, observer le nombre de Bone Constructs. |

Les réactions aux cartes interviennent après paiement et avant résolution. Une troisième carte qui tue un ennemi ne peut donc pas empêcher la riposte déjà déclenchée. L’offrande de Jin’do est reconnue dès le paiement. Les copies et les incantations déjà payées ne comptent pas deux fois. Les attaques spéciales conditionnelles restent hors du total des intentions ennemies.

### Nefarian et le miroir des voies

1. **Sur le trône**. Deux cartes de même type consécutives dans un tour provoquent une attaque de base 9. Alterner attaque et compétence évite cette frappe.
2. **À 75 % des PV**. Nefarian atterrit et conserve son Class Call. Son miroir remplace la riposte du trône s’il existe une légendaire équipée. Sans légendaire, les deux cartes de même type restent le déclencheur.
3. **À 25 % des PV**. La riposte aux cartes répétées revient. Ses dégâts de base sont de 6 plus 2 par Bone Construct vivant. Une attaque de zone permet de réduire la riposte avant de reprendre une série.

La limite d’une riposte par tour s’applique même si le boss change de phase. Le changement de phase efface le type précédent. Le sort qui fait atterrir le boss ne déclenche pas le miroir dans sa propre résolution. Les dégâts annoncés en combat incluent les modificateurs de zone et de Force, avant les défenses du joueur.

| Voies | Déclencheur et effet du miroir après l’atterrissage |
|---|---|
| Druide du Bosquet | Le premier soin direct d’une carte ou d’un sort du tour retire 7 PV au Druide et les rend à Nefarian. Un soin à pleine vie compte. Une potion, une copie ou un tic de Regen ne compte pas. |
| Druide Griffe, Guerrier Protection, Prêtre Discipline, Mage Givre, Chasseur Survie | Le premier lancement du sort de voie donne 8 Absorb au boss. Préférer une fin de tour sans autre frappe. |
| Prêtre Sacré ou Ombre, Guerrier Fureur, Démoniste Affliction | Le premier lancement du sort de voie soigne le boss de 5 PV. Comparer le soin obtenu au délai ajouté au combat. |
| Démoniste Démonologie, Chasseur Maîtrise des bêtes, Voleur Finesse | Un lancement du sort de voie relève un Bone Construct si aucun n’est vivant, une fois par tour au plus. |
| Autres voies | Le premier lancement du sort de voie provoque une attaque de base 4. Préparer l’absorption avant de lancer son sort. |

Le miroir emploie les actions ordinaires du boss. Le sort du héros est résolu une seule fois et son coût reste inchangé. Le bandeau et la fiche du boss affichent la réponse correspondant à la voie équipée.

## Progression et reprise

Chaque classe peut débloquer trois bibelots par zone. Une victoire héroïque contre le
boss accorde le prochain rang, même si la suite de l'expédition échoue. Les trois prises
de Westfall sont Lookout's Spyglass, Sapper's Gear et Smuggler's Lantern.

- `Core/Meta.lua` vérifie le mode à la création et comptabilise chaque boss une seule fois.
  Les anciens seuils +1, +3 et +5 comptent respectivement pour les rangs I, II et III.
- `Core/LegacyKeys.lua` conserve les anciens affixes pour les parties en cours et les archives.
  Les événements autrefois réservés à +2 rejoignent l'héroïque.
- `Core/Heroic.lua` branche les réactions sur les crochets de combat des zones.
  `Data/Heroic.lua` associe un pouvoir à chaque boss et définit le saboteur.
  Les données propres au combat vivent dans `c.zs.heroic`, cloné et sauvegardé.
- `Core/Save.lua` migre le compte au format 11. Une partie ancienne sans champ
  `mode` conserve sa clé. `Core/Record.lua` mémorise le mode des nouvelles parties.
  Les replays antérieurs peuvent diverger en cas de changement de règles ou de récompenses.
- `UI/ZoneView.lua` calcule le texte du bandeau en utilisant le même compteur que le moteur.

## Mesures historiques du 15 décembre 2026

Ces essais précèdent les contres des sept boss et le miroir de Nefarian. Voir les [mesures après réglage des voies](equilibrage-voies.md) pour la version actuelle.

Chaque ligne utilise 200 campagnes du bot `human` sur les mêmes graines. Le compte
simulé a débloqué les sept zones et les trois chapitres. La référence historique
utilise la révision `aff8b2f`, avant les trois nouveaux bibelots.

| Démoniste | Victoires sur Nefarian |
| --- | ---: |
| Ancienne version avec Everlasting Affliction | 70 % |
| Normal sans légendaire | 35 % |
| Normal avec Everlasting Affliction | 36,5 % |
| Héroïque avec Everlasting Affliction | 26 % |

Les incertitudes de chaque série avoisinent 6 à 7 points. L'écart entre les deux
séries normales ne suffit pas à conclure que la légendaire augmente les victoires.
Ce bot ne représente pas tous les styles de jeu et ces mesures concernent une seule classe.

Sur 200 départs de compte neuf, 169 joueurs simulés ont pris le grimoire et 152 ont
résolu le chapitre 1. Sur 200 départs au chapitre 3 avec quatre zones débloquées,
palier 5 et arbre à 50 %, le bot a affronté 100 gardes funestes et en a vaincu 85.

```sh
luajit Sim/tests_heroic.lua
luajit Sim/ui_harness.lua
luajit Sim/sim.lua runner=expedition runs=200 bot=human jobs=5 class=warlock zones=7 level=7 questdone=3 mode=heroic path=everlasting_affliction
```

Pour les deux comparaisons normales, utiliser `mode=normal` avec ou sans l'option `path`.

## Contrôle en jeu

Relancer le client après installation pour charger les nouveaux fichiers du TOC.
Vérifier la place du bandeau avec six bibelots, la lisibilité de l'alerte à deux
cartes, l’arrivée et la mort du saboteur, la disparition de la malédiction à la rupture du bouclier et le maintien de la sélection après un atterrissage. Vérifier les changements du bandeau de Nefarian à 75 % puis 25 % avec et sans légendaire.
Les simulations n'affichent pas les modèles 3D du client.
