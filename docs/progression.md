# Progression des sept classes

Le joueur doit sentir ce que lui apportent les épiques, ses points de talent et sa légendaire. L'Héroïque reste accessible dès la première légendaire du compte. Chaque classe peut s'y essayer sans équiper de légendaire. La cible de difficulté de fin de jeu tient compte d'une légendaire équipée.

## Protocole

Une victoire correspond à une expédition complète jusqu'au dernier boss de Blackrock. La zone atteinte est la dernière zone visitée, y compris si le joueur y perd le premier combat. Les indices vont de 1 à 7 dans l'ordre Westfall, Duskwood, Wetlands, Stranglethorn, Swamp of Sorrows, Burning Steppes, Blackrock Mountain. Une moyenne de 7 peut donc inclure des défaites.

Le bot `human` joue à 0,5 avec des boss mixtes. Les mêmes graines servent à toutes les classes et à tous les paliers d'une série. Chaque classe a le même nombre de départs. Les légendaires tournent par identifiant, trois par classe et cinq chez le Druide. Le nombre de départs par classe est un multiple de quinze. Lorsqu'une spécialisation est déjà acquise, le profil témoin utilise la même que le porteur de la légendaire. L'ordre des talents est celui de chaque arbre. Le Voleur prend désormais sa spécialisation au onzième point. Le Prêtre et le Chasseur la prennent au treizième.

Pour isoler ces effets, les onze profils ont accès aux mêmes contenus de classe et de zone, avec les histoires terminées et sans quête active. Le profil Débutant refuse les épiques et exclut celles du marchand. Le simulateur vérifie que le deck n'en contient aucune. L'accès aux épiques autorise leur acquisition en partie, sans garantir un tirage. Le talent Veteran's Arsenal peut offrir un choix dès le départ. Une relique légendaire de chemin secret est distincte de la carte légendaire de classe.

Le suivi de carrière traite séparément le véritable premier départ. Chaque compte simulé commence vide et garde sa classe. Il affronte l'écho du tutoriel au premier départ. Le bot joue la main de départ lui-même. Il enregistre les quêtes, l'expérience et les zones battues avec les fonctions de progression du jeu. Avant de repartir, il dépense les points disponibles, équipe la première légendaire obtenue et choisit sa spécialisation quand elle est accessible. Les comptes sans victoire au douzième départ restent dans le dénominateur.

## Objectifs proposés

| Profil | Talents | Épiques | Légendaire | Normal | Héroïque | Mythique |
|---|---:|:---:|:---:|---:|---:|---:|
| Débutant B0 | 0 | non | non | 0–5 % | — | — |
| Initié T0 | 0 | oui | non | 5–10 % | — | — |
| Apprenti T6 | 6 | oui | non | 15–25 % | 0–10 % | — |
| Aventurier T12 | 12 | oui | non | 30–45 % | 10–20 % | 0–5 % |
| Vétéran T18 | 18 | oui | non | 50–65 % | 20–35 % | 5–10 % |
| Maître T24 | 24 | oui | non | 70–80 % | 40–55 % | 10–20 % |
| L0 | 0 | oui | oui | 25–40 % | 10–20 % | 0–5 % |
| L6 | 6 | oui | oui | 40–55 % | 20–35 % | 5–10 % |
| L12 | 12 | oui | oui | 60–75 % | 40–55 % | 10–20 % |
| L18 | 18 | oui | oui | 80–90 % | 65–80 % | 20–30 % |
| L24 | 24 | oui | oui | 95–100 % | 85–95 % | 30–45 % |

L'écart maximal est la différence entre le meilleur et le moins bon taux de classe à profil et difficulté identiques. La limite visée est de 10 à 12 points. Les tirets désignent des cas mesurés sans objectif chiffré. Le suivi compare les paliers successifs et chaque légendaire à son témoin de même investissement. Une hausse moyenne peut masquer une baisse sur une classe.

## Validation du 17 décembre 2026

Les 48 510 campagnes couvrent 210 départs par classe, profil et difficulté, soit 1 470 par case. La dernière passe a rejoué 7 560 départs concernés par les modifications du Démoniste, du Guerrier, du Druide et du Voleur. Les autres résultats sont conservés à règles identiques. Les 1 260 essais d'une protection supplémentaire sur Guardian Spirit n'ont pas été retenus.

