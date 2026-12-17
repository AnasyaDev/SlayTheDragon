# Première expédition guidée

Anazdormi, jeune dragonne de bronze, accompagne le joueur depuis le choix de classe jusqu’au premier butin. Le parcours vise deux à trois minutes de guidage, hors temps passé à terminer librement le combat. Les textes attendent la lecture ou une vraie action. Le joueur garde le choix de sa classe et de son itinéraire.

## Essayer dans Forever

- Ouvrir `/slay` ou prendre un vol. Le guide accueille aussi les anciens comptes à la prochaine sélection de classe. Cliquer sur **Guide me** puis sur un portrait.
- Une expédition déjà en cours continue normalement. Pour relancer le guide manuellement, ouvrir **Menu → Replay tutorial**. En cours de partie, **Guide next expedition** le programme pour la prochaine expédition.
- Choisir le mode Normal sans légendaire pour la rencontre guidée. Les difficultés avancées et les voies équipées conservent leurs rencontres et leurs tirages.
- **Skip tutorial** coupe le guidage du compte, y compris les futures découvertes. Dans le menu, **Replay tutorial** relance aussi les leçons de classe et les découvertes. La progression du jeu est conservée.
- **?** explique l’écran courant à la demande. **Close** rend la main au parcours en cours. **Reduce tutorial motion** désactive les mouvements du guide, **Fast mode** produit le même effet.
- Pour charger les nouveaux fichiers du manifeste, fermer et relancer le client.

## Parcours

| Moment | Expérience du joueur |
|---|---|
| Accueil | Les sept portraits, la spécialité choisie, puis le bouton de départ. |
| Westfall | La carte, puis les seules étapes accessibles. Chaque voie de départ mène au même adversaire d’entraînement. |
| Combat | Adversaire, intention, PV, mana, attaque, Absorption, mécanique de classe, fin de tour et observation. Les dégâts arrêtés et les PV perdus proviennent des événements du combat. |
| Combat libre | Le guide se retire après la première riposte. Le joueur termine le combat. |
| Butin | Or, choix de carte puis possibilité de repartir sans agrandir le deck. Le joueur peut prendre une carte à tout moment. |
| Première défaite | L’expérience, le niveau de la classe et le bouton de dépense des points. Si aucun point n’est disponible, le guide explique comment en gagner et revient au premier bilan qui en propose. |

Le Training Echo a 32 PV. Il alterne une attaque de base de 4 et un gain de 3 d’Absorption. Les règles de classe et de zone restent actives. Le Mage peut affaiblir cette attaque. Le Chasseur peut en absorber seulement 3. Le Voleur emprunte un kit d’armure pour ce seul combat.

| Classe | Exercice |
|---|---|
| Guerrier | Produire de la Rage avec Bloodrage puis la dépenser avec Heroic Strike. |
| Mage | Générer une charge avec Arcane Blast puis profiter du bonus avec Frostbolt. |
| Démoniste | Appliquer Corruption et constater les dégâts à la fin du tour. |
| Prêtre | Poser SW: Pain et repérer le gain d’Insanité. |
| Voleur | Accumuler les points de combo avec Sinister Strike et Backstab puis les dépenser avec Eviscerate. |
| Chasseur | Déclencher les attaques du familier et faire monter sa Frénésie. |
| Druide | Passer de la forme de sélénien à celle d’ours, puis utiliser Maul. |

À la première utilisation des autres classes, le parcours court conserve l’ennemi ordinaire. En Normal sans légendaire, le moteur place les cartes de la leçon en tête de la première pioche. Il ne crée aucune carte permanente. Une carte devenue injouable fait passer à la suite. Terminer son tour ou gagner immédiatement laisse la partie continuer.

## Découvertes

Feu de camp, marchand, élite, potion, boss, quête, phénomène, passage secret, première légendaire, héroïque et mythique ont chacun une intervention par compte. Le conseil de boss et la règle du phénomène dépendent de la partie. Les conseils partent après neuf secondes au minimum, avec plus de temps pour les longs dialogues. Le survol du parchemin prolonge la lecture. La première défaite possède son propre parcours manuel.

## Organisation

- `Core/Tutorial.lua` conserve l’étape, les exercices et les découvertes dans `SlayTheDragonDB.tutorial`. L’état ne contient aucune référence à l’interface. La 0.5.0 confondait les anciens comptes désactivés automatiquement et les refus explicites. La 0.5.1 leur propose le guide une fois. Le champ `skipped` mémorise désormais les refus. Les leçons commencées ou terminées conservent leur état.
- `Data/Tutorial.lua` contient l’adversaire, les dialogues, l’enchaînement et l’aide. `Data/TutorialClasses.lua` décrit les mains et les exercices. Le crochet de début de combat réordonne les cartes déjà présentes.
- `Core/Save.lua`, `Core/Expedition.lua` et `Core/Record.lua` transmettent et enregistrent le type du premier combat, `intro` ou `class`. L’action `skipTutorial` annule cette préparation avant l’entrée en combat. Le rejeu suit le même historique.
- `UI/Controller.lua` informe le guide après acceptation de l’action. `UI/TutorialOverlay.lua` calcule le rectangle des éléments dans le repère du plateau, anime la transition sur 320 ms et pose quatre voiles à 75 %. Le jeu garde la gestion des clics et du ciblage.
- `UI/TutorialGuide.lua` présente Anazdormi et son parchemin. Ses six portraits de 128 × 128 pixels dans `Media/anazdormi_*.tga` se lisent dans un médaillon de 73 pixels. Elle sourit à l’accueil, jubile au premier butin, s’inquiète face aux élites et aux boss, fait un clin d’œil devant un secret, baisse les yeux à la première défaite et s’émerveille à la première légendaire.

## Validation

```sh
lua5.1 Sim/tests_tutorial.lua
luajit Sim/tests_tutorial.lua
luajit Sim/ui_harness.lua
```

Le premier test couvre 24 graines par classe, la sauvegarde, le rejeu, les autres classes et les découvertes. Le harnais charge `Sim/ui_tutorial.lua` avec les boutons et les coordonnées résolues. Il teste aussi une fermeture en combat, le rechargement du bilan, le mode rapide, les six portraits et la disparition des conseils.

Dans le client, vérifier le cadrage du portrait, le fondu entre deux cartes, la lisibilité à petite échelle et le temps de lecture sur un premier vol. Les essais hors jeu ne mesurent pas la durée réelle d’apprentissage.
