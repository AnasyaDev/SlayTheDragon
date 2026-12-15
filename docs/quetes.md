# Quêtes de classe et cartes légendaires

Socle du 15/12/2026. Moteur : `Core/Quests.lua` (`ns.Quest`, registre `ns.Quests`) ; histoires et rencontres :
`Data/Quests.lua` ; cartes, bibelots et ennemi d'une histoire : le fichier de la classe (`Data/Warlock.lua`) et
`Data/Quests.lua`. Tests : `Sim/tests_quests.lua` (`lua5.1` et `luajit` → `ALL PASS`). Première histoire :
Warlock Affliction. Les autres classes n'ont aucune histoire : leurs expéditions sont inchangées (rapports
identiques à graine égale, Priest et Rogue, 100 campagnes au bot `human`).

## Règles

- **Une histoire par voie de classe**, trois chapitres. Un chapitre = une case « Class Quest » (`kind = "quest"`,
  distincte de « ? ») posée sur la carte de la zone du chapitre ; elle ouvre la rencontre du chapitre, qui donne un
  **objet** (carte injouable ou bibelot) dont le texte dit comment résoudre le chapitre. Toujours une sortie :
  vendre ou refuser.
- **Une quête au plus par expédition** (`Quest.begin`, à `Expedition.new`) : le chapitre suivant de l'histoire
  de la voie des talents du compte (`unlock.spec`, nœud Specialization) si elle existe et n'est pas finie, sinon
  la première histoire non finie de la classe (ordre fixe : champ `order`, puis id). Toutes finies : aucune.
- **Case** (`Quest.placeNode`, à l'ouverture de la zone du chapitre si le personnage n'a pas encore été vu) : un
  nœud « Encounter » (à défaut « Combat ») des étapes 2 à 6, atteignable depuis le départ sans élite et
  **évitable** (le boss reste atteignable sans passer par elle). Tirage par son propre flux (`quest:<zone>`) :
  le reste de la carte est celui d'une expédition sans quête. `node.base` = genre d'origine.
- **Acquis pour le compte** : un chapitre résolu est reporté tout de suite dans `meta.quests` (`Meta.bank`,
  appelé par `Save.settle`), même si l'expédition échoue ensuite. Un chapitre non résolu est perdu avec
  l'expédition (l'objet disparaît, la case revient à l'expédition suivante, compteur à zéro).
- **Chapitre 3 résolu** : la légendaire de l'histoire est débloquée pour le compte (et entre au deck de
  l'expédition en cours s'il n'en a pas déjà une).

### Objets de quête (`questItem = true`)

Carte : type `skill`, rareté `basic`, coût 0, `unplayable`, `noReward`, `noUpgrade` ; texte « Quest. » puis
l'indice. Bibelot : `noPool`, `questItem`. Jamais tirés (récompenses, marchand, rencontres, progression), jamais
retirés ni copiés (`Expedition.act` refuse avec la raison `"locked"`, `X.EVENT_REASONS.locked` = « This card can't
be removed or copied. » ; ils ne sont pas proposés dans `choices` ni dans les sélections de rencontre), ni améliorés
(`Expedition.canUpgrade`), ni transformés (`Card.applyTransforms`). Ce ne sont **pas** des Curses (aucun effet de
Curse ne les vise ou ne les compte). Une carte objet est piochée comme une carte injouable (elle tient une place
dans la main).

### Cartes légendaires (`rarity = "legendary"`)

