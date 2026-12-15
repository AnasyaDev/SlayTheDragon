# Reliques légendaires des chemins secrets

Le joueur choisit entre deux reliques avant le combat d’élite du chemin secret. Il obtient celle qu’il a choisie en cas de victoire. La relique reste active jusqu’à la fin de l’expédition et se cumule avec la légendaire de classe. Toutes les classes peuvent la porter. L’offre se ferme dès que le joueur possède une relique légendaire.

## Quatre choix de jeu

| Relique | Effet | Décision |
| --- | --- | --- |
| Hourglass of Eternity | Le tour suivant, après la pioche, rejoue gratuitement la première attaque ou compétence admissible du tour précédent. | Ouvrir avec un coup puissant, un soin à renouveler ou une protection pour le prochain tour. |
| The Black Anvil | La première carte améliorée jouée à chaque tour coûte 1 mana de moins. Si elle est à +3, elle fait aussi piocher une carte. | Donner la priorité à une carte à +3 ou profiter immédiatement de la réduction. |
| Blood Pact | À 50 % des PV ou moins au début du tour, accorde 1 mana et soigne de 2 PV par carte jouée durant ce tour. | Enchaîner les petites cartes pour remonter en vie ou consacrer le mana à une grosse carte. |
| Crown of the Fallen | Améliore immédiatement deux cartes aléatoires. Chaque victoire avec au moins deux ennemis tués hors sbires améliore une carte de plus. | Favoriser les groupes d’ennemis pour renforcer le deck sur la durée. |

Le **Sablier** exclut les incantations, les pièges, les cartes avec Surge, les pouvoirs, les cartes à usage unique et les copies. Le sort de classe reste indépendant. Le moteur conserve le palier et la cible d’origine. Si la cible est morte, la copie vise le premier ennemi vivant ou le joueur pour une carte alliée. La copie applique les effets dans l’état du nouveau tour. Elle ne dépense ni mana ni PV supplémentaires et ne paie aucun coût facultatif Spend. Elle ne déplace aucune carte et ne peut pas se programmer elle-même.

L’**Enclume** se déclenche au jeu de la carte, même si celle-ci est déjà gratuite. Une prévisualisation du coût ne consomme rien. Le plafond des améliorations reste à +3.

Le **Pacte** vérifie le seuil au début de chaque tour, après les effets périodiques et la résolution des incantations. Le bonus dure tout le tour même si le soin fait repasser au-dessus du seuil. Une carte incantée soigne à son lancement. Les copies et le sort de classe ne soignent pas via le Pacte. Il n’impose aucune dépense de PV.

La **Couronne** tire parmi les cartes améliorables hors épiques. À l’obtention, elle sélectionne deux cartes distinctes si possible. Chaque victoire suivante accorde au plus un palier. Le décompte repart de zéro à chaque combat. Une défaite ou une fuite ne renforce aucune carte. Si toutes les cartes sont au maximum, le bonus est perdu.

## Intégration et vérification

- `Data/LegendaryRelics.lua` enregistre les quatre identifiants dans `ns.Relics` avec `noPool = true`. Les tirages ordinaires les ignorent.
- `ns.LegendaryRelics.pool(exp)` renvoie une liste neuve dans l’ordre de déclaration. `ns.LegendaryRelics.offer(exp, rng, n)` effectue un tirage sans remise de deux identifiants par défaut. Le chemin conserve les identifiants tirés pour les réaffichages et les reprises de sauvegarde.
- `ns.Expedition.gainRelic(exp, id)` applique le choix après la victoire. La limite d’une relique appartient à l’offre. Le code qui attribue une relique doit utiliser le choix enregistré.
- `Core/Expedition.lua` transmet le combat terminé aux reliques via `onCombatWon(exp, kind, fight, c)`. La Couronne utilise un flux dédié issu de la graine de l’expédition puis de celle du combat. Elle laisse les tirages de carte, de rencontre et de récompense intacts.
- L’état de combat emploie des valeurs simples dans `c.relicState`. Le simulateur tient compte du Sablier avec l’estimation existante des effets différés. Il distingue les copies en attente par carte, palier et cible, ainsi que l’utilisation de l’Enclume. Les effets personnalisés des cartes restent approximatifs dans cette estimation.
- `UI/Art/legendary_relics.lua` réutilise quatre icônes du pack et la couleur orange des légendaires.

Depuis la racine de l’addon, lancer `luajit Sim/tests_legendary_relics.lua` ou `lua5.1 Sim/tests_legendary_relics.lua`. La suite couvre le tirage, les effets de combat et d’expédition, les compagnons du Bosquet, les sauvegardes, les clones et les choix des bots. Les valeurs d’équilibrage restent à mesurer sur des expéditions complètes.