**21 des 28 moyennes** sont dans leur fourchette, dont les neuf de l'Héroïque. **14 des 28 écarts** entre classes sont au plus de 12 points. Chaque cellule donne le taux de victoire, la zone moyenne atteinte et l'écart maximal entre classes en points. Les taux en gras sont hors cible. Les cinq profils sans cible restent visibles.

| Profil | Normal | Héroïque | Mythique |
|---|---:|---:|---:|
| B0 | 3,9 % · 4,77 · 4,3 | 0,8 % · 3,60 · 2,9 | 0,0 % · 1,26 · 0,0 |
| T0 | **12,2 %** · 5,07 · 11,0 | 3,1 % · 3,88 · 5,2 | 0,1 % · 1,34 · 0,5 |
| T6 | 21,4 % · 5,60 · 12,4 | 7,3 % · 4,68 · 10,5 | 0,3 % · 1,88 · 1,0 |
| T12 | 31,2 % · 5,99 · 15,2 | 14,7 % · 5,33 · 10,0 | 0,9 % · 2,68 · 4,3 |
| T18 | **46,0 %** · 6,34 · 17,6 | 25,4 % · 5,94 · 11,9 | **3,3 %** · 4,02 · 8,1 |
| T24 | **69,3 %** · 6,71 · 21,9 | 53,3 % · 6,54 · 17,6 | 12,3 % · 5,29 · 15,7 |
| L0 | 30,7 % · 6,03 · 11,9 | 15,0 % · 5,53 · 8,6 | 0,9 % · 3,43 · 1,4 |
| L6 | 44,7 % · 6,30 · 20,0 | 21,2 % · 5,80 · 13,8 | **2,0 %** · 3,98 · 3,3 |
| L12 | 65,2 % · 6,63 · 17,1 | 43,5 % · 6,39 · 17,1 | **6,7 %** · 4,86 · 6,7 |
| L18 | 85,9 % · 6,89 · 16,7 | 71,6 % · 6,81 · 11,4 | 23,9 % · 5,91 · 16,7 |
| L24 | **93,2 %** · 6,96 · 11,4 | 85,4 % · 6,90 · 17,6 | 44,0 % · 6,50 · 15,2 |

Sur les 189 comparaisons entre deux paliers consécutifs de la même série, 173 gagnent en taux de victoire et 16 sont à égalité. La zone moyenne augmente dans 188 cas. La seule baisse, de 6,343 à 6,338, concerne le Démoniste entre T12 et T18 en Normal. Il gagne deux parties supplémentaires sur 210. À points identiques, équiper une légendaire améliore le taux de victoire dans 103 des 105 comparaisons et la zone atteinte dans les 105.

Une victoire représente 0,48 point pour une classe. Autour de 50 %, une estimation sur 210 départs a une marge d'incertitude d'environ 7 points à 95 % pour une classe isolée. Les sept classes partagent les mêmes graines. Il faut donc distinguer un palier presque plat d'une perte de puissance avérée. Les résultats par légendaire reposent sur 42 départs par voie de Druide et 70 pour les autres classes à chaque palier.

Les 6 930 premières campagnes de la matrice, soit 30 graines par classe, profil et difficulté, ont été rejouées sur la version réunissant les quatre ajustements. Les 24 champs de chaque départ, dont l'ordre des rencontres et les cartes jouées, sont identiques.

### Première victoire sur compte neuf

Chaque classe a 30 comptes indépendants. Les 210 comptes ont joué 1 284 expéditions. Aucun n'a terminé Blackrock au premier essai. Six y sont parvenus au deuxième, 122 au plus tard au sixième et les deux derniers au douzième. Le premier départ atteint la zone 3,63 en moyenne. La différence avec les 4,77 du profil B0 illustre le rôle des autres contenus du compte, des quêtes et de la rencontre guidée.

| Classe | Première victoire médiane | Victoire en six départs ou moins | Zone au premier départ |
|---|---:|---:|---:|
| Démoniste | 6 | 18/30 | 4,60 |
| Druide | 7 | 14/30 | 3,20 |
| Voleur | 6 | 17/30 | 3,77 |
| Prêtre | 4 | 26/30 | 3,83 |
| Guerrier | 6 | 18/30 | 2,77 |
| Chasseur | 6 | 19/30 | 3,87 |
| Mage | 7 | 10/30 | 3,37 |
| Ensemble | 6 | 122/210 | 3,63 |

