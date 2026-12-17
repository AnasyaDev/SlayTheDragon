# Comparaison des profils de progression

## Décision du 15 décembre 2026

Le joueur souhaite qu'une classe entièrement développée garde ses chances de victoire élevées en héroïque. Le [Mythique](mythique.md) ouvre un défi facultatif. Aucune réduction du nombre de talents actifs et aucune hausse générale des dégâts héroïques.

### Première mesure

Avant les nouvelles rencontres et les boss alternatifs, le profil `human` a joué les sept zones avec les boss historiques. Tous les départs utilisent la graine de série 1. Chaque voie avancée porte sa légendaire dès la première étape et a terminé toutes les histoires de classe. L'arbre complet dépense 24 points avec la spécialisation indiquée dans le tableau.

| Profil | Victoires | Lecture |
|---|---:|---|
| Compte neuf, normal | 0 / 735 | 105 départs par classe, niveau de contenu 1, zéro zone acquise, première quête active, sans talents ni légendaire. |
| Compte avancé, normal | 446 / 483 (92,3 %) | 21 départs par voie, sept zones et arbre complet. |
| Compte avancé, héroïque sans talents | 288 / 828 (34,8 %) | [Mesure précédente](equilibrage-voies.md), 36 départs par voie. |
| Compte avancé, héroïque avec talents | 729 / 805 (90,6 %) | 35 départs par voie. |

La cible proposée pour un compte neuf, 35 à 45 % de victoires complètes, est très éloignée du jeu actuel. La progression historique vise une première victoire après plusieurs expéditions. Cette série ne simule pas le gain de niveaux entre les tentatives. Le suivi de comptes ci-dessous mesure la première victoire sur plusieurs tentatives. À puissance maximale, le mode normal dépasse aussi la proposition initiale.

### Contrôle initial après intégration

Les boss et les rencontres liées sont tirés dans les conditions ordinaires du jeu. Tous les départs prennent les 24 points, un niveau de contenu 7, les sept zones débloquées et une légendaire. Le contrôle utilise une autre graine de série, 944. Le tableau donne les victoires complètes, avec le nombre d'essais de chaque colonne dans son titre.

| Classe | Légendaire | Spécialisation | Normal initial /21 | Héroïque initial /35 | Héroïque /14 | Essai mythique /35 | Mythique /35 |
|---|---|---|---:|---:|---:|---:|---:|
| druid | `druid_of_the_claw` | feral | 21 | 35 | 14 | 33 | 32 |
| druid | `druid_of_the_fang` | feral | 21 | 32 | 14 | 24 | 24 |
| druid | `druid_of_the_grove` | restoration | 20 | 35 | 14 | 3 | 7 |
| druid | `druid_of_the_moon` | balance | 21 | 34 | 13 | 31 | 29 |
| druid | `the_wild_within` | feral | 20 | 32 | 14 | 18 | 18 |
| hunter | `last_snare` | survival | 21 | 34 | 14 | 18 | 17 |
| hunter | `pack_echo` | beast_mastery | 21 | 34 | 14 | 20 | 19 |
| hunter | `perfect_shot` | marksmanship | 17 | 24 | 9 | 4 | 6 |
| mage | `borrowed_hour` | arcane | 20 | 32 | 14 | 14 | 20 |
| mage | `eternal_winter` | frost | 19 | 32 | 13 | 17 | 17 |
| mage | `phoenix_crown` | fire | 19 | 30 | 13 | 17 | 16 |
| priest | `golden_thread` | discipline | 16 | 29 | 13 | 24 | 23 |
| priest | `surrender_to_madness` | shadow | 19 | 33 | 14 | 23 | 23 |
| priest | `unanswered_prayer` | holy | 17 | 29 | 13 | 18 | 20 |
| rogue | `last_whisper` | assassination | 21 | 31 | 14 | 20 | 21 |
| rogue | `loaded_coin` | combat | 18 | 33 | 14 | 20 | 20 |
| rogue | `shadow_behind` | subtlety | 21 | 34 | 14 | 23 | 22 |
| warlock | `black_sun` | destruction | 18 | 29 | 8 | 1 | 7 |
| warlock | `everlasting_affliction` | affliction | 20 | 33 | 14 | 27 | 27 |
| warlock | `legion_call` | demonology | 19 | 32 | 13 | 13 | 10 |
| warrior | `final_measure` | arms | 21 | 33 | 11 | 16 | 18 |
| warrior | `immovable_object` | protection | 18 | 29 | 11 | 14 | 16 |
| warrior | `red_tempo` | fury | 18 | 30 | 10 | 11 | 13 |

