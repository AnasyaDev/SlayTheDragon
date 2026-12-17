# Slay the Dragon

`SlayTheDragon` is a roguelike deckbuilder for **World of Warcraft: Forever** (interface 16001), meant to be played during taxi flights.

You pick a class, build a deck of cards along a branching path, and fight your way through seven Eastern Kingdoms zones up to Blackrock Mountain. An expedition is saved as you play: land, log out, and pick it up again on your next flight.

## Status

In development. Everything described below is playable, but numbers, cards and screens still change between versions, and parts of the interface have not been tested on every client setup. A save from a newer version of the addon is left untouched by an older one.

## Opening the game

- The window opens on its own when a flight starts and closes when you land (both can be turned off in the options).
- `/slay` (or `/slaythedragon`) opens or closes the window at any time.
- The minimap button: left-click opens or closes the window, right-click opens the options, drag to move it.
- The window closes when you enter combat in the world and comes back afterwards if you are still flying.

### First expedition

Anazdormi, a bronze whelp, guides you through class selection, Westfall, a first turn and the choice to take or skip a card. You can play the highlighted cards directly. Landing saves your place. Each class has its own short lesson, and new systems are introduced as you encounter them.

Returning players also meet Anazdormi at their next class selection. An active expedition continues uninterrupted. Version 0.5.0 stored automatic and manual skips the same way, so you may see the welcome once more after updating. **Skip tutorial** now remembers your choice across sessions.

Use **?** for help on the current screen, even after **Skip tutorial**. Returning players can start the guide from **Menu → Replay tutorial**. During a run, **Guide next expedition** schedules it without ending your current game. **Reduce tutorial motion** and **Fast mode** both turn off the moving highlights.

### Slash commands

- `/slay` : open or close the window
- `/slay options` : options (open on takeoff, close on landing, fast mode, minimap button, illustrated or painted scenery, window scale, animation speed, abandon the current expedition)
- `/slay center` : put the window back in the middle of the screen
- `/slay scenery` : switch between illustrated and painted scenery
- `/slay art`, `/slay text` : list missing art and truncated card texts, for bug reports

## How a run plays

- Each zone is a branching map of eight steps: fights, elites, encounters, a merchant, campfires and chests, then the zone boss.
- Fights are turn-based: you draw five cards, spend 3 mana a turn on attacks, skills and powers, and see what each enemy intends to do next. Enemies cast spells that some of your cards can interrupt.
- After a fight you choose a card to add to your deck. Gold buys cards, relics and potions at the merchant; campfires let you rest or upgrade a card.
- Beating a zone boss takes you to the next zone with your deck, relics, gold and potions, and heals half of your maximum health. Every zone after Westfall adds its own rule to the expedition.
- Defeating Nefarian or Ashenwing at the end of Blackrock Mountain wins the expedition.
- Some encounters change what happens in a later zone. Rescue the trader in Westfall and he will offer a 25% discount in Duskwood. These encounters have a green title. A follow-up takes place before the first stage of its destination.
- One zone per expedition has a special rule. After your second stop there, choose one of two new rules or keep the original through the boss fight. Hover over the lightning bolt to check the active rule.
- Watch for a crown on the map in Duskwood, Stranglethorn Vale or Blackrock Mountain. Challenge a secret guardian for a legendary relic or keep the original fight.
- After a loss, choose **Review defeat** to inspect the last hits, your actions, your most played cards and your legendary. You can return to the results before starting again.

## Classes

All seven classes are available from the start. Each has its own class resource, three paths (talent trees) of cards, a starting deck and a starting relic.

| Class | Resource | Paths |
|---|---|---|
| Priest | Insanity | Discipline, Shadow, Holy |
| Warrior | Rage (up to 5) | Arms, Fury, Protection |
| Rogue | Combo (up to 5) | Assassination, Combat, Subtlety |
| Mage | Arcane Charges (up to 4) | Fire, Frost, Arcane |
| Hunter | Frenzy (up to 5), with a pet that attacks on its own | Beast Mastery, Marksmanship, Survival |
| Druid | Shared reserve across forms | Feral, Balance, Restoration |
| Warlock | Soul Shards | Affliction, Demonology, Destruction |

## The campaign

An expedition starts in Westfall and crosses seven zones in order. Each zone has two possible bosses. Check the map when you arrive and hover over the boss portrait for a tactical hint.