Le Guerrier s'arrête presque deux zones avant le Démoniste au premier essai alors que leurs médianes de victoire coïncident. Le premier enjeu de découverte est donc la survie du Guerrier à Duskwood et aux Wetlands. Le Mage mérite un suivi distinct sur les six premiers départs. Ces comptes simulés ne mesurent ni l'apprentissage réel ni l'abandon des joueurs.

### Écarts à surveiller

- En Normal à 24 points sans légendaire, le Chasseur gagne 80,0 % des parties et le Prêtre 58,1 %. L'essai donnant 15 points d'Absorption à Guardian Spirit a porté le Prêtre à 59,0 % et réduit son résultat avec légendaire de 87,6 à 86,2 %. Le talent conserve donc son effet initial.
- Le passage de T12 à T18 en Normal mérite un nouvel essai chez le Démoniste. Sur les mêmes graines, 21 défaites deviennent des victoires et 19 victoires sont perdues. Avec légendaire à 18 points en Héroïque, Demonic Knowledge fait passer la classe de 53,3 à 67,6 %. L'écart entre les sept classes descend de 23,8 à 11,4 points.
- À 12 points avec légendaire en Héroïque, l'écart Druide–Voleur passe de 27,1 à 17,1 points. Le Voleur prend sa spécialisation dès que la troisième rangée s'ouvre. C'est un changement dans l'ordre des achats du bot. Les joueurs gardent le libre choix de leurs talents.
- À 6 et 12 points avec légendaire, le Mythique reste trop difficile. À 24 points, il atteint déjà 44,0 % pour une borne haute de 45 %. Un allègement généralisé profiterait aussi aux decks complets.

### Rencontres décisives

- En Normal sans épique ni talent, Jin'do arrête 147 des 590 groupes qui l'affrontent. Somnus arrête 133 des 280 qui lui parviennent. Le trio Peat Husk, Green Scalebane et Mist Caller fait presque autant de dégâts dans les Marais avec 109 défaites en 223 rencontres.
- En Héroïque à 12 points avec légendaire, le groupe de Nefarian bat 147 des 450 expéditions qui l'affrontent. Ashenwing en arrête 89 sur 425. À 24 points, ces bilans passent à 80 sur 686 et 22 sur 671. Les deux boss de Blackrock restent sensiblement différents.
- En Mythique à 6 points avec légendaire, The Red Champion, Vine Drummer et Lashtail Raptor arrêtent 129 des 329 expéditions confrontées au trio. À 24 points, The Cinder Smith, Ember Carrier et Vault Sentinel arrêtent 108 expéditions sur 307, contre 128 sur 444 pour le groupe de Nefarian. Les groupes ordinaires et les élites comptent autant que les boss dans le diagnostic.

### Victoires par classe

Les valeurs sont des pourcentages. Le classeur et le fichier de résultats donnent aussi la zone moyenne par classe et les résultats de chaque voie.

#### Normal

| Classe | B0 | T0 | T6 | T12 | T18 | T24 | L0 | L6 | L12 | L18 | L24 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Démoniste | 6,2 | 16,2 | 29,5 | 41,0 | 41,9 | 61,9 | 29,5 | 51,0 | 71,9 | 80,5 | 86,7 |
| Druide | 5,7 | 12,9 | 18,1 | 27,6 | 43,3 | 60,5 | 36,7 | 58,6 | 73,3 | 90,0 | 96,2 |
| Voleur | 1,9 | 9,5 | 17,1 | 26,7 | 38,1 | 70,5 | 27,6 | 39,0 | 56,2 | 86,7 | 98,1 |
| Prêtre | 1,9 | 5,7 | 18,1 | 25,7 | 50,5 | 58,1 | 27,6 | 44,3 | 57,6 | 86,7 | 87,6 |
| Guerrier | 3,8 | 12,9 | 23,8 | 35,7 | 45,2 | 75,2 | 33,3 | 38,6 | 67,1 | 75,2 | 88,1 |
| Chasseur | 4,8 | 16,7 | 22,9 | 30,0 | 47,1 | 80,0 | 35,2 | 40,5 | 63,8 | 90,0 | 97,6 |
| Mage | 2,9 | 11,9 | 20,0 | 31,9 | 55,7 | 79,0 | 24,8 | 41,0 | 66,7 | 91,9 | 98,1 |

#### Héroïque