La série héroïque initiale avec les rencontres donne **295 victoires sur 322 (91,6 %)**. Le premier contrôle mythique totalise **425 victoires sur 805 (52,8 %)**. Le bot a laissé passer 3 573 des 21 743 gardes (16,4 %). Les campagnes utilisent les mêmes graines entre voies. Ces mesures donnent un ordre de grandeur. Une seule victoire vaut 2,9 points sur une série de 35 et 7,1 points sur une série de 14. Comparer les moyennes avant de tirer des conclusions sur les écarts entre deux voies proches.

### Changements avant la passe d’équilibrage

- Le premier essai mythique du tableau donnait 409 victoires sur 805. La garde de Westfall passe de 16 à 10 et les PV de ses boss passent de 125 à 115 %. Le montant de la garde augmente ensuite de cinq par zone jusqu'à 40. Le Bosquet passe de 3 à 7 victoires sur les mêmes 35 départs.
- **Précision** retrouve deux talents de familier. Natural Mending soigne une fois par tour quand le familier éclaire la cible. Unleashed Fury augmente Deadeye par point de visée. Les deux bonus s'appliquent aux combats d'élite et de boss. La voie passe de 4 à 6 victoires.
- **Destruction** retrouve Improved Corruption sur Cinder Brand, le bonus de spécialisation sur les cibles marquées et Soul Siphon sur Cataclysm. La voie passe de 1 à 7 victoires. Ces adaptations des talents s'appliquent aux trois difficultés. Comme les règles de Westfall ont changé en même temps, les gains ne s'attribuent pas aux seuls talents.
- **Veteran's Arsenal**. En retirant les deux rangs sans redistribuer les points, le bot gagne 297 campagnes héroïques sur 322 (92,2 %), contre 295 (91,6 %) avec le talent sur les mêmes graines. Deux victoires d'écart ne permettent pas de conclure à un effet sur le taux de victoire. Le talent reste inchangé.
- **Point de départ du réglage**. La Griffe et la Lune gagnent respectivement 32 et 29 fois sur 35. Vérifier la défense des formes permanentes avec leurs talents. Précision, Destruction et Bosquet demandent un contrôle de leurs décisions au tour de la garde.
- **Boss**. Le dénominateur est le nombre de combats réellement engagés. Somnus arrête 41 campagnes sur 287, Hollowroot 3 sur 428. À Blackrock, Nefarian arrête 48 campagnes sur 277 et Ashenwing 54 sur 250. Dans les Wetlands, les deux adversaires réunis n'arrêtent aucune des 786 campagnes arrivées au boss.
- **Cartes rarement choisies**. Parmi celles proposées au moins 150 fois en récompense ordinaire, le bot choisit `watch_relief` 3 fois sur 315, `arms_gift` 7 sur 355 et `arcane_explosion` 8 sur 371. Ces chiffres dépendent des notes du bot, de la taille du deck et des autres offres. Aucun classement des talents individuels ne découle d'une série où tous sont appris ensemble.

## Équilibrage des voies et des boss

Les deux séries avec un compte entièrement développé ont été rejouées sur les mêmes graines de départ (944). Les valeurs de la colonne « avant » viennent du premier contrôle avec les rencontres liées et les boss alternatifs. Le bot `human` joue avec son niveau habituel (0,5). Sa lecture de la Visée et de Cataclysm a changé en même temps que les règles. Les écarts ne mesurent donc pas à eux seuls l'effet des cartes sur une personne.