1. Westfall (Edwin VanCleef or Iron Reaper)
2. Duskwood (Morbent Fel or Gravehowl)
3. Wetlands (Chieftain Nek'rosh or Mirejaw)
4. Stranglethorn Vale (Jin'do the Hexxer or Gloomfang)
5. Swamp of Sorrows (Somnus or Hollowroot)
6. Burning Steppes (Grark Lorkrub or Kilnheart)
7. Blackrock Mountain (Nefarian or Ashenwing)

Every boss you beat counts right away, even if the expedition ends later.

## Progression

- **Class levels** run from 1 to 25. Each level after the first grants a talent point. Seven content tiers unlock cards and relics.
- **Epic cards** can be collected from elites and merchants. Several can coexist in one deck.
- **Class stories** span expeditions. There are 20 stories with three chapters each and 23 legendary cards. Druids have Feral and Restoration stories. Each of the other six classes has a story for each of its three specializations. The selected talent specialization takes priority over other unfinished stories. Read the clues on the items you receive. Complete the story to earn a legendary card, then choose it at the start of future expeditions.
- **Progress** includes two tabs for each class. Open **Stories** to check chapter rewards and **Collection** to browse discovered cards, legendaries and variants. Cards stay discovered after removal from your deck. Older saves can recover cards from the current deck and past decks still in the journal.
- **Four Druid paths** unlock together after The Borrowed Skin. Keep shapeshifting with The Wild Within, or choose Claw, Fang or Moon for a permanent form, a transformed deck and a new class spell. Healing cards work in all three forms.
- **Druid of the Grove** unlocks through The Ones We Carry. Pick the Restoration talent specialization to prioritize it, or complete The Borrowed Skin first. Click a portrait to heal or buff an ally. Wild Bond boosts the Bear’s protection, the Cat’s strike or the Moonkin’s area damage on their next action. Oak Ward protects now and again next turn. Pack Roar boosts the whole group and draws a card. Hover before committing to preview the outcome. From Stranglethorn onward, companions gain maximum health each zone. Hover over their portraits to see the next increase. Survivors recover between fights. Fallen allies return in the next zone.
- **Heroic difficulty** opens for every class once the account has earned its first legendary. Equipping one is optional. Heroic is balanced with a legendary in mind. From Stranglethorn onward, enemies hit harder and have more health than in Normal. Hover over the boss on the map to see its special rule. Check the warning above the battlefield before playing another card. Kill VanCleef’s sapper to stop Ambush. Watch for a response to your legendary when Nefarian takes dragon form.
- **Mythic difficulty** opens for the whole account after winning a Heroic expedition. Keep all your talents. Bosses retain their Heroic abilities. Elites and bosses have extra health and use Dread Ward every other turn. Remove the marked enemy’s Absorb or reach its HP before the end of that turn to avoid losing 13 HP.
- **Heroic rewards** are earned separately by each class. Each zone has three relics to unlock with successive Heroic or Mythic wins against either boss. Previous Keystone rewards count toward these ranks. Existing Keystone expeditions can be finished.
- **Account unlocks** add neutral cards, relics, potions and encounters to every class's pool on the first defeat of each zone boss.

Progress is stored in the `SlayTheDragonDB` saved variable and shared by every character of the account.

## Installation

1. Download the latest release from CurseForge or from the GitHub releases page.
2. Extract the `SlayTheDragon` folder into `World of Warcraft/_forever_/Interface/AddOns/`.
3. Restart the game client (a new addon is not picked up by `/reload`).

## Development

The [development roadmap](docs/feuille-de-route.md) tracks class stories, tuning results and future work. Run `lua5.1 Sim/tests_paths.lua`, `lua5.1 Sim/tests_stories.lua`, `lua5.1 Sim/tests_druid_forms.lua` and `lua5.1 Sim/tests_quests.lua` to check the stories and legendary effects.

The game rules (`Core/`, `Data/`) are plain Lua 5.1 with no WoW API, so they run outside the game.

- Rule tests: `lua5.1 Sim/tests.lua` (also `Sim/tests_expedition.lua`, `Sim/tests_zones.lua`, `Sim/tests_epic*.lua`), each ending with `ALL PASS`.
- Screen previews without the game: `lua5.1 Sim/ui_harness.lua 1 build/snap` (SVG files).
- Balance simulation with bots: `luajit Sim/sim.lua runs=2000 bot=heuristic runner=expedition class=priest`.

Design notes, balance measurements and the interface reference are in `docs/` (in French).

## Credits

- Card frames: "Mechanized Magic" card pack by Dumivid (CC0).
- Font: Baloo Chettan 2 by Ek Type, licensed under the SIL Open Font License 1.1 (`Media/Fonts/OFL.txt`).
- World of Warcraft artwork, icons and interface elements used by the addon belong to Blizzard Entertainment.