| Classe | B0 | T0 | T6 | T12 | T18 | T24 | L0 | L6 | L12 | L18 | L24 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Démoniste | 2,9 | 5,7 | 14,8 | 21,0 | 27,1 | 54,3 | 14,3 | 23,3 | 45,2 | 67,6 | 80,0 |
| Druide | 0,0 | 2,4 | 4,3 | 12,4 | 17,1 | 46,2 | 20,0 | 30,0 | 51,4 | 72,4 | 87,1 |
| Voleur | 0,0 | 0,5 | 5,2 | 11,0 | 24,8 | 51,9 | 14,3 | 21,0 | 34,3 | 72,4 | 94,3 |
| Prêtre | 0,0 | 2,4 | 4,8 | 11,4 | 28,6 | 49,5 | 11,4 | 16,2 | 44,3 | 70,5 | 76,7 |
| Guerrier | 0,5 | 5,2 | 11,4 | 18,6 | 23,3 | 59,5 | 14,8 | 18,6 | 43,8 | 65,7 | 77,6 |
| Chasseur | 1,4 | 3,3 | 6,7 | 13,8 | 29,0 | 63,8 | 19,0 | 20,0 | 39,0 | 75,2 | 91,4 |
| Mage | 1,0 | 1,9 | 4,3 | 14,8 | 28,1 | 47,6 | 11,4 | 19,5 | 46,2 | 77,1 | 90,5 |

#### Mythique

| Classe | B0 | T0 | T6 | T12 | T18 | T24 | L0 | L6 | L12 | L18 | L24 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Démoniste | 0,0 | 0,0 | 1,0 | 4,3 | 5,2 | 20,5 | 1,0 | 2,9 | 9,5 | 21,0 | 34,8 |
| Druide | 0,0 | 0,0 | 0,0 | 0,0 | 2,4 | 8,6 | 1,0 | 1,4 | 6,2 | 23,8 | 44,8 |
| Voleur | 0,0 | 0,0 | 0,0 | 0,5 | 2,4 | 8,6 | 1,4 | 2,4 | 4,3 | 22,4 | 47,1 |
| Prêtre | 0,0 | 0,0 | 0,5 | 0,5 | 8,6 | 16,2 | 1,4 | 3,3 | 10,5 | 34,8 | 42,4 |
| Guerrier | 0,0 | 0,0 | 0,0 | 0,0 | 1,9 | 14,3 | 0,5 | 1,0 | 6,7 | 18,1 | 39,5 |
| Chasseur | 0,0 | 0,5 | 0,5 | 1,0 | 2,4 | 13,3 | 1,0 | 2,9 | 5,7 | 27,1 | 50,0 |
| Mage | 0,0 | 0,0 | 0,0 | 0,0 | 0,5 | 4,8 | 0,0 | 0,0 | 3,8 | 20,0 | 49,5 |

## Reproduire les mesures

Depuis la racine du dépôt, exécuter les séries l'une après l'autre. Le dossier de résultats peut être repris pour finir une série ou augmenter le nombre de départs. Le protocole est vérifié avant reprise.

```sh
python3 tools/progression.py reports/progression --runs 210 --seed 1009
python3 tools/progression_report.py reports/progression
python3 tools/profiles.py career --runs 30 --seed 1009 --jobs 8 --output reports/progression/career.csv
python3 tools/test_progression.py
luajit Sim/tests_progression.lua
```

- `results.csv` conserve une ligne par expédition. La graine effective est la graine de série multipliée par 1 000 003, plus le numéro de départ à partir de 1.
- `stages.csv` contient les résultats par classe et les totaux, les cibles, les gains de victoire et de zone moyenne entre paliers et en équipant la légendaire.
- `paths.csv` ventile les résultats par voie. La précision dépend du nombre de départs par voie, inférieur au total de la classe.
- `pairs.csv` compare le résultat graine par graine. On y voit les défaites devenues victoires et l'inverse, ainsi que les départs qui atteignent une zone plus lointaine ou qui s'arrêtent plus tôt.
- `encounters.csv` distingue le nombre de combats et le nombre de défaites par groupe. Un ennemi fréquent peut apparaître souvent dans la liste des morts sans avoir une forte mortalité.
- `associations.csv` compare le matériel à l'entrée de Stranglethorn. Pour une même classe, un même profil et une même difficulté, il faut au moins trois départs avec l'objet et trois sans. Les différences sont pondérées par le produit des deux effectifs divisé par leur somme. Les parcours, les autres cartes et les choix du bot peuvent expliquer une partie des écarts.
- `career.csv` donne les effectifs encore en jeu au début de chaque tentative, les premières victoires et les sommes des zones atteintes, des niveaux et des talents dépensés. Diviser par le nombre de départs de la tentative pour obtenir la moyenne.