| Voie | Héroïque avant /14 | Après /14 | Mythique avant /35 | Après /35 | Après en % |
|---|---:|---:|---:|---:|---:|
| `druid_of_the_claw` | 14 | 14 | 32 | 28 | 80,0 % |
| `druid_of_the_fang` | 14 | 14 | 24 | 23 | 65,7 % |
| `druid_of_the_grove` | 14 | 14 | 7 | 22 | 62,9 % |
| `druid_of_the_moon` | 13 | 13 | 29 | 25 | 71,4 % |
| `the_wild_within` | 14 | 14 | 18 | 18 | 51,4 % |
| `last_snare` | 14 | 14 | 17 | 16 | 45,7 % |
| `pack_echo` | 14 | 14 | 19 | 17 | 48,6 % |
| `perfect_shot` | 9 | 12 | 6 | 15 | 42,9 % |
| `borrowed_hour` | 14 | 14 | 20 | 17 | 48,6 % |
| `eternal_winter` | 13 | 13 | 17 | 17 | 48,6 % |
| `phoenix_crown` | 13 | 13 | 16 | 16 | 45,7 % |
| `golden_thread` | 13 | 13 | 23 | 22 | 62,9 % |
| `surrender_to_madness` | 14 | 14 | 23 | 21 | 60,0 % |
| `unanswered_prayer` | 13 | 13 | 20 | 20 | 57,1 % |
| `last_whisper` | 14 | 14 | 21 | 16 | 45,7 % |
| `loaded_coin` | 14 | 14 | 20 | 18 | 51,4 % |
| `shadow_behind` | 14 | 14 | 22 | 21 | 60,0 % |
| `black_sun` | 8 | 10 | 7 | 15 | 42,9 % |
| `everlasting_affliction` | 14 | 13 | 27 | 21 | 60,0 % |
| `legion_call` | 13 | 12 | 10 | 17 | 48,6 % |
| `final_measure` | 11 | 11 | 18 | 18 | 51,4 % |
| `immovable_object` | 11 | 11 | 16 | 14 | 40,0 % |
| `red_tempo` | 10 | 9 | 13 | 13 | 37,1 % |
| **Total** | **295/322** | **297/322** | **425/805** | **430/805** | **53,4 %** |

La moyenne héroïque passe de 91,6 à 92,2 %. En mythique, 19 voies sur 23 gagnent entre 40 et 65 % de leurs campagnes, contre 12 avant la passe. L'écart type des taux observés sur les 23 voies passe de 18,9 à 10,3 points. Ce sont des mesures descriptives sur un petit échantillon.

### Contrôle sur une deuxième série

Une seconde série (1703) reprend les huit voies modifiées. Les règles des cartes s'appliquent aux trois difficultés. Les réglages de boss concernent uniquement le Mythique. Le dernier ajustement de progression des liens a été testé sur les deux séries, puis rejoué sur le Bosquet seul. Les résultats des 22 autres voies sont inchangés.

| Voie | Série 944 | Série 1703 | Total | Victoires |
|---|---:|---:|---:|---:|
| Griffe | 28 | 27 | 55/70 | 78,6 % |
| Lune | 25 | 22 | 47/70 | 67,1 % |
| Bosquet | 22 | 15 | 37/70 | 52,9 % |
| Précision | 15 | 10 | 25/70 | 35,7 % |
| Destruction | 15 | 15 | 30/70 | 42,9 % |
| Affliction | 21 | 23 | 44/70 | 62,9 % |
| Démonologie | 17 | 20 | 37/70 | 52,9 % |
| Fureur | 13 | 12 | 25/70 | 35,7 % |

- **Griffe et Lune** gardent leurs soins. La réserve alimente l'attaque automatique en fin de tour avant de retomber à zéro. Le bonus initial de Natural Shapeshifter se gagne en alternant les types de cartes. La Griffe reste la voie la plus forte. Réduire les dégâts de Mangle et la conversion des soins excédentaires dans un essai séparé n'a pas diminué ses victoires sur les deux séries réunies.
- **Bosquet** conserve les soins réduits et gagne en puissance quand le joueur place ses liens. Le premier lien avant chaque action gagne 2 par zone après Westfall. L'essai précédent qui utilisait le bonus de PV de zone donnait 14 puis 8 victoires. Le profil de Restauration profite aussi d'un lien lors des soins ciblés sur les compagnons. Vérifier la lisibilité de cette combinaison en jeu.
- **Précision** prend davantage d'absorption avec un tir pleinement chargé contre une cible protégée. Seuls 3,2 % des gardes restent actives après le tour sur ces 70 départs. La survie dans les derniers combats reste à surveiller.
- **Démoniste**. Cataclysm permet de traverser l'absorption avec deux fragments. Les diablotins frappent plus fort à partir de deux fragments conservés. Affliction convertit 35 % des dégâts de cartes en DoT. Malgré 54,1 % de gardes manquées, ses soins lui permettent souvent de tenir.
- **Fureur** gagne 3 PV par paire de frappes avec Blood Rush. La première série reste à 13 victoires. Vérifier les décisions de fin de série avant de renforcer le soin davantage.

