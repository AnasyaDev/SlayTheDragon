-- Histoires des quêtes de classe (docs/quetes.md ; moteur : Core/Quests.lua). Une histoire par voie de classe, trois
-- chapitres. Les sept autres histoires se trouvent dans Data/ClassStories.lua. Les cartes et bibelots des chapitres sont dans le fichier de la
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
    -- 1. Westfall : battre un élite ou un boss sans jouer d'Attack, le grimoire au deck ; il devient Summon Doomguard.
    { zone = "westfall", event = "quest_sealed_grimoire", item = { card = "sealed_grimoire" },
      goal = { "winWithout", "attack", kinds = { elite = true, boss = true } },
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
        text = "Lose 15 HP. Fight." },
      reward = { { "removeItem" }, { "legendary", "everlasting_affliction" } } },
  },
})

event("quest_sealed_grimoire", {
  name = "The Sealed Grimoire", tier = 0, rarity = "story", node = true,
  quest = { "warlock_affliction", 1 },
  speaker = "Gakin the Darkbinder", npc = "gakin", scene = "ruins",
  text = "\"The Defias hid this grimoire in a farmhouse cellar. I've tried every ritual I know, but the seal holds. "
    .. "Take it and see if you can open it, or sell it to another warlock.\"",
  choices = {
    { label = "Take the grimoire", outcome = "Quest card: Sealed Grimoire.",
      result = "Gakin hands over the grimoire. \"If it opens for you, the ritual inside is yours.\"",
      effects = { { "questTake" } } },
    { label = "Sell it to another warlock", outcome = "+40g. No class quest this expedition.",
      result = "A warlock at the inn counts out forty gold and slips the grimoire into his satchel.",
      effects = { { "gold", 40 }, { "questDecline" } } },
  },
})

event("quest_hollow_soulstone", {
  name = "The Hollow Soulstone", tier = 0, rarity = "story", node = true,
  quest = { "warlock_affliction", 2 },
  speaker = "Gakin the Darkbinder", npc = "gakin", scene = "camp",
  text = "\"I took this soulstone from a necromancer in the Raven Hill cemetery. It is empty, and nothing I put "
    .. "in it stays there. Take it if you want to try.\"",
  choices = {
    { label = "Take the soulstone",
      outcome = "Relic: Hollow Soulstone.",
      result = "Gakin gives you the stone. \"Tell me if it ever fills.\"",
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
  text = "\"These candles were left at a ritual site near the Temple of Atal'Hakkar. I do not know which ritual "
    .. "they were made for, and I will not light them myself. Take them, or leave them with me.\"",
  choices = {
    { label = "Take the candles",
      outcome = "Quest card: Ritual Candles.",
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
  name = "Doomguard", hp = 116, elite = true,
  moves = {
    cleave = { name = "Mortal Cleave", intent = "attack", actions = { { "attack", 14 }, { "debuff", "mortal_wound", 2 } } },
    cripple = { name = "Cripple", intent = "debuff", actions = { { "attack", 6 }, { "debuff", "demoralized", 1 } } },
    doom_bolt = { name = "Doom Bolt", intent = "cast", cast = true,
      actions = { { "attack", 24 }, { "debuff", "mortal_wound", 3 } } },
  },
  pattern = { "cleave", "cripple", "doom_bolt" },
  phases = {
    { at = 0.5, name = "Unbound", text = "Below 50% HP: gains Strength 3 and casts Doom Bolt.",
      open = "doom_bolt", enter = { { "buff", "force", 3 } } },
  },
}

-- Mortal Wound agit aussi sur la prévisualisation des soins. Dans les Wetlands la
-- règle locale l'applique déjà. Ne pas activer les autres pouvoirs des Dragonmaw.
ns.ZoneRule.define("ritual", {
  always = function(opts)
    return opts and opts.zone ~= "wetlands" and opts.encounter and opts.encounter[1]
      and ns.Combat.specId(opts.encounter[1]) == "doomguard"
  end,
  hooks = { heal = ns.ZoneRule.mortalWoundHeal },
})