Les résultats décrivent les décisions du bot. Pour juger de la prise en main, il faudra aussi observer des premières parties jouées en conditions réelles.

## Essais de réglage

La référence de série 944 comprend 2 940 campagnes sur les 28 combinaisons avec objectif, à raison de 15 départs par classe et combinaison. En Normal, le bot gagnait 27 parties sur 105 sans épiques ni talents et 39 sur 105 dès qu'il pouvait prendre des épiques. En Héroïque, il gagnait 95 parties sur 105 avec un arbre complet sans légendaire. En Mythique, il gagnait 66 parties sur 105 avec la légendaire et ses 24 points. Ces profils à contenu complet se distinguent des anciens essais sur compte neuf.

Les deux premiers essais ont porté sur la survie des classes et la difficulté des quatre dernières zones. Le premier, sur 1 764 campagnes, laissait le personnage équipé à 66,7 % de victoire en Héroïque au dernier palier. Le deuxième, sur 2 940 campagnes, rendait l'entrée de l'Héroïque plus progressive, mais les victoires passaient de 74,3 % à 68,6 % entre 18 et 24 points avec légendaire. Une série indépendante de 6 930 campagnes, graine de série 1009, a ensuite mesuré 52,4 % puis 69,0 % avec une première révision de l'arsenal.

### Retraits à graines identiques

Ces essais reprennent les départs de la série intermédiaire de 6 930 campagnes. Pour les cartes et les reliques, on conserve le début de campagne intact et on retire toutes les copies présentes au passage vers Stranglethorn. Le joueur peut en retrouver ensuite. Les talents sont retirés au départ sans redistribuer leurs points. Les trois premiers paliers avec points en Normal sans légendaire servent de référence, sauf pour l'arsenal qui est mesuré en Héroïque avec légendaire à 24 points.

| Retrait | Classe | Départs | Victoires avec → sans | Zone moyenne avec → sans |
|---|---|---:|---:|---:|
| Death Coil | Démoniste | 67 | 34 → 26 | 6,46 → 6,16 |
| Luminous Barrier | Prêtre | 45 | 17 → 16 | 6,31 → 6,04 |
| Stormwind Tabard | Voleur | 13 | 8 → 9 | 6,46 → 6,46 |
| The Green Hills of Stranglethorn | Chasseur | 11 | 2 → 2 | 5,73 → 5,36 |
| Second Wind | Guerrier | 90 | 33 → 27 | 6,10 → 5,90 |
| Kindred Spirits | Chasseur | 90 | 23 → 21 | 6,09 → 6,06 |
| Veteran's Arsenal | Sept classes | 210 | 145 → 134 | 6,81 → 6,73 |

Death Coil permet d'étourdir la cible, de lui infliger des dégâts et d'alimenter les fragments avec le coût en vie. Second Wind convertit la rage conservée en soins après le combat. Ce sont deux leviers de survie sur la durée. Luminous Barrier protège des coups et apporte Atonement. Le faible gain en victoires malgré une meilleure zone moyenne justifie de suivre les deux indicateurs. Les deux reliques sont peu fréquentes dans ces départs. Le résultat ne permet pas de trancher sur leur puissance. Le retrait d'une carte change aussi la pioche ultérieure.

### Règles des nouvelles expéditions

