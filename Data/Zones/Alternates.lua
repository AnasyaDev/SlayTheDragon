-- Deuxième groupe de boss de chaque zone. Les portraits et la règle héroïque
-- dépendent du chef réellement tiré, jamais de la zone seule.
local _, ns = ...
local C, Rng, H = ns.Combat, ns.Rng, ns.Heroic
local B = { tips = {} }
ns.Bosses = B
H.alternate = {}

local function add(zone, id, def, targets, tip, heroic, companion)
  assert(not ns.Enemies[id] and #ns.Encounters[zone].boss == 1, id)
  ns.Encounters[zone].boss[2] = { id, companion }
  def.boss, heroic.boss, heroic.zone = true, id, zone
  ns.Enemies[id], H.alternate[id], ns.Party.moves[id] = def, heroic, targets
  B.tips[id] = tip
end

-- Le N-ième tirage appartient à la zone N, même lors d'un départ en zone
-- isolée. Aucun autre choix ne décale ce flux. Les anciennes parties n'ont
-- pas de champ bosses et gardent les sept groupes d'origine.
function B.pick(exp)
  local rank = ns.Zone.order(exp.zone)
  if not rank or not H.rules[exp.zone] then return end
  local index = 1
  if exp.bosses == "alternate" then index = 2
  elseif exp.bosses == "mixed" then
    local rng = Rng.stream(exp.seed, "boss")
    for _ = 1, rank do index = Rng.int(rng, 1, 2) end
  end
  return ns.Encounters[exp.zone].boss[index][1]
end

function B.id(exp)
  local rule = H.rules[exp.zone]
  if exp.bossId and H.rule(exp.zone, exp.bossId) then return exp.bossId end
  return rule and rule.boss
end

function B.victory(entry)
  local id = B.id(entry)
  if id == "nefarian" then return "Nefarian", "nefarian_dragon" end
  return ns.Enemies[id] and ns.Enemies[id].name or "The last boss", id
end

B.tips.vancleef = "Bring area damage for two Henchmen at half health."
B.tips.morbent_fel = "Break Unholy Shield with Morbent's Bane and interrupt the recast."
B.tips.nekrosh = "Two Bonewarders protect the chief. Save area damage for his Whelps."
B.tips.jindo = "Interrupt Hex and destroy the Healing Ward and Brain Wash Totem."
B.tips.somnus = "Single-target hits wake the dragon. Prepare for a second sleep and two Whelps."
B.tips.grark_lorkrub = "Kill the Worgs to delay Wildfire. The pack returns at low health."
B.tips.nefarian = "Kill the Drakonids to expose the throne. Prepare for Class Call and rising bones."

add("westfall", "iron_reaper", {
  name = "Iron Reaper", hp = 102,
  moves = {
    grind = { name = "Grinding Teeth", intent = "attack", actions = { { "attack", 6, times = 2 }, { "block", 6 } } },
    crush = { name = "Piston Crush", intent = "attack", actions = { { "attack", 20 } } },
    vent = { name = "Vent Steam", intent = "cast", cast = true,
      actions = { { "attack", 8 }, { "buff", "force", 2 } } },
    spin = { name = "Runaway Blades", intent = "attack", actions = { { "attack", 5, times = 3 } } },
  },
  pattern = { "grind", "crush", "vent" },
  phases = { { at = 0.5, name = "Overdrive", text = "Vents steam, then switches to three-hit sweeps.",
    open = "vent", pattern = { "spin", "crush", "vent" } } },
}, { spin = "sweep", vent = "shooter" },
  "Keep Absorb for heavy blows. Interrupt Vent Steam to stop the blades gaining Strength.", {
  name = "Loose Rivet", every = 3,
  text = "Before your third card each turn, the Reaper strikes for 6 base damage unless you have Absorb.",
  safe = function(c) return c.player.block > 0 end,
  react = function(c, e) C.enemyAction(c, e, { "attack", 6 }) end,
})

add("duskwood", "gravehowl", {
  name = "Gravehowl", hp = 116,
  moves = {
    bite = { name = "Rabid Bite", intent = "attack", actions = { { "attack", 13, curse = "rabies", to = "draw" } } },
    howl = { name = "Moonlit Howl", intent = "curse", cast = true,
      actions = { { "curse", "rabies", to = "draw" }, { "buff", "force", 3 } } },
    rake = { name = "Rake", intent = "attack", actions = { { "attack", 8, times = 2 } } },
    pounce = { name = "Pounce", intent = "attack", actions = { { "attack", 18, interrupts = true } } },
  },
  pattern = { "bite", "howl", "rake" },
  phases = { { at = 0.5, name = "Blood Scent", text = "Adds Rabies to your hand and prepares Pounce.",
    enter = { { "curse", "rabies", to = "hand" } }, open = "pounce", pattern = { "bite", "rake", "howl" } } },
}, { pounce = "predator", rake = "sweep" },
  "Block Rabid Bite to keep Rabies out of your deck. Pounce can interrupt your cast at half health.", {
  name = "Blood Feast", every = 2,
  text = "Before your second card each turn, Gravehowl gains 10 Absorb if Rabies is still in your hand. Play Rabies first or second to avoid it.",
  safe = function(c) return ns.Duskwood.inHand(c, "rabies") == 0 end,
  react = function(c, e) C.gainBlock(c, e, 10) end,
})

add("wetlands", "mirejaw", {
  name = "Mirejaw", hp = 102, wyrmscale = 10,
  moves = {
    snap = { name = "Barbed Jaws", intent = "attack", actions = { { "attack", 13 }, { "debuff", "mortal_wound", 2 } } },
    roll = { name = "Death Roll", intent = "attack", actions = { { "attack", 9, times = 2 } } },
    dive = { name = "Submerge", intent = "defend", actions = { { "block", 9 }, { "buff", "force", 2 } } },
  },
  pattern = { "snap", "roll", "dive" },
  phases = { { at = 0.45, name = "Deep Water", text = "Submerges, then alternates Death Roll and Barbed Jaws.",
    open = "dive", pattern = { "roll", "snap" } } },
}, { roll = "sweep", snap = "predator" },
  "Wyrmscale Armor reduces the first hit each turn by 10. Lead with a small hit or use damage over time.", {
  name = "Sealed Scales", every = 3,
  text = "Before your third card each turn, Mirejaw heals 10 HP if Wyrmscale Armor is intact. Break it with a direct hit.",
  safe = function(c, e) return not e.st.wyrmscale end,
  react = function(c, e) C.heal(c, e, 10) end,
})

add("stranglethorn", "gloomfang", {
  name = "Gloomfang", hp = 148,
  moves = {
    prey = { name = "Mark Prey", intent = "hex", cast = true, actions = { { "hex" } } },
    rend = { name = "Tear Flesh", intent = "attack", actions = { { "attack", 15, per = { 4, "hexed" }, cap = 12 } } },
    rake = { name = "Raking Claws", intent = "attack", actions = { { "attack", 8, times = 2 } } },
  },
  pattern = { "prey", "rend", "rake" },
  phases = { { at = 0.6, name = "The Hunt", text = "Summons a Brain Wash Totem and prepares Tear Flesh.",
    enter = { { "summon", "brain_wash_totem" } }, open = "rend", pattern = { "rake", "prey", "rend" } } },
}, { rend = "predator", rake = "sweep" },
  "Tear Flesh gains 4 base damage per Hexed card, up to 12. Interrupt Mark Prey and destroy the totem.", {
  name = "Jungle Stalker", every = 2, cardType = "attack",
  text = "While the totem lives, your second Attack each turn triggers a strike for 5 base damage before it resolves.",
  safe = function(c)
    for _, e in ipairs(c.enemies) do
      if not e.dead and e.id == "brain_wash_totem" then return false end
    end
    return true
  end,
  react = function(c, e) C.enemyAction(c, e, { "attack", 5 }) end,
})

-- Un dormeur spécifique au boss. Minion lui permet de fuir à la mort de la souche.
ns.Enemies.bog_bud = {
  name = "Bog Bud", hp = 13, asleep = 2, opener = "bloom", minion = true,
  moves = {
    bloom = { name = "Bloom", intent = "attack", actions = { { "attack", 6 } } },
    sap = { name = "Sap", intent = "heal", actions = { { "heal_ally", 6 } } },
  },
  pattern = { "sap", "bloom" },
}
add("swamp", "hollowroot", {
  name = "Hollowroot", hp = 123,
  moves = {
    drain = { name = "Dream Drain", intent = "attack", actions = { { "attack", 10, per = { 5, "asleepAllies" } } } },
    scatter = { name = "Scatter Seeds", intent = "summon", cast = true, actions = { { "summon", "bog_bud", max = 2, st = { asleep = 2 } } } },
    lash = { name = "Vine Lash", intent = "attack", actions = { { "attack", 7, times = 2 } } },
  },
  pattern = { "drain", "scatter", "lash" },
  phases = { { at = 0.5, name = "Regrowth", text = "Gains 10 Absorb and begins casting Scatter Seeds.",
    enter = { { "block", 10 } }, open = "scatter", pattern = { "drain", "lash", "scatter" } } },
}, { drain = "shooter", lash = "sweep" },
  "Dream Drain gains 5 base damage per sleeping Bud. Wake one with a direct hit or interrupt Scatter Seeds.", {
  name = "Deep Roots",
  text = "At the start of your turn, each sleeping Bog Bud grants Hollowroot 8 Absorb. Wake the Buds to stop it.",
  start = function(c, e)
    local n = ns.Swamp.asleepAllies(c, e)
    if n == 0 then return false end
    C.gainBlock(c, e, 8 * n)
  end,
}, "bog_bud")

add("steppes", "kilnheart", {
  name = "Kilnheart", hp = 131, wildfire = 5,
  moves = {
    forge = { name = "Stoke the Kiln", intent = "cast", cast = true, actions = { { "block", 12 }, { "stoke", 2 } } },
    slam = { name = "Slag Hammer", intent = "attack", actions = { { "attack", 16 } } },
    sparks = { name = "Scatter Sparks", intent = "attack", actions = { { "attack", 7, times = 2 }, { "stoke", 1 } } },
  },
  pattern = { "slam", "forge", "sparks" },
  phases = { { at = 0.4, name = "Split Shell", text = "Loses armor for 2 turns but ignites Wildfire and readies Scatter Sparks.",
    enter = { { "buff", "armor_broken", 2 }, { "ignite", 3 } }, open = "sparks", pattern = { "slam", "sparks" } } },
}, { sparks = "sweep" },
  "Interrupt Stoke the Kiln. At 40% HP its shell cracks and Wildfire ignites. Save your strongest hits.", {
  name = "Molten Core", every = 3,
  text = "While Wildfire burns, Kilnheart gains 2 Strength before your third card each turn. Douse the flames or finish it quickly.",
  safe = function(c) return ns.Wildfire.state(c).left > 0 end,
  react = function(c, e) C.applyStatus(c, e, "force", 2) end,
})

add("blackrock", "ashenwing", {
  name = "Ashenwing", hp = 166,
  moves = {
    fan = { name = "Cinder Fan", intent = "attack", actions = { { "attack", 8, times = 2 } } },
    breath = { name = "Searing Breath", intent = "cast", cast = true, actions = { { "attack", 21 }, { "debuff", "pain", 3 } } },
    guard = { name = "Sheltering Wings", intent = "defend", actions = { { "block_allies", 9 } } },
    dive = { name = "Skyfall", intent = "attack", actions = { { "attack", 17, interrupts = true } } },
  },
  pattern = { "fan", "breath", "dive" },
  phases = {
    { at = 0.65, cap = true, name = "Guard the Nest", label = "Next",
      text = "Hatches 2 Rookery Whelps. Opens with Sheltering Wings.",
      enter = { { "summon", "rookery_whelpling", count = 2 } }, open = "guard", pattern = { "fan", "breath", "guard" } },
    { at = 0.3, cap = true, name = "Last Flight", label = "Next",
      text = "Gains Strength 2 and Fire Shield 1. Opens with Skyfall.",
      enter = { { "buff", "force", 2 }, { "buff", "fire_shield", 1 } }, open = "dive", pattern = { "breath", "fan", "dive" } },
  },
}, { fan = "sweep", dive = "predator", breath = "shooter" },
  "Clear the nest at 65% HP before the Whelps gain Absorb. At 30%, Fire Shield punishes repeated hits.", {
  name = "Ash Tide", every = 4,
  text = "Before your fourth card each turn, Ashenwing gains 12 Absorb. Below 65% all enemies gain 8 Absorb instead. Below 30% it strikes for 6 base damage instead.",
  react = function(c, e)
    if e.mem.phase == 2 then C.enemyAction(c, e, { "attack", 6 })
    elseif e.mem.phase == 1 then C.enemyAction(c, e, { "block_allies", 8 })
    else C.gainBlock(c, e, 12) end
  end,
})
