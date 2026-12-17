# Mode mythique

## Accès et intention

La première victoire complète en héroïque ouvre **Mythic** à tout le compte. Un boss de zone seul ne suffit pas. L'écran de sélection conserve la liberté de partir sans légendaire. Les talents s'appliquent comme dans les deux autres difficultés. Une victoire héroïque enregistrée avant la mise à jour est reconnue.

Le joueur a choisi de conserver l'héroïque comme aboutissement de la progression. La première mesure à 24 points donnait 729 victoires sur 805. Le Mythique propose un défi supplémentaire, sans nouvelle monnaie, sans puissance exclusive et sans faire varier les ennemis selon les talents choisis. Voir les [mesures par voie](profils.md).

## Dread Ward

Les [quatorze boss possibles](boss-alternatifs.md) gardent leur mécanique héroïque. Les combats d'élite et de boss ajoutent une garde.

1. Aux tours 2, 4, 6 et suivants, l'ennemi vivant aux PV maximum les plus élevés reçoit de l'absorption. En cas d'égalité, le premier dans l'ordre de combat est choisi. Les effets de début de tour et les incantations en attente peuvent déjà avoir modifié le groupe.
2. Le nom de la garde apparaît sur la cible. Sous **End Turn**, le joueur voit le tour de la prochaine garde ou le montant à briser. Le survol donne le nom de la cible. Son intention indique aussi le danger.
3. Retirer toute l'absorption de la cible, toucher directement ses PV malgré l'absorption ou la tuer neutralise la garde. Une attaque perforante de **Deadeye Shot** fonctionne même si de l'absorption subsiste. Un changement de phase ne réarme pas une garde brisée.
4. Si la garde tient encore après les actions des compagnons et des cartes de fin de tour, le héros perd **13 PV** avant la riposte. La perte traverse l'absorption et la parade. Les protections contre la mort restent actives. Le [bilan de défaite](bilan-defaite.md) indique Dread Ward comme source.

Les ennemis des combats d'élite ont 150 % de leurs PV habituels. Les multiplicateurs des boss s'appliquent après ceux de la zone. La carte indique les PV et les éventuels dégâts supplémentaires de l'adversaire tiré. Les renforts gardent leurs valeurs ordinaires. Lorsque la deuxième valeur manque dans le tableau, les attaques du boss restent à 100 %.

| Zone | Garde | Boss historique (PV, dégâts) | Autre boss (PV, dégâts) |
|---|---:|---|---|
| Westfall | 10 | VanCleef 110 % | Iron Reaper 110 % |
| Duskwood | 14 | Morbent Fel 210 % | Gravehowl 210 % |
| Wetlands | 18 | Nek'rosh 270 %, 130 % | Mirejaw 255 %, 130 % |
| Stranglethorn | 22 | Jin'do 150 % | Gloomfang 210 %, 110 % |
| Marais | 26 | Somnus 125 % | Hollowroot 215 %, 140 % |
| Steppes | 30 | Grark 152 % | Kilnheart 152 % |
| Blackrock | 34 | Nefarian 156 % | Ashenwing 170 % |

Les expéditions ouvertes avant le [réglage de la progression](progression.md) et leurs relectures conservent les anciennes valeurs, dont les 15 PV de pénalité et la croissance de 5 par zone.

## Progression et reprise

Les victoires héroïques et mythiques sont comptées séparément par classe et par zone. Les deux contribuent aux trois mêmes déblocages de reliques par zone. Les anciennes clés conservent leurs acquis. Un nouveau départ mythique utilise `mode="mythic"` et une clé de zéro. Les anciennes expéditions à clé se terminent selon leurs règles.

La sauvegarde passe en version 12. Le combat conserve l'identifiant de la cible et l'état de sa garde. Les règles sont dans `Core/Mythic.lua`, les conditions d'accès dans `Core/Meta.lua`. Le simulateur accepte `mode=mythic` sans exiger d'historique de compte.

## Contrôles

```sh
lua5.1 Sim/tests_mythic.lua
lua5.1 Sim/tests_defeat.lua
luajit Sim/ui_harness.lua
python3 tools/profiles.py mythic --runs 35 --seed 944 --output reports/mythic.csv
```

En vol, vérifier la lecture de l'annonce sous **End Turn** avec six cartes en recharge, les deux derniers boss, un atterrissage pendant la garde et la distinction entre la dernière action du tour et le début du suivant.
