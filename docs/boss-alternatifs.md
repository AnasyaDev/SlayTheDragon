# Deux boss par zone

Une nouvelle expédition rencontre un seul des deux boss de chaque zone. Les deux ont la même probabilité. La carte montre le nom et le portrait du boss dès la première étape. Le survol du portrait donne un conseil pour préparer le combat. Dès Duskwood, l’écran de transition annonce aussi le nom du prochain adversaire.

Le choix dépend de la graine et du rang de la zone. Il reste identique en changeant de chemin, en rechargeant une partie ou en isolant une zone pour un essai. Les expéditions et les enregistrements créés avant cette évolution conservent les sept boss historiques.

## Préparer le combat

Le tableau décrit les nouveaux adversaires. Les valeurs de dégâts sont données avant les modificateurs de zone, de Force et de défense. Les pouvoirs de la dernière colonne s’ajoutent en héroïque et en mythique. Les pouvoirs des adversaires historiques sont décrits dans [Mode héroïque](heroique.md).

| Zone et boss historique | Nouveau boss | Décision en normal | Pouvoir supplémentaire |
| --- | --- | --- | --- |
| Westfall · VanCleef | Iron Reaper | Interrompre Vent Steam empêche le gain de Force. À mi-vie, les lames passent à trois coups. | **Loose Rivet** frappe pour 6 avant la troisième carte du tour si le héros n’a aucune absorption. Jouer une défense parmi les deux premières cartes. |
| Duskwood · Morbent Fel | Gravehowl | Bloquer entièrement Rabid Bite évite Rabies. À mi-vie, le loup ajoute Rabies en main et prépare Pounce, qui peut interrompre une incantation. | **Blood Feast** donne 10 d’absorption au loup si Rabies reste en main au moment de jouer la deuxième carte. Jouer Rabies en premier ou en deuxième suffit pour une seule copie. |
| Wetlands · Nek’rosh | Mirejaw | L’armure réduit le premier coup direct de 10 à chaque tour. Commencer par une petite frappe et garder les gros dégâts pour la suite. Les effets périodiques ignorent cette armure. | **Sealed Scales** soigne le boss de 10 PV avant la troisième carte si son armure est intacte. |
| Stranglethorn · Jin’do | Gloomfang | Chaque Hexed renforce Tear Flesh de 4, jusqu’à 12. À 60 % de vie apparaît un Brain Wash Totem. | **Jungle Stalker** déclenche une frappe de 5 avant la deuxième carte Attack tant que le totem vit. Le détruire avec la première attaque. |
| Swamp of Sorrows · Somnus | Hollowroot | Chaque bourgeon endormi renforce Dream Drain de 5. Une frappe ciblée le réveille. Interrompre Scatter Seeds évite les nouvelles pousses. | **Deep Roots** donne 8 d’absorption au boss par bourgeon endormi au début du tour. |
| Burning Steppes · Grark | Kilnheart | Interrompre Stoke the Kiln ralentit le feu. À 40 % de vie, la carapace se fissure pendant deux tours et Wildfire s’allume. | **Molten Core** donne 2 de Force au boss avant la troisième carte du tour si le sol brûle. Douse permet de gagner du temps. |
| Blackrock Mountain · Nefarian | Ashenwing | À 65 % de vie, deux dragonnets éclosent. Les éliminer avant Sheltering Wings. À 30 %, Fire Shield renvoie des dégâts sur les frappes des cartes Attack et des pièges. | **Ash Tide** réagit à la quatrième carte du tour. Le dragon gagne 12 d’absorption en première phase. Tous les ennemis gagnent 8 d’absorption en deuxième phase. Le dragon frappe pour 6 en dernière phase. |

En mythique, le survol d’un boss ou d’une élite affiche aussi le montant de **Dread Ward** et les pourcentages de PV par rapport au mode normal. Les valeurs sont lues dans `Core/Mythic.lua`. Le montant de la garde dépend de la zone et le multiplicateur de vie tient compte de l’identité du boss.

## Progression, sauvegarde et mesure

- Les sept zones conservent leurs récompenses, leurs objectifs de classe et leur progression. Vaincre Ashenwing ou Nefarian termine la campagne, accorde **Dragonslayer** et permet d’obtenir le premier **Rallying Cry** du compte. Le journal et la présentation de victoire conservent le nom du dragon battu.
- `Data/Zones/Alternates.lua` complète les groupes de boss au chargement et associe chaque adversaire à son pouvoir, ses préférences face aux compagnons du Bosquet et son conseil. Les modèles et les icônes réutilisent des ressources déjà disponibles dans l’addon et le client. Les réglages de taille sont dans `UI/Art/Zones/alternates.lua`.
- `Expedition.new` enregistre la politique de tirage dans `exp.bosses`. À l’entrée dans une zone, `Bosses.pick` retient le tirage du flux `boss` correspondant au rang de cette zone, puis `exp.bossId` sauvegarde son résultat. `startFight` conserve le tirage historique du flux `combat` pour maintenir la même graine de combat à conditions égales. Les groupes explicitement forcés par les tests ou les histoires restent prioritaires.
- Le simulateur accepte `bosses=mixed` par défaut, `bosses=classic` pour les sept historiques ou `bosses=alternate` pour les sept nouveaux. Lancer les séries successivement avec les mêmes graines. Les décisions, les pertes de PV et les rencontres peuvent diverger après le premier boss. Pour comparer une zone seule, ajouter par exemple `zone=steppes`.

```sh
lua5.1 Sim/tests_bosses.lua
luajit Sim/tests_bosses.lua
luajit Sim/ui_harness.lua
for pool in classic alternate mixed
do
  luajit Sim/sim.lua runner=expedition jobs=7 bot=human runs=180 seed=18001 class=druid mode=heroic level=7 zones=7 questdone=3 path=druid_of_the_grove bosses="$pool"
done
```

Le test de règles contrôle notamment les 14 groupes, les transitions, les contres, le rechargement et une victoire contre Ashenwing. Le harnais d’interface vérifie les portraits, les infobulles, le bandeau, les phases et le bilan de victoire. Les modèles 3D et le confort de lecture pendant un vol restent à valider dans le client.
