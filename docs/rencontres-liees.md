# Rencontres liées au cours d'une expédition

Les quinze histoires proposent une décision dans une zone et une seconde rencontre dans une zone ultérieure. Le titre vert foncé sur le parchemin permet de les reconnaître. Le joueur connaît le coût immédiat et la nature de la suite. Les chiffres de la seconde rencontre restent à découvrir.

Les parties déjà commencées avec la version antérieure et leurs relectures gardent la réserve historique. Dans une nouvelle campagne, les débuts d’histoire se tirent sur les cases de rencontre ordinaires, avec le même poids que les autres rencontres communes. Ils sont disponibles dès la première expédition, à tous les niveaux de difficulté. Un seul peut démarrer dans chaque zone. Une suite est garantie si le joueur atteint sa destination. Elle arrive juste après l'annonce de la nouvelle zone et son soin, avant la première étape de la carte. Si plusieurs suites arrivent ensemble, elles s'ouvrent dans l'ordre des décisions.

## Le chariot bleu

À Westfall, les Défias attaquent un marchand. Le Guerrier peut le protéger avec son bouclier. Toute classe peut chasser les bandits en perdant 5 PV.

| Décision | Destination | Suite |
|---|---|---|
| Protéger le marchand | Duskwood | Prendre 35 pièces ou accéder à sa boutique supplémentaire. Les cartes, bibelots et potions coûtent 25 % de moins. Le retrait de carte garde son tarif ordinaire. |
| Voler sa bourse | Wetlands | Gagner 45 pièces immédiatement. Deux chasseurs de primes suivent la piste. Les combattre, payer 60 pièces ou fuir par les rapides et perdre 10 PV. |
| Continuer sa route | Duskwood | Retrouver la charrette brisée et choisir entre 12 pièces ou une potion contre 4 PV. |

## Registre

Les sept classes et onze légendaires ont chacune une réponse réservée. Cette réponse reste cachée sans la classe ou la carte requise. Chaque écran conserve au moins deux réponses ordinaires, dont une toujours accessible. Le tableau indique les exceptions disponibles sur le premier ou le second écran.

| Départ | Rencontre | Destinations et enjeux | Réponse réservée |
|---|---|---|---|
| Westfall | The Blue Cart | Duskwood ou Wetlands, commerce, prime ou épave | Guerrier |
| Westfall | The Silent Buoy | Wetlands, sauver le grain ou explorer l'épave | Mage |
| Westfall | A Handful of Rye | Duskwood, partager le pain ou attirer les worgens | Druide |
| Duskwood | Ink in the Rain | Wetlands, remettre une lettre ou suivre sa carte | Prêtre |
| Duskwood | A Mirror in Two Pieces | Stranglethorn, copier une carte ou tromper la garde | A Shadow Behind |
| Duskwood | A Trail of Silk | Wetlands, profiter de la soie ou indemniser le client | Chasseur, The Golden Thread |
| Wetlands | The Brass Anchor | Stranglethorn, payer la traversée ou gagner sa solde | Voleur, The Loaded Coin |
| Wetlands | A Warm Egg | Stranglethorn ou Marais, vendre l'œuf ou retrouver le nid | Legion's Call |
| Wetlands | The Hollow Bone | Stranglethorn, répondre à l'écho ou attirer les fauves | Démoniste, The Last Snare |
| Stranglethorn | A Bottle of Rain | Marais, cultiver un jardin ou sonder le gué | Druid of the Grove |
| Stranglethorn | The Surveyor's Chain | Marais ou Steppes, être payé pour le relevé ou répondre d'une fausse carte | The Final Measure |
| Marais | An Ember in a Jar | Steppes, rallumer une forge ou recycler les cendres | The Phoenix Crown |
| Marais | A Chain of Names | Blackrock, appeler les prisonniers en renfort ou subir une poursuite | The Borrowed Hour |
| Steppes | The Glass Bridge | Blackrock, trouver une cache ou réfléchir la lave | The Black Sun |
| Steppes | A Drum Without a Beat | Blackrock, donner de faux ordres ou récupérer le cuir | The Red Tempo |

## Intégration et contrôles

- `Data/Journeys.lua` déclare 15 débuts et 31 suites dans le registre des rencontres. Chaque suite porte `node = true` pour rester hors du tirage ordinaire. Les identifiants `road_*` servent aussi au journal des choix et doivent rester stables.
- `Core/Journeys.lua` inscrit l'identifiant de la suite dans `exp.zs[origine].journey` et dans la file `exp.zs[destination].arrivals`. Aucun drapeau de compte. Une nouvelle expédition peut retrouver la même histoire et choisir une autre issue.
- Les cartes, potions, récompenses et paris utilisent les tirages ordinaires à l'ouverture de l'écran concerné. Reprendre une rencontre ou une boutique conserve les tirages, les prix et les achats. Les combats d'arrivée donnent leur récompense normale et sont comptés parmi les combats. Ils ne consomment ni case de carte ni combat facile de début de zone. Une défaite sur la route est enregistrée à l'étape 0.
- Le bot valorise la promesse affichée selon sa nature et sa distance, sans lire les futurs tirages. Pour isoler l'effet des nouvelles histoires, régler `ns.Journeys.enabled = false` dans le banc de test avant les expéditions. Ce réglage conserve les suites déjà promises. Un parcours tronqué par `zone` ou `maxzone` écarte les débuts dont une branche serait hors d'atteinte.
- `lua5.1 Sim/tests_journeys.lua` et `luajit Sim/tests_journeys.lua` couvrent tous les choix, les restrictions de classe, les reprises et deux suites dans la même zone. Le harnais d'interface charge `Sim/ui_journeys.lua` et produit les vues `journey-cart`, `journey-stall` et `journey-shop`. Il reste à observer en jeu la fréquence de ces histoires et l'attrait des solutions les plus risquées.
