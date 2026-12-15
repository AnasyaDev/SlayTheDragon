-- Histoires des quêtes de classe (docs/quetes.md ; moteur : Core/Quests.lua). Une histoire par voie de classe, trois
-- chapitres ; aujourd'hui : Warlock Affliction. Les cartes et bibelots des chapitres sont dans le fichier de la
-- classe (Data/Warlock.lua : Sealed Grimoire, Summon Doomguard, Hollow Soulstone, Major Soulstone, Ritual Candles,
-- Everlasting Affliction) ; ici : l'histoire, ses rencontres (node = true : ouvertes seulement par la case de
-- quête, jamais tirées ; quest = { histoire, chapitre } : habillage ; sans champ zone : la zone est celle du
-- chapitre, décors communs) et l'ennemi du chapitre 3.
local _, ns = ...

local Quest = ns.Quest
local event = ns.Declare.event
local E = ns.Enemies

---------------------------------------------------------------------------
-- Warlock Affliction : Gakin the Darkbinder
---------------------------------------------------------------------------

Quest.define("warlock_affliction", {
  class = "warlock", spec = "affliction", order = 1,
  name = "The Darkbinder's Pact", npc = "Gakin the Darkbinder",
  legendary = "everlasting_affliction",
  chapters = {
    -- 1. Westfall : gagner un combat sans jouer d'Attack, le grimoire au deck ; il devient Summon Doomguard.
    { zone = "westfall", event = "quest_sealed_grimoire", item = { card = "sealed_grimoire" },
      goal = { "winWithout", "attack" },
      reward = { { "transform", "summon_doomguard" } } },
    -- 2. Duskwood : 5 puis 15 ennemis tués par un tic de DoT dans la même expédition, la pierre portée ; Major
    --    Soulstone entre au deck.
    { zone = "duskwood", event = "quest_hollow_soulstone", item = { relic = "hollow_soulstone" },
      goal = { "count", "dotKills", steps = { 5, 15 } },
      reward = { { "card", "major_soulstone" } } },
    -- 3. Swamp of Sorrows : au feu de camp, 15 PV pour combattre un Doomguard ; victoire : la légendaire entre au
    --    deck, les bougies le quittent.
    { zone = "swamp", event = "quest_ritual_candles", item = { card = "ritual_candles" },
      goal = { "campfire", fight = { "doomguard" }, kind = "elite", cost = 15, label = "Draw the circle",
        text = "Pay 15 HP: fight a Doomguard. Replaces rest and upgrade." },
      reward = { { "removeItem" }, { "legendary", "everlasting_affliction" } } },
  },
})

event("quest_sealed_grimoire", {
  name = "The Sealed Grimoire", tier = 0, rarity = "story", node = true,
  quest = { "warlock_affliction", 1 },
  speaker = "Gakin the Darkbinder", npc = "gakin", scene = "ruins",
  text = "\"The Defias were hiding this grimoire. It holds the ritual to summon a Doomguard, but the seal "
    .. "only breaks for a warlock who wins a fight without striking a single blow. Take it, or sell it back to me.\"",
  choices = {
    { label = "Take the grimoire", outcome = "Quest card: Sealed Grimoire. Win a combat without playing an Attack.",
      result = "Gakin hands over the grimoire. \"When the seal breaks, the Doomguard will answer you once.\"",
      effects = { { "questTake" } } },
    { label = "Sell it to Gakin", outcome = "+40g. No class quest this expedition.",
      result = "Gakin counts out the coins and puts the grimoire away.",
      effects = { { "gold", 40 }, { "questDecline" } } },
  },
})

event("quest_hollow_soulstone", {
  name = "The Hollow Soulstone", tier = 0, rarity = "story", node = true,
  quest = { "warlock_affliction", 2 },
  speaker = "Gakin the Darkbinder", npc = "gakin", scene = "camp",
  text = "\"This soulstone is empty. It fills with the souls of enemies killed by your afflictions. Fill it "
    .. "before this expedition ends and I will teach you to make your own.\"",
  choices = {
    { label = "Take the soulstone",
      outcome = "Relic: Hollow Soulstone. Kill 15 enemies with DoT ticks this expedition.",
      result = "Gakin gives you the stone. \"Five souls and it will glow. Fifteen and it is full.\"",
      effects = { { "questTake" } } },
    { label = "Refuse", outcome = "No class quest this expedition.",
      result = "Gakin shrugs and puts the stone back in his robe.",
      effects = { { "questDecline" } } },
  },
})

event("quest_ritual_candles", {
  name = "The Binding Circle", tier = 0, rarity = "story", node = true,
  quest = { "warlock_affliction", 3 },
  speaker = "Gakin the Darkbinder", npc = "gakin", scene = "camp",
  text = "\"To bind a Doomguard for good, set these candles around a campfire and pay the price in blood. "
    .. "Then defeat what answers the call.\"",
  choices = {
    { label = "Take the candles",
      outcome = "Quest card: Ritual Candles. At a campfire: pay 15 HP, fight a Doomguard.",
      result = "Gakin hands you a bundle of black candles. \"Do not light them until you are ready.\"",
      effects = { { "questTake" } } },
    { label = "Refuse", outcome = "No class quest this expedition.",
      result = "Gakin keeps the candles. \"Another time, then.\"",
      effects = { { "questDecline" } } },
  },
})

-- Doomguard (chapitre 3) : élite du rang de la Swamp of Sorrows (108 à 116 PV). Doom Bolt est une incantation
-- (interruptible) ; sous la moitié de ses PV, il gagne Strength 3.
E.doomguard = {
  name = "Doomguard", hp = 110, elite = true,
  moves = {
    cleave = { name = "Cleave", intent = "attack", actions = { { "attack", 13 } } },
    cripple = { name = "Cripple", intent = "debuff", actions = { { "attack", 6 }, { "debuff", "demoralized", 1 } } },
    doom_bolt = { name = "Doom Bolt", intent = "cast", cast = true, actions = { { "attack", 18 } } },
  },
  pattern = { "cleave", "cripple", "doom_bolt" },
  phases = {
    { at = 0.5, name = "Unbound", text = "Below 50% HP: gains Strength 3.", enter = { { "buff", "force", 3 } } },
  },
}