- Les trois premières zones gardent leurs coefficients ordinaires. Les quatre suivantes ont des coefficients de PV et de dégâts par zone, identiques pour les sept classes. La difficulté Héroïque sert aussi de base au Mythique, qui y ajoute ses propres règles. Les intentions utilisent le même calcul que les dégâts réellement appliqués.
- Les PV de départ sont de 42 pour le Prêtre, 43 pour le Mage, 54 pour le Druide, 60 pour le Démoniste, 62 pour le Voleur et 66 pour le Guerrier et le Chasseur. Le coût en PV du Démoniste prend ainsi plus de poids. Le Prêtre a plus de temps pour installer Atonement.
- Après les Wetlands, les compagnons du Bosquet gagnent respectivement 4, 8, 9 et 10 PV par rapport au départ. À Blackrock, l'Ours atteint 26 PV, le Félin 20 et le Sélénien 22. Un coup de base 8 laisse le Félin à 2 PV en Normal et à 1 PV en Héroïque, à pleine vie, sans modificateur supplémentaire. Les coups plus lourds et les attaques multiples restent dangereux. Un compagnon mort revient à la zone suivante.
- Provisions donne 50 pièces d'or au départ. Avec une légendaire équipée, le joueur pioche une carte de plus au premier tour de chaque combat.
- Field Medic conserve les soins de 65 % au changement de zone. Le premier sort de légendaire résolu sans terminer le combat soigne 8 PV et convertit le surplus en Absorption. Le joueur peut protéger son prochain tour de riposte ou récupérer de la vie après une blessure.
- Veteran's Arsenal au rang 2 propose trois épiques de zones déjà battues, dans la limite du contenu disponible. Celle choisie commence au niveau +2. La présence d'une épique et d'une légendaire accorde un mana de plus au premier tour. Le joueur décide comment l'utiliser.
- Le Chasseur gagne 2 points d'Absorption par rang de Thrill of the Hunt à chaque ennemi tué. Il peut ainsi éliminer un ennemi pour se protéger de ses alliés. Le Démoniste déclenche 3 points d'Absorption supplémentaires avec Grim Ward si une marque ou une effigie est active lors du premier paiement en PV du tour. Les formes permanentes du Druide ne déclenchent Living Seed qu'au premier soin du tour qui restitue effectivement des PV. L'Arbre garde sa protection de base en fin de tour. Le bonus de Living Seed s'obtient uniquement par le soin. Moonglow demande de varier les types de cartes de Druide dans le même tour en forme permanente.
- Une fois par tour, Demonic Knowledge donne 1 mana et 4 points d'Absorption lorsque le Démoniste dépense des fragments avec un sort de légendaire. Utiliser Implosion sans fragment ne déclenche pas ce bonus. Battle Ready apporte au Guerrier 2 points d'Absorption par rang au premier tour, en plus de la Rage.
- Une [garde mythique](mythique.md) manquée coûte 13 PV. Elle augmente de 4 par zone, de 10 à 34. Les boss des premières zones ont été recalés pour laisser davantage de place aux decks en construction.
- Les sauvegardes et relectures antérieures conservent leurs anciens coefficients, les PV de départ et les anciennes versions de ces talents. Les nouvelles règles ne consultent jamais le nombre total de points investis.

## Seconde série de retraits

La première validation sur 48 510 départs a servi de témoin à 3 025 retraits supplémentaires. Les cartes et les deux premiers talents du tableau sont mesurés à 12 points en Normal sans légendaire. Living Seed et Grim Ward sont mesurés à 12 points en Héroïque avec légendaire. Les reliques sont mesurées en Normal et en Héroïque, sur tous les profils sauf B0 et T0 où le bot ne dépense aucun point sans légendaire. Les retraits suivent le même protocole que les essais précédents. Ces résultats précèdent la dernière passe sur les talents de classe.

| Retrait | Classe | Départs | Victoires avec → sans | Zone moyenne avec → sans |
|---|---|---:|---:|---:|
| Death Coil | Démoniste | 122 | 56 → 47 | 6,38 → 6,21 |
| Luminous Barrier | Prêtre | 105 | 30 → 31 | 6,06 → 6,07 |
| Second Wind | Guerrier | 210 | 75 → 62 | 6,07 → 5,95 |
| Thrill of the Hunt | Chasseur | 210 | 63 → 58 | 6,10 → 5,96 |
| Living Seed | Druide | 210 | 122 → 109 | 6,49 → 6,39 |
| Grim Ward | Démoniste | 210 | 95 → 82 | 6,60 → 6,44 |
| Stormwind Tabard | Voleur | 689 | 327 → 284 | 6,16 → 6,05 |
| Stormwind Tabard | Mage | 671 | 362 → 312 | 6,42 → 6,25 |
| The Black Book | Démoniste | 383 | 199 → 157 | 6,54 → 6,26 |
| Blood Pact | Chasseur | 215 | 138 → 86 | 6,68 → 6,22 |

Blood Pact donne un mana et soigne de 2 PV par carte jouée quand le tour commence à la moitié des PV ou moins. Le gain de 24,2 points sur ces départs en fait une récompense particulièrement puissante. Il faut prendre le risque du chemin secret pour l'obtenir. Mesurer aussi les parties perdues en essayant d'y accéder avant d'en ajuster la valeur. The Black Book améliore la pioche des decks à démons. Stormwind Tabard protège le premier tour de chaque combat, ce qui facilite la préparation d'une attaque ou d'une incantation. Sur cet échantillon, aucun effet important de Luminous Barrier n'apparaît.