### Boss mythiques

Les nombres comptent les défaites sur les combats engagés. Une voie qui tombe tôt ne figure pas dans les dénominateurs suivants. Chaque paire conserve ses règles héroïques et son butin. Les [valeurs de PV et de dégâts](mythique.md) sont affichées sur la carte.

| Zone | Premier boss | Avant | Après | Second boss | Avant | Après |
|---|---|---:|---:|---|---:|---:|
| Westfall | VanCleef | 4/368 | 1/368 | Iron Reaper | 4/436 | 1/436 |
| Duskwood | Morbent Fel | 7/452 | 7/458 | Gravehowl | 3/344 | 3/344 |
| Wetlands | Nek'rosh | 0/361 | 4/365 | Mirejaw | 0/425 | 7/427 |
| Stranglethorn | Jin'do | 26/404 | 30/401 | Gloomfang | 8/379 | 16/377 |
| Marais | Somnus | 41/287 | 31/282 | Hollowroot | 3/428 | 28/422 |
| Steppes | Grark | 63/301 | 52/293 | Kilnheart | 60/361 | 45/347 |
| Blackrock | Nefarian | 48/277 | 52/279 | Ashenwing | 54/250 | 50/253 |

La différence entre Somnus et Hollowroot passe de 13,6 à 4,4 points. Les deux boss des Wetlands restent relativement accessibles. La difficulté monte surtout dans les Steppes et à Blackrock.

### Première victoire sur un compte

Avant cette passe, la version avec boss alternatifs donnait 9 victoires en 735 premiers départs en normal, toutes avec le Démoniste. Le profil `career` suit ensuite un compte par classe et par graine jusqu'à la première victoire normale, avec un plafond de douze expéditions. Il repart avec les objets et histoires débloqués, gagne son expérience réelle et dépense ses points dans l'ordre du bot. Il choisit la première légendaire obtenue et la spécialisation associée dès que possible. Il reste sur une seule classe. La graine avance de 1 000 003 à chaque nouvel essai. Les comptes sont simulés en mémoire.

Sur les 98 comptes de la série initiale, 74 terminent la campagne dans les six premières expéditions. Les 98 obtiennent une victoire au plus tard au onzième départ. La médiane vaut cinq départs. Le Démoniste arrive plus tôt que les autres, ce qui justifie un contrôle de ses premiers talents. Ce test n'indique pas de blocage général du mode normal. Aucun changement de coût en expérience ni des statistiques générales des zones en normal.

| Classe | Expéditions jouées | Médiane des départs | Victoire en six départs ou moins | Légendaire obtenue au plus tard lors de la victoire |
|---|---:|---:|---:|---:|
| Druide | 82 | 6 | 11/14 | 11/14 |
| Chasseur | 72 | 4 | 10/14 | 7/14 |
| Mage | 97 | 6 | 8/14 | 14/14 |
| Prêtre | 73 | 5,5 | 12/14 | 10/14 |
| Voleur | 79 | 6 | 8/14 | 10/14 |
| Démoniste | 36 | 2 | 14/14 | 4/14 |
| Guerrier | 68 | 4 | 11/14 | 6/14 |

## Bilan des chemins secrets

Le bot `human` joue avec un niveau de 0,5, des boss mixtes, une légendaire et 24 points. La série 944 reprend les 23 voies. Chaque voie joue 35 fois en Mythique et 14 fois en Héroïque. Les mêmes graines servent à toutes les voies. Les écarts incluent les changements de stratégie du bot, de cartes, de talents et de groupes. Ils ne mesurent pas l'effet isolé d'une relique.