- **Une par deck.** Jamais dans les récompenses, l'étal du marchand, les chutes d'élite ni les rencontres
  (`Card.pool`, `Expedition.cardPool`, `Expedition.epicPool` l'excluent : `Card.locked`). Ni retirée, ni copiée,
  ni transformée, ni améliorée (`noUpgrade`).
- **En jeu dès le début de chaque combat** : `Combat.new` la pose dans `c.legendary = { id, up, uid }` (hors de
  toute pile, comme une épique) ; ses `deckHooks` passent dans `c.passives`.
- **Voie de départ** (`path`) : au départ, le joueur peut commencer avec une légendaire débloquée (ou aucune).
  `Meta.expeditionOpts(meta, class, { path = id | "none" })` valide (`nil, "path locked"` si ce n'est pas une
  légendaire de la classe débloquée par le compte) ; `Expedition.new{ path = id }` l'ajoute au deck de départ
  (`exp.legend` ; `exp.path` est la liste des nœuds visités). `Save.start` garde `path` ; bilan : `summary.legend`
  (`Meta.record`) et `legend` dans l'entrée du journal (`Expedition.summary`).
- Plaque « Legendary » (en-tête, `Core/Language.lua`) : « in play from the start of combat, one per deck. »

### Épiques temporaires (`temporary = true`)

« Single use. » : une épique qui se pioche et se joue comme une carte (pas dans `c.epic`) et **quitte le deck de
l'expédition après le combat où elle a été jouée**, gagné ou perdu (`Expedition.dropUsedTemporary`,
`stats.temporaryUsed`). Pas comptée par `epicCount` / `epicIndices` (ni remplacée au plafond), jamais transformée.
Proposée comme les autres épiques de la classe (chute d'élite, emplacement épique du marchand) une fois débloquée
(`questUnlock`) ; « une épique déjà obtenue ne retombe pas » (`exp.epicTaken`) vaut aussi pour elle dans
l'expédition. Plaque « Single use » (en fin de texte : « lost after the combat it is played in. »).

### Épiques : plusieurs par deck

Rappel (décision du 19/11/2026, `docs/expedition.md`) : un deck garde **plusieurs** épiques. Seule la légendaire
est unique.

## Données

```lua
-- Data/Quests.lua
Quest.define("warlock_affliction", {
  class = "warlock", spec = "affliction", order = 1,
  name = "The Darkbinder's Pact", npc = "Gakin the Darkbinder", legendary = "everlasting_affliction",
  chapters = {
    { zone = "westfall", event = "quest_sealed_grimoire", item = { card = "sealed_grimoire" },
      goal = { "winWithout", "attack" }, reward = { { "transform", "summon_doomguard" } } },
    …
  },
})
```

Fiches immuables après le chargement (`Quest.define` pose `ch.n`, `ch.story`). Rencontre d'un chapitre :
`node = true` (jamais tirée, ouverte seulement par la case), `quest = { histoire, chapitre }`, `rarity = "story"`,
pas de champ `zone` (la zone est celle du chapitre ; le compte des rencontres de zone ne change pas), réponses
`{ "questTake" }` (prend l'objet) et `{ "questDecline" }` (vend ou refuse ; autres effets à côté, par exemple
`{ "gold", 40 }`). `Meta.commonContent` ne liste pas ces rencontres.

Cartes débloquées par un chapitre : `questUnlock = { histoire, chapitre }` (`Expedition.unlocked` : chapitre acquis
par le compte au départ, `exp.unlock.quests`) ; hors de la grille des niveaux (`Meta.classContent`).

Textes : la quête se devine par le texte de l'objet seul (comme les cartes de quête de Slay the Spire 2). Le
personnage dit d'où vient l'objet et qu'il ne sait pas s'en servir ; le gain affiché d'une réponse nomme l'objet
(« Quest card: Sealed Grimoire. », « Relic: Hollow Soulstone. ») sans la condition ni la récompense ; une réponse de
feu de camp affiche son coût (« Lose 15 HP. Fight. »), pas l'adversaire ni le gain.

### Conditions (`Quest.GOALS`)

Les combats d'une expédition qui porte une quête active ou une épique temporaire tiennent des compteurs
(`c.tally`, `Combat.new{ tally = true }`, posé par `Expedition.wantsTally`) : `type:<type>` (cartes jouées par type),
`used:<id>` (épiques temporaires jouées), `kills`, `dotKills` (ennemis, serviteurs compris, tués par un tic de DoT).
Sans quête ni épique temporaire, aucun compteur : le combat est celui d'avant.

| Genre | Données | Résolution (objet porté) |
| --- | --- | --- |
| `winWithout` | `{ "winWithout", type }` | un combat gagné sans carte de ce type jouée |
| `count` | `{ "count", compteur, steps = { 5, 15 } }` | compteur cumulé sur les combats **gagnés** de l'expédition ; paliers (`stage`) ; résolu au dernier |
| `campfire` | `{ "campfire", fight = { ennemis }, kind = "elite", cost, label, text }` | réponse du feu de camp à la place du repos et de l'amélioration : coûte `cost` PV (absente si elle tuerait : `hp`), lance le combat (`Expedition.startFight` avec `extra.group`) ; victoire = résolu ; la récompense est celle d'un combat de ce genre |

### Gains (`Quest.REWARDS`)

`{ "transform", id }` (la carte objet devient `id` à la même place ; épique notée obtenue), `{ "card", id }`,
`{ "removeItem" }` (la carte objet quitte le deck), `{ "legendary", id }` (entre au deck sauf s'il a déjà une
légendaire).

## État

- Expédition : `exp.quest = { story, chapter, zone, status, node, met, progress, stage, fight, doneAct,
  doneFloor }` ; `status` : `"pending"` (personnage pas encore vu), `"active"` (objet pris), `"declined"`,
  `"done"`. `exp.legend` (légendaire de départ), `exp.unlock.quests` (copie de `meta.quests` au départ),
  `stats.temporaryUsed`. Données simples ; `Expedition.VERSION` reste 9 (champs facultatifs).
- Compte : `meta.quests = { [histoire] = chapitres acquis }` (jamais en baisse). `Save.VERSION = 10` : migration
  9 → 10 = `Save.normalize` (une méta v0.3.0 sans le champ reçoit `{}`), validée par `Save.validate`.
- Bilan (`Meta.record` → `summary.quest = { story, chapter, status, unlocks = { cards, legendary } }`, `unlocks`
  seulement si ce chapitre vient d'être acquis).
- Enregistrement (`Core/Record.lua`) : `start.path`, `start.quest` ; un enregistrement avec quête ou voie se
  rejoue à l'identique (test « replay »). `Sim/replay.lua` affiche la quête et la voie.

## API de lecture pour l'interface

| Appel | Rend |
| --- | --- |
| `ns.Quest.view(exp)` | `nil` sans quête, sinon `{ story, chapter, chapters, name, npc, zone, status, item = { card \| relic }, goal (genre), node (id de la case ou nil), here (case sur la carte en cours), met, progress, steps, stage }` (`progress`/`steps`/`stage` : genre `count`, combat en cours compris) |
| `ns.Quest.progress(exp)` | `n, steps` (genre `count`, combat en cours compris) ou `nil` |
| `ns.Quest.isQuestEvent(id)` | la rencontre est-elle une rencontre de quête (habillage propre : `ns.Events[id].quest`, `speaker`, `npc`) |
| `ns.Quest.legendaries(meta, class)` | `{ { id, story, unlocked } }` pour l'écran de départ (choix de la voie) |
| `ns.Quest.legendaryUnlocked(meta, id)` | booléen |
| `ns.Quest.unlockedCards(meta, class)` | ids des cartes `questUnlock` acquises (écran de progression) |
| `ns.Quest.chapterUnlocks(story, n)` | `{ cards = { ids }, legendary = id? }` (bilan, aperçu) |
| `ns.Quest.stories(class)`, `ns.Quests[id]`, `ns.Quest.chapterDef(story, n)` | histoires et fiches |
| `Expedition.NODE_KINDS.quest` | `{ name = "Class Quest", manual = true }` (jamais tirée par la carte ; nœud d'origine : `node.base`) |
| `Expedition.campActions(exp)` | entrées `{ id = "quest:<histoire>", label, text, def, quest = true }` ; action `{ "campAction", id }` ; refus `"hp"` |
| `exp.combat.legendary` | `{ id, up, uid }` de la légendaire en jeu (à afficher comme l'épique) |
| `Card.isLegendary(d)`, `Card.isQuestItem(d)`, `Card.isTemporary(d)`, `Card.locked(d)` | aides de fiche |
| `Meta.expeditionOpts(meta, class, { path })` | refus `"path locked"` |
| plaques `legendary`, `questItem`, `temporary` (`Core/Language.lua`) | mots-clés affichés |

Art (`UI/Art/warlock.lua`) : icônes des cartes et du bibelot de quête (trois états de la pierre : `stages`),
couleur et encre de classe, personnage `Art.npcs.gakin`, modèle `Art.enemies.doomguard`. Interface (15/12/2026,
`docs/interface.md`, « Quêtes de classe et légendaires ») : case « Class Quest » sur la carte, rencontre habillée
(sceau, halo, encre de la classe ; objet dans la case de la réponse), carte de quête, voie de départ sur l'accueil
(`legend:<id>`, `Controller.start(class, key, seed, path)`), carte légendaire et jeton en combat, épique temporaire,
réponse du feu de camp, Hollow Soulstone à trois états (`stage` 0 vide, 1 à moitié pleine, 2 pleine, sans compteur
affiché). Reste hors de cette piste : le bilan (`summary.quest`). Ajout de lecture côté interface seulement
(`UI/Controller.lua`) : `C.legendaryOpen(class, id)`.

Corrigé le 15/12/2026 : la légendaire de départ est dans `exp.legend` (elle était dans `exp.path`, écrasé par la
liste des nœuds visités à l'ouverture de la carte) ; l'option externe reste `path` (`opts.path`, `path=`, `start.path`).

## Warlock Affliction : « The Darkbinder's Pact » (Gakin the Darkbinder)

| Ch. | Zone | Objet | Résolution | Gain |
| --- | --- | --- | --- | --- |
| 1 | Westfall | carte Sealed Grimoire (« It opens for a warlock who wins without striking. ») ; ou la vendre +40 po | un combat gagné sans Attack jouée, le grimoire au deck | il devient **Summon Doomguard** |
| 2 | Duskwood | bibelot Hollow Soulstone (« It fills when enemies die slowly. ») ; ou refuser | 5 puis 15 ennemis tués par un tic de DoT (combats gagnés de la même expédition) : vide → à moitié pleine → pleine | **Major Soulstone** au deck, proposable ensuite |
| 3 | Swamp of Sorrows | carte Ritual Candles (« The circle is drawn where a fire already burns, and paid in blood. ») ; ou refuser | au feu de camp, « Draw the circle » (gain affiché « Lose 15 HP. Fight. » ; à la place du repos et de l'amélioration) : combat contre un Doomguard (élite), gagné | **Everlasting Affliction** au deck, débloquée ; les bougies partent |

- **Summon Doomguard** : épique temporaire, Demon (emplacement des démons), coût 2, sans amélioration ; « End of
  turn: deal 15 to all. Single use. » Gain du chapitre 1 ; ensuite proposable comme les épiques du Warlock,
  toujours temporaire.
- **Major Soulstone** (id `major_soulstone` : `soulstone` existe déjà, Power de Demonology) : Power, coût 1,
  « Last Breath: return to 30% of max HP, +2 mana next turn. » ; +1 coût 0, +2 40 %, +3 Innate. Last Breath à
  part de Soulstone (`Combat.lastBreath(c, "major_soulstone")`) : les deux peuvent servir dans le même combat.
- **Doomguard** (ennemi, élite, 110 PV) : cycle Cleave 13 → Cripple 6 + Demoralized 1 → Doom Bolt 18 (incantation,
  interruptible) ; sous 50 % de ses PV, « Unbound » : Strength 3.
- **Everlasting Affliction** (légendaire) : « Card damage is applied as DoT instead. » Tout coup de l'effet
  `damage` d'une carte jouée sur un ennemi (Attack, Cast résolue, « to all ») est posé en DoT (`pain`) du même
  montant au lieu d'être porté (crochet `convertHit`).

### Everlasting Affliction : cas tranchés

- **Pas convertis** : démons (Imp, Infernal, Doomguard : coups `demon_attack`, sans fiche de carte), potions,
  dégâts du sort de classe Siphon Life et tout coup sans carte (`ctx.def` absent), dégâts des Statuses.
- **Soul Shard** : le +1 de « Apply DoT N » ne s'applique pas au DoT converti (posé par `Combat.applyStatus`
  directement), ni la Specialization Affliction ni les crochets qui modifient « Apply DoT ».
- **Absorb et Block** : le DoT ignore l'Absorb ; le coup converti n'est jamais encaissé par un bouclier.
- **Effets liés au coup** : « if it kills », `onHit`, `onAttackHit` (Fire and Brimstone, etc.) ne se
  déclenchent pas : aucun coup n'est porté. Les crochets qui lisent les DoT (Haunt, Malefic, etc.) marchent.
- **Fel Hide** (moitié des dégâts reçus d'un coup) : ne réduit pas le DoT.
- **Décroissance** : `pain` baisse de 1 par tic : un coup de N donne N + (N−1) + … dégâts au fil des tours
  (beaucoup plus que N sur un combat long, moins sur un combat court). Un ennemi qui meurt avant de subir tout le
  DoT perd le reste.
- **Plusieurs coups** (« deal 4 twice ») : chaque coup ajoute son montant au DoT.

## Simulation

`luajit Sim/sim.lua runner=expedition class=warlock bot=human … quest=on [questdone=N] [path=everlasting_affliction|none]`

- `quest=on|off` (défaut `off` : expéditions d'avant les quêtes, rapports inchangés) ; `questdone=N` : chaque
  histoire de la classe a déjà N chapitres acquis (chapitre N + 1 offert, cartes des chapitres 1..N proposables).
- `path=<légendaire>|none` : voie de départ (sinon `path=<voie>` garde son sens de voie de cartes).
- Rapport « Quêtes de classe » : par chapitre, expéditions où il est offert, case posée (zone atteinte), vue,
  prise, résolue, paliers du compteur, compteur moyen, victoires et Westfall battue avec / sans résolution ;
  « Épiques temporaires jouées » par expédition.
- Bot (`Sim/expedition.lua`) : va vers la case (`SE.QUEST_NODE`), prend l'objet (`SE.QUEST_TAKE`), joue sans
  Attack tant que le chapitre 1 est en cours et que ses PV restent au-dessus de `SE.QUEST_GIVE_UP` (combats
  ordinaires et élites, pas les boss : `Bots.avoid`), garde l'épique temporaire pour un élite ou un boss (sauf PV
  sous `SE.TEMP_PANIC`), trace le cercle si ses PV après le coût restent au-dessus de `SE.QUEST_CIRCLE_HP` des PV
  max. Avec la légendaire, il joue normalement (la conversion est dans le moteur).

## Mesures (15/12/2026, Warlock, bot `human`, 600 campagnes, clé 0, graine 1)

Compte neuf = `zones=0 level=1` ; « réaliste » = compte qui arrive au chapitre : chapitre 2 `zones=1 level=3
tree=20` (5 points), chapitre 3 `zones=4 level=5 tree=50` (12 points, Specialization Affliction). Prise et
résolution : sur les 600 expéditions (offerte = 100 %).

| Série | Prise | Résolue | Westfall battue | Stranglethorn battue | Victoires |
| --- | --- | --- | --- | --- | --- |
| Référence, compte neuf (`quest=off`) | – | – | 98,8 % | 79,2 % | 1,7 % |
| Chapitre 1, compte neuf | 83,7 % | 81,3 % | 97,5 % (résolu 99,2 / non 90,2) | 75,3 % | 1,3 % |
| Chapitre 2, compte neuf (`questdone=1`) | 77,8 % | 65,7 % (à moitié pleine 76,7 %) | 98,7 % | 78,5 % | 2,5 % |
| Chapitre 3, compte neuf (`questdone=2`) | 54,3 % | 13,0 % | 99,2 % | 81,0 % | 6,0 % |
| Référence chapitre 2 réaliste | – | – | 99,3 % | 94,3 % | 37,0 % |
| Chapitre 2 réaliste | 81,3 % | 77,8 % (81,3 %) | 99,3 % | 93,0 % | 42,7 % |
| Référence chapitre 3 réaliste | – | – | 100 % | 94,2 % (Swamp 66,8 %) | 36,7 % |
| Chapitre 3 réaliste | 79,5 % | 46,5 % | 100 % | 96,8 % (Swamp 76,8 %) | 53,5 % |
| Voie Everlasting Affliction, compte neuf | – | – | 100 % | 97,5 % | **23,0 %** |
| Voie Everlasting Affliction, réaliste ch. 3 | – | – | 100 % | 98,8 % | **72,5 %** |
| (essai non retenu : DoT converti = moitié, compte neuf / réaliste) | – | – | 99,3 / 100 % | 90,8 / 97,7 % | 7,3 / 47,8 % |

- Chapitre 1 : le grimoire se résout presque toujours (97 % des preneurs) : un Warlock Affliction gagne sans
  Attack sans effort. Coût visible : Westfall −1,3 point (combat joué sans Attack). Summon Doomguard : 0,8 jouée
  par expédition, effet sur les victoires dans le bruit.
- Chapitre 2 : 15 morts par tic de DoT dans la même expédition, atteint par 66 à 78 % des expéditions ; compteur
  moyen 11 à 12.
- Chapitre 3 : le combat contre le Doomguard est toujours gagné (279 sur 279, 4,8 tours, 69 PV encaissés,
  Siphon Life rend presque tout) ; la limite est le feu de camp après les bougies et les PV (`SE.QUEST_CIRCLE_HP`).
- **Everlasting Affliction est très forte** : un coup de N devient N + (N−1) + … dégâts (DoT décroissant), sans
  Fel Hide ni Absorb. Voie de départ : victoires ×13 sur un compte neuf, ×2 sur un compte réaliste. Même à moitié
  du montant, elle reste au-dessus (+11 points). Règle gardée telle que décidée ; leviers possibles : montant
  converti réduit, conversion limitée aux Attacks, ou DoT converti qui baisse de 2 par tic.
- Bot : Major Soulstone (Last Breath une fois par combat) était reprise jusqu'à 7 fois par expédition au compte
  neuf (Stranglethorn −22 points) ; `classDef.bot.unique` (une copie suffit, `Sim/expedition.lua`) et note 5.
  Soulstone (Demonology) a le même défaut chez le bot (6,4 copies choisies par expédition, référence réaliste),
  non corrigé ici.
