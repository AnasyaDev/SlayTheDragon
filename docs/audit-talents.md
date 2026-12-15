# Talents et décisions de combat

## Ce que les mesures permettent de conclure

Les [séries de référence](profils.md) précèdent les réglages ci-dessous et les nouvelles routes. Elles utilisent le bot `human` à 0,5. Les valeurs sont des constats sur ces graines. Elles ne prédisent ni le taux de victoire des joueurs, ni le gain individuel d'un talent.

Le contrôle des sept arbres avec `Talent.check` couvre 97 nœuds. Les 21 spécialisations et les 23 configurations de légendaires du simulateur acceptent les 24 points. Les quatre talents communs en représentent sept. Toughness ajoute 1 ou 2 PV par rang selon la classe, Provisions donne 50 pièces, Field Medic porte le soin interzone de 50 à 65 % et Veteran's Arsenal élargit l'offre de départ. Sur les 322 parties héroïques du premier contrôle, retirer les deux rangs de Veteran's Arsenal donne 297 victoires contre 295 avec le talent. Ce faible écart ne justifie aucun changement du tronc commun.

### Les cinq premiers points du bot

| Classe | Ordre suivi | Médiane des départs avant la première victoire |
|---|---|---:|
| Druide | Living Seed ×3, Primal Instinct ×2 | 6 |
| Chasseur | Bestial Discipline ×2, Kindred Spirits ×2, Toughness | 4 |
| Mage | Toughness ×3, Frost Warding, Arcane Mind | 6 |
| Prêtre | Toughness ×3, Borrowed Time ×2 | 5,5 |
| Voleur | Toughness ×3, Opportunity ×2 | 6 |
| Démoniste | Improved Corruption ×3, Nightfall, Toughness | 2 |
| Guerrier | Unbridled Wrath ×2, Second Wind ×2, Toughness | 4 |

La série de progression contient 14 comptes par classe. Huit Démonistes gagnent au premier ou au deuxième départ. Sur la série distincte à zéro point, neuf Démonistes sur 105 gagnent dès leur première tentative, contre zéro sur 630 pour les autres classes. L'avantage initial existe donc avant le premier talent. On conserve les cartes de base pour distinguer cet effet de celui des nouvelles rencontres.

**Improved Corruption** renforçait à plein régime dès la première carte un effet cumulable coûtant 0 mana et 3 PV. Son bonus de DoT est maintenant limité au nombre de fragments détenus après paiement. Avec trois rangs, trois Corruptions de base consécutives sans dépenser de fragments ajoutent respectivement 5, 7 et 9 DoT, contre 7, 8 et 9 auparavant. Utiliser Siphon Life plus tôt réduit le prochain bonus. Cinder Brand conserve les dégâts par rang et Imp Hatchery conserve les invocations par rang.

## Trois voies à surveiller

Chaque ligne rassemble les deux séries mythiques de 35 départs, graines 944 et 1703, avec la légendaire et les 24 points. Une garde manquée correspond à une garde encore active au terme du tour.

| Voie | Victoires avant | Gardes manquées avant | Défaites dans les trois dernières zones |
|---|---:|---:|---:|
| Griffe | 55/70 | 480/2 739 (17,5 %) | 6/15 |
| Précision | 25/70 | 60/1 851 (3,2 %) | 41/45 |
| Fureur | 25/70 | 148/1 766 (8,4 %) | 34/45 |

- **Griffe.** En Ours permanent, Farouche et Shapeshifter's Ward demandent désormais un changement de type de carte de Druide. Deux attaques consécutives ne donnent aucun bonus. Enchaîner une attaque et une compétence accorde 1 Frénésie et 1 Absorb, une fois par tour. Living Seed s'active seulement au premier soin qui rend effectivement des PV dans le tour. Un soin excédentaire garde sa conversion habituelle. Les autres formes conservent leurs effets. En ouverture d'élite à 24 points, utiliser immédiatement Mangle produit 15 dégâts au lieu de 24. Mangle compte comme une compétence. Jouer une attaque de Druide avant Mangle permet de récupérer la Frénésie.
- **Précision.** Les échecs de garde sont rares et 41 des 45 défaites surviennent à partir du Marais. Le tir à deux points de visée donne 3 Absorb en plus de la pénétration. Attendre le troisième point permet toujours d'interrompre et de gagner 6 Absorb, ou 12 contre une cible protégée. L'effet du tir à un point reste inchangé.
- **Fureur.** Une paire complétée donne 3 Absorb, jusqu'à la sixième frappe. Répéter une main permet encore de finir la série pour les dégâts, tandis que Blood Rush rend 3 PV par paire. Long Measure joue à gauche et One Two à droite. Les deux coups de One Two avancent la série une seule fois. La recherche du bot distingue la main, la longueur de série, l'inversion, la réduction du prochain coût et la disponibilité du sort. Cette correction peut elle-même changer les victoires du simulateur.

Au premier contrôle après ajout des routes, Précision n'a gagné que 24 des 70 parties mythiques. Le Chasseur conserve donc sa visée quand sa cible meurt et récupère un point si un tir perforant l'achève et qu'un adversaire survit. Cette récupération ne déclenche ni Frénésie ni reconnaissance. Changer volontairement de cible en vie coûte encore un point, sauf sous Steady Position.

Ces règles s'appliquent aux trois difficultés. Les arbres, coûts d'expérience, conditions d'accès et sauvegardes restent compatibles. Le contrôle en héroïque doit vérifier la puissance du personnage équipé. Pour isoler un talent, comparer sur une même version des données deux séries de mêmes graines, en ne changeant que `--omit`. Retirer un talent ne redistribue aucun point.

## Ajustements après les premières routes

La [comparaison du lot 14](profils.md#griffe-précision-et-clocher) s'appuie sur les PV réellement perdus et récupérés au combat. Le bouclier de Pulverize varie toujours avec la Frénésie dépensée. Lancer ce sort suspend le soin de Regen au début du tour suivant. Regen baisse tout de même d'un point et déclenche Lifebloom. Les autres sources de soin et les trois autres formes ne changent pas.

Deadeye Shot à trois points soigne de 5 PV contre une cible protégée, en plus de ses 12 points d'Absorption habituels. Le tir ne consomme pas le bouclier adverse. Le soin est soumis aux restrictions de soin du combat et aux PV maximum. Le verrou du sort limite le bonus à une fois par tour.

## Vérification

Les suites ci-dessous contrôlent les rangs, les variantes de cartes, les enchaînements, les plafonds et le renouvellement des bonus. Les commandes de campagnes produisent des mesures pour la version présente dans le répertoire.

```sh
for f in Sim/tests_talents*.lua Sim/tests_paths_hunter.lua Sim/tests_paths_warrior.lua Sim/tests_paths_warlock.lua Sim/tests_druid_forms.lua
do
  luajit "$f"
done
python3 tools/profiles.py career --only warlock --runs 14 --seed 944 --output reports/warlock-career.csv
python3 tools/profiles.py mythic --only druid_of_the_claw,perfect_shot,red_tempo --runs 35 --seed 944 --output reports/paths-944.csv
python3 tools/profiles.py mythic --only druid_of_the_claw,perfect_shot,red_tempo --runs 35 --seed 1703 --output reports/paths-1703.csv
python3 tools/profiles.py veteran --runs 14 --seed 944 --output reports/heroic.csv
python3 tools/profiles.py veteran --runs 14 --seed 944 --omit field_medic --output reports/heroic-no-medic.csv
```