| Mode | Avant les routes | Avec les routes |
|---|---|---|
| Héroïque | 297/322 (92,2 %) | 309/322 (96,0 %) |
| Mythique | 430/805 (53,4 %) | 513/805 (63,7 %) |

Sur 98 comptes neufs en Normal, la médiane de la première victoire est de 4 expéditions, contre cinq dans le contrôle précédent. Le bot a gagné au moins une fois avec 98 comptes dans la limite de douze essais.

### Les choix du bot en Mythique

Le premier essai sans escorte a donné 703 gardiens vaincus sur 709 combats. Un troisième adversaire a ensuite rejoint chaque gardien en Mythique. Le tableau distingue le choix d'une autre branche, l'ouverture de l'offre, le combat et la relique gagnée.

| Lieu | Couronne visible | Offre ouverte | Gardien affronté | Gardien vaincu |
|---|---|---|---|---|
| Duskwood | 299 | 297 | 297 | 296 |
| Stranglethorn | 249 | 243 | 243 | 233 |
| Blackrock | 182 | 171 | 170 | 144 |
| Total | 730 | 711 | 710 | 673 |

Le bot recherche les couronnes à partir de 55 % de PV et accepte plus volontiers le gardien si la case était déjà une élite. La préférence observée ne permet pas de déduire celle des joueurs. Une mort avant la zone réduit la fréquence des propositions tardives. Les quatre reliques ont été gagnées au moins une fois.

| Relique | Gagnée | Campagne remportée ensuite |
|---|---|---|
| Hourglass of Eternity | 202 | 172 |
| The Black Anvil | 132 | 80 |
| Blood Pact | 170 | 134 |
| Crown of the Fallen | 169 | 112 |

Les 42 groupes supplémentaires et les trois groupes des gardiens apparaissent tous dans les parties jouées. Les compteurs `roadsGroup` et `roadsDefeat` recensent 6 905 combats contre les 42 groupes hors gardiens, dont 48 défaites directes. Cette mesure ignore les pertes de PV qui conduisent à une défaite plus tard dans la zone.

### Contrôle de cinq voies sur deux séries

La série 1703 ajoute 35 départs par voie. La colonne de droite rassemble les 70 résultats.

| Voie | Série 944 | Série 1703 | Total |
|---|---|---|---|
| Griffe | 29 | 29 | 58/70 (82,9 %) |
| Bosquet | 27 | 20 | 47/70 (67,1 %) |
| Précision | 15 | 12 | 27/70 (38,6 %) |
| Fureur | 18 | 15 | 33/70 (47,1 %) |
| Protection | 15 | 16 | 31/70 (44,3 %) |

Précision était à 24/70 juste avant la récupération de visée et l'ajout des escortes. Le contrôle final intègre les deux changements. Les séries donnent des tendances, surtout pour les voies extrêmes. Une vérification en jeu reste nécessaire.

Les 35 premières graines sont réparties entre les classes pour limiter les ressources utilisées. Après l'ajustement de Précision et l'ajout de l'escorte, les campagnes mythiques ont toutes été rejouées. En Héroïque et en Normal, seuls les résultats concernés du Chasseur ont été remplacés, à graines constantes.

## Griffe, Précision et clocher

Sur les 23 voies en Mythique, la série 944 donne **511 victoires sur 805 (63,5 %)** après le lot 14, contre 513 sur 805 avant. Parmi les 710 gardiens affrontés, 670 ont été vaincus et autant de reliques ont été gagnées. Duskwood représente 1 défaite sur 297 défis, Stranglethorn 10 sur 243 et Blackrock 29 sur 170. Le coût net moyen par combat est respectivement de 10,14, 10,23 et 22,52 PV.

Les deux séries de départs 944 et 1703 reprennent les 70 campagnes par voie du bilan précédent, en Mythique avec 24 points et le bot `human` à 0,5. Les résultats incluent la correction des primes de Duskwood, qui peut aussi modifier l'ordre des élites suivantes. La série 3199 apporte un contrôle supplémentaire sur 35 autres départs par voie.

| Voie | Avant sur 70 | Après sur 70 | Série 3199 | Total après sur 105 |
|---|---|---|---|---|
| Griffe | 58 (82,9 %) | 50 (71,4 %) | 21/35 | 71 (67,6 %) |
| Précision | 27 (38,6 %) | 42 (60,0 %) | 18/35 | 60 (57,1 %) |

L'écart passe de 31 à 8 victoires sur les mêmes 70 départs. Le contrôle 3199 donne trois victoires d'écart. Ces échantillons renseignent sur la direction du réglage. Ils ne permettent pas d'affirmer que les voies ont la même difficulté. Sur les quatorze départs héroïques de chaque voie, le bot a gagné les 28 campagnes après ces réglages.

### Combat contre les boss

Les moyennes suivantes portent sur les 70 départs de chaque voie. Seuls les boss atteints sont comptabilisés. Les PV nets perdus sont la différence entre les PV d'entrée et de sortie du combat, y compris les combats perdus. Les soins incluent les effets des cartes, potions, talents et reliques.

| Voie | Boss atteints avant puis après | Soins moyens avant puis après | Perte nette moyenne avant puis après |
|---|---|---|---|
| Griffe | 461 → 437 | 24,7 → 19,3 PV | 11,0 → 16,9 PV |
| Précision | 449 → 462 | 6,8 → 13,6 PV | 16,9 → 12,5 PV |

- L'essai de Pulverize sans bouclier contre une cible seule a donné 58/70, comme au départ. Le garder et limiter le soin de Regen suivant à 2 PV a donné 55/70. La version retenue conserve le bouclier et suspend le soin de Regen au début du prochain tour. La réserve de Regen décroît et le tic de Lifebloom fonctionne toujours.
- Précision avait déjà passé 1 844 gardes sur 1 933. Le bonus retenu est un soin de 5 PV avec Deadeye Shot à trois points contre une cible qui possède encore de l'Absorption. Le joueur peut choisir de tirer avant de détruire le bouclier ou de garder sa visée pour interrompre une incantation.

### Contrôle de la lanterne

Sur les 297 combats du clocher de la série 944, le contrôle apparié reprend les mêmes personnages et les mêmes PV à l'entrée, avec et sans le bonus de 7 dégâts par frappe du gardien. Le coût net moyen passe de 9,40 à 10,14 PV. Le bot perd plus de PV dans 77 cas, moins dans 49 et autant dans 171. Il ne meurt qu'une fois dans chaque série. La lanterne introduit une priorité de cible mais le passage reste accessible. Vérifier en jeu si son effet est compris avant d'augmenter à nouveau la difficulté.

L'affiche WANTED remplaçait le gardien dans six cas, sans retirer le gain légendaire. Les six cas ont été rejoués après séparation du groupe secret et des élites ordinaires. Les compteurs `guardianWon` et `secretEarned` suivent séparément les victoires sur les gardiens et les objets obtenus.

### Reproduire le contrôle des voies

```sh
for seed in 944 1703 3199; do
  python3 tools/profiles.py mythic --runs 35 --seed "$seed" --only druid_of_the_claw,perfect_shot --output "reports/duo-$seed.csv"
done
python3 tools/profiles.py veteran --runs 14 --seed 944 --only druid_of_the_claw,perfect_shot --output reports/duo-heroic.csv
```

Dans les CSV, `fights`, `turns`, `damageTaken`, `healed` et `netHpLost` sont des totaux par type de combat. Diviser par `fights` pour retrouver une moyenne par combat. `spellSpent` mesure la réserve au lancement du sort de classe. `shotIntoAbsorb` distingue les tirs contre une cible protégée. `turnEndResource` mesure la réserve juste avant la fin de tour. `fatalEncounter` identifie le groupe responsable de la défaite.

## Les histoires des phénomènes

Même profil mythique avancé et mêmes 35 graines par voie que le contrôle du lot 14, série 944. Le bot `human` gagne 495 des 805 campagnes (61,5 %), contre 511 au contrôle précédent (63,5 %). L'écart par voie reste compris entre trois victoires de moins et deux de plus sur 35 essais. Les histoires liées se sont ouvertes 207 fois. Le bot a ouvert 706 chemins secrets, contre 711 précédemment.

| Zone | Rencontre atteinte | Phénomène initial conservé | Dénouement après le boss |
|---|---:|---:|---:|
| Westfall | 115 | 46 | 115 |
| Duskwood | 68 | 45 | 68 |
| Wetlands | 91 | 68 | 90 |
| Stranglethorn | 136 | 44 | 134 |
| Swamp of Sorrows | 129 | 21 | 117 |
| Burning Steppes | 109 | 0 | 92 |
| Blackrock | 83 | 19 | 65 |
| Total | 731 | 243 | 681 |

La zone est tirée au départ. Les 74 campagnes restantes ont pris fin avant la décision. Les 23 voies partagent les mêmes graines de zone et d’hésitation du bot. Les fréquences de réponse dépendent de ces tirages et de l’évaluation du deck. Trois réponses n’ont jamais été choisies spontanément dans cette série, l’écho de Duskwood, la vanne côté mer des Wetlands et le maintien de la pluie de cendres des Steppes.

Pour contrôler chaque branche, un essai séparé a imposé successivement les trois réponses de chaque zone en Normal, Héroïque et Mythique avec le Guerrier. Les 63 parcours limités à une zone, gagnés ou perdus, ont reproduit les mêmes choix et résultats sur 5 834 actions et 326 points de contrôle. Ce test vérifie la relecture. Pour comparer la puissance des réponses, il faudra les imposer sur des états de départ identiques et plusieurs séries de graines.

## Comparer une voie avec et sans légendaire

Avec `--without`, chaque spécialisation sélectionnée reçoit une ligne de référence `none_<spec>`.
Le filtre `--only` accepte une voie, une classe ou plusieurs identifiants séparés par des virgules.
Pour comparer les victoires, lire les résultats par voie dans le CSV. Le total inclut aussi les témoins.

```sh
python3 tools/profiles.py mythic --only legion_call --without --seed 944 --runs 35 --output reports/demonology.csv
python3 tools/test_profiles.py
```

La première commande simule `legion_call` et `none_demonology` sur les mêmes 35 graines. La Griffe et le Croc
partagent un seul témoin `none_feral`. La Lune utilise `none_balance`.

## Reproduire les mesures actuelles

Lancer les séries successivement à la racine de l'addon. `tools/profiles.py` produit un CSV par profil. Chaque ligne donne le profil, la graine de série, le groupe de boss, le talent retiré le cas échéant, la classe, la voie, la mesure, son identifiant et son total. Les tirages suivent `Sim/sim.lua`, avec la graine effective égale à la graine de série multipliée par 1 000 003 plus le numéro de la tentative à partir de 1.

```sh
python3 tools/profiles.py mythic --runs 35 --seed 944 --output reports/mythic.csv
python3 tools/profiles.py mythic --runs 35 --seed 1703 --only druid_of_the_claw,druid_of_the_grove,perfect_shot,red_tempo,immovable_object --output reports/roads-second.csv
python3 tools/profiles.py mythic --runs 35 --seed 1703 --only druid_of_the_claw,druid_of_the_grove,druid_of_the_moon,perfect_shot,black_sun,everlasting_affliction,legion_call,red_tempo --output reports/second.csv
python3 tools/profiles.py veteran --runs 14 --seed 944 --output reports/heroic.csv
python3 tools/profiles.py veteran --runs 14 --seed 944 --omit veterans_arsenal --output reports/no-arsenal.csv
python3 tools/profiles.py bare --runs 35 --output reports/heroic-no-talents.csv
python3 tools/profiles.py normal --runs 21 --output reports/normal.csv
python3 tools/profiles.py fresh --runs 105 --seed 944 --output reports/fresh.csv
python3 tools/profiles.py career --runs 14 --seed 944 --output reports/career.csv
```

Le profil `mid` donne 15 points à l'arbre héroïque. Le filtre `--only` accepte des identifiants de classe ou de voie séparés par des virgules. Pour estimer le poids d'un talent, comparer à graines identiques la série complète et la même série avec `--omit veterans_arsenal`, par exemple. Les points retirés ne sont pas redistribués. L'option `--bosses classic` fixe les boss historiques et `--bosses alternate` leurs variantes. Ces options conservent les nouvelles rencontres. Les séries initiales du tableau sont donc des références historiques.
