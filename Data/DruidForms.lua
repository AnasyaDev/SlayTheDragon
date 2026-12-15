-- Voies permanentes du Druide. Elles utilisent uniquement des données du combat
-- (sauvegarde, copie et rejeu) et les identifiants d'origine du deck en ville.
local _, ns = ...
local C, D, Cards, Card = ns.Combat, ns.Druid, ns.Cards, ns.Card
local max, min, floor = math.max, math.min, math.floor
ns.Language.resource("astral", { name = "Astral Power", text = "+1 to Attack hits per point in Moonkin." })

local function form(id, name, key, text, hooks, spell)
  if key == "bear" or key == "moonkin" then
    -- Après la frappe automatique de classe, avant la riposte et ses gains.
    hooks.onTurnEnd = function(c)
      if c.player.res > 0 then C.gainRes(c, -c.player.res, "decay") end
    end
  end
  local leg = { id = "druid_of_the_" .. id, name = "Druid of the " .. name, permanentForm = key,
    resourceKey = key == "moonkin" and "astral" or ("wild:" .. key),
    class = "druid", path = key == "moonkin" and "balance" or "feral",
    rarity = "legendary", noUpgrade = true, noReward = true, type = "power", effects = {}, cost = 0,
    deckHooks = hooks, text = "Legendary.\n" .. text, spellOverride = spell.id, transforms = {} }
  Cards[leg.id] = leg
  spell.class, spell.path, spell.classSpell, spell.noReward = leg.class, leg.path, true, true
  spell.form, spell.type, spell.level, spell.rarity = key, "skill", 1, "basic"
  if key == "moonkin" then spell.resourceKey = "astral" end
  spell.canPlay = function(c) return c.cls.legendRound ~= c.round end
  spell.effects = { { "surge" }, { "formSpell" } }
  spell.spellRule = spell.spellRule .. "\nOnce per turn."
  Cards[spell.id] = spell
  return leg
end

-- Le Surge de la forme peut déclencher les mêmes bonus qu'une carte.
ns.Effects.formSpell = function(c, ctx)
  c.cls.legendRound = c.round
  ctx.def.resolveSpell(c, ctx.surge)
end

local function pulverize(n) return n * (n + 1) / 2 end
local claw = form("claw", "Claw", "bear",
  "Stay in Bear. Keep 1 Absorb.\n+1 Frenzy on first HP hit each turn.",
  {
    blockKeep = function(c, src, v) return max(v, 1) end,
    -- Pulverize privilégie la protection immédiate au soin du prochain tour.
    regenHeal = function(c, src, v)
      return c.cls.legendRound == c.round - 1 and 0 or v
    end,
    afterHit = function(c, src, enemy, loss)
      if loss > 0 and c.cls.bearRound ~= c.round then
        c.cls.bearRound = c.round
        C.gainRes(c, 1, "guard")
      end
    end,
    onHeal = function(c, src, got, over)
      if over > 0 then C.gainBlock(c, c.player, min(3, over)) end
    end,
  },
  {
    id = "pulverize", name = "Pulverize", cost = 1, minRes = 1,
    text = "Surge: hit all foes and gain 1 Absorb per Frenzy.",
    spellRule = "Surge: deal 1/3/6/10/15/21 to all enemies.\nGain 1 Absorb per Frenzy. Regen skips healing next turn.",
    resolveSpell = function(c, n)
      C.gainBlock(c, c.player, n)
      C.strike(c, "pulverize", pulverize(n), "all", "bear_strike", nil, { kind = "other" })
    end,
    preview = function(c)
      local n = c.player.res
      return { value = tostring(pulverize(n)), good = n > 0, lines = {
        ("%d base damage to each enemy and %d Absorb."):format(pulverize(n), n),
        "Casting skips the next Regen heal. Direct heals still work.",
      } }
    end,
  })

claw.deckRule = "Healing cards keep Bear Form. Up to 3 excess healing per heal becomes Absorb.\nPulverize skips the next turn's Regen heal. Frenzy resets after the end-of-turn strike."

local function roar(c, n)
  if c.cls.legendRound ~= c.round then return n end
  return floor(n * (100 + c.cls.roar) / 100 + 0.5)
end
local function healResource(c) C.gainRes(c, 1, "heal") end

local fang = form("fang", "Fang", "cat",
  "Stay in Cat. DoT deals 50% more below half HP.\n+1 mana if a foe dies with DoT.",
  {
    onHeal = healResource,
    damage = function(c, src, n, dst, d)
      if d and d.type == "attack" then return roar(c, n) end
      return n
    end,
    dotTick = function(c, src, n, unit)
      if unit.side ~= "enemy" then return n end
      if unit.hp * 2 < unit.maxHp then n = floor(n * 1.5 + 0.5) end
      return roar(c, n)
    end,
    onEnemyDeath = function(c, src, unit)
      if (unit.st.pain or 0) <= 0 then return end
      if c.step == "play" or c.step == "turnStart" then c.player.mana = c.player.mana + 1
      else c.cls.fangMana = (c.cls.fangMana or 0) + 1 end
    end,
    onTurnStart = function(c)
      c.player.mana = c.player.mana + (c.cls.fangMana or 0)
      c.cls.fangMana = nil
    end,
  },
  {
    id = "savage_roar", name = "Savage Roar", cost = 0, minRes = 1,
    text = "Surge: +15% Attack and DoT damage per Combo this round.",
    spellRule = "Surge: each Combo adds 15% to Attack hits and DoT ticks through the enemy turn.",
    resolveSpell = function(c, n) c.cls.roar = 15 * n end,
    preview = function(c)
      local used = c.cls.legendRound == c.round
      local bonus = used and c.cls.roar or c.player.res * 15
      return { value = "+" .. bonus .. "%", good = not used and bonus > 0, lines = {
        (used and "Active: " or "Next Roar: ") .. "+" .. bonus .. "% damage.",
        "Healing grants 1 Combo. Each enemy dying with DoT gives 1 mana.",
        "Mana earned during the enemy turn arrives next turn.",
      } }
    end,
  })

fang.deckRule = "Healing cards keep Cat Form. Each heal grants 1 Combo."

local function bonus(c, d)
  if not d or not d.astral then return 0 end
  if c.cls.alignmentRound == c.round then return 4 end
  if c.cls.eclipseSchool == d.astral then return 2 end
  return 0
end
D.eclipseBonus = bonus
local moon = form("moon", "Moon", "moonkin",
  "Stay in Moonkin. Every 3 Solar or Lunar cards empower the other school.",
  {
    onHeal = function(c) if c.cardCtx then healResource(c) end end,
    damage = function(c, src, n, dst, d) return n + bonus(c, d) end,
    instantCast = function(c, src, v, d)
      return v or (d.astral ~= nil and c.cls.alignmentRound == c.round)
    end,
    onCardPlayed = function(c, src, inst, ctx)
      local cls, d = c.cls, ctx.def
      local s = d.astral
      if not s then return end
      local extra = bonus(c, d)
      if extra > 0 and d.type ~= "attack" then C.gainBlock(c, c.player, extra) end
      if ctx.copy then return end
      cls[s] = cls[s] + 1
      if cls[s] == 3 then
        cls[s] = 0
        cls.eclipseSchool = s == "solar" and "lunar" or "solar"
      end
    end,
  },
  {
    id = "celestial_alignment", name = "Celestial Alignment", cost = 1, minRes = 3,
    text = "Surge: both eclipses at double strength this turn.",
    spellRule = "Surge: spend at least 3 Astral Power.\nBoth eclipses at double strength this turn.\nSolar and Lunar casts resolve instantly.",
    resolveSpell = function(c) c.cls.alignmentRound = c.round end,
    preview = function(c)
      local cls = c.cls
      local active = cls.alignmentRound == c.round and "Both" or cls.eclipseSchool
      return { value = active or "-", good = c.player.res >= 3, lines = {
        ("Solar %d/3    Lunar %d/3"):format(cls.solar, cls.lunar),
        "Three cards of one school trigger the opposite eclipse until replaced.",
        "Empowered attacks deal 2 more per hit. Other empowered cards give 2 Absorb.",
        "Direct heals grant 1 Astral Power. Your pulse resets it.",
      } }
    end,
  })

moon.deckRule = "Healing cards keep Moonkin Form. Direct heals grant 1 Astral Power. It resets after the end-of-turn pulse.\nAn eclipse adds 2 per hit. Other empowered cards give 2 Absorb."

-- Un modèle fournit tous les paliers, le coût et les cibles de la variante.
-- L'origine conserve sa rareté (et son usage unique éventuel). Cette table couvre
-- le départ, les récompenses, les pouvoirs et les deux gains de l'histoire.
-- Les six soins Tree ne changent ni de texte ni de comportement.
local families = {
  --                           Claw                   Fang                Moon                  École lunaire
  wrath                 = { "Thrash",               "Shred",            "Wrath",               "solar" },
  thick_hide            = { "Thick Hide",           "Evasion",          "Sun Ward",            "solar" },
  maul                  = { "Maul",                 "Rake",             "Moonfire",            "lunar" },
  ferocious_bite        = { "Crushing Bite",        "Ferocious Bite",   "Astral Flare",        "lunar" },
  shred                 = { "Gore",                 "Shred",            "Sunstrike",           "solar" },
  rake                  = { "Rend",                 "Rake",             "Moonburn",            "lunar" },
  swipe                 = { "Swipe",                "Brutal Slash",     "Hurricane",           "lunar" },
  skull_bash            = { "Skull Bash",           "Pounce",           "Solar Beam",          "solar" },
  rip                   = { "Lacerate",             "Rip",              "Sunfire",             "solar" },
  frenzied_regeneration = { "Frenzied Regeneration","Feline Agility",   "Starlit Ward",        "lunar" },
  tigers_fury           = { "Enrage",               "Tiger's Fury",     "Astral Communion",    "lunar" },
  mangle                = { "Mangle",               "Primal Bite",      "Full Moon",           "lunar" },
  demoralizing_roar     = { "Demoralizing Roar",    "Predator's Gaze",  "Solar Flare",         "solar" },
  leader_of_the_pack    = { "Pack Guardian",        "Leader of the Pack","Stellar Focus",      "lunar" },
  starfire              = { "Mighty Bash",          "Ravage",           "Starfire",            "lunar" },
  moonfire              = { "Bloody Paws",          "Open Wounds",      "Moonfire",            "lunar" },
  starsurge             = { "Bone Crusher",         "Finishing Claw",   "Starsurge",           "lunar" },
  faerie_fire           = { "Expose Flank",         "Serrated Claws",   "Faerie Fire",         "solar" },
  insect_swarm          = { "Bristling Fur",        "Blinding Dust",    "Insect Swarm",        "solar" },
  hurricane             = { "Earthshaker",             "Whirl of Claws",   "Hurricane",           "lunar" },
  entangling_roots      = { "Incapacitating Roar",  "Maim",             "Entangling Roots",    "solar" },
  starfall              = { "Incarnation",          "Berserk",          "Starfall",            "lunar" },
  natures_grace         = { "Ambush",               "Silent Stalker",   "Nature's Grace",      "solar" },
  moonkin_aura          = { "Ursine Might",         "Prowl",            "Moonkin Aura",        "lunar" },
  thorns                = { "Razorhide",            "Spiked Mane",      "Solar Thorns",        "solar" },
  natures_swiftness     = { "Wild Rush",            "Quickstep",        "Shooting Stars",      "lunar" },
  rebirth               = { "Last Stand",           "Nine Lives",       "Daybreak",            "solar" },
  gift_of_nature        = { "Mighty Roots",         "Renewed Hunt",     "Photosynthesis",      "solar" },
  borrowed_hide         = { "Borrowed Hide",        "Phantom Pelt",     "Veil of Stars",       "lunar" },
  root_and_fang         = { "Root and Claw",        "Root and Fang",    "Root and Moon",       "solar" },
}
-- Les trois finishers de départ gardent le barème de Ferocious Bite.
-- Les frappes de Mangle et le meilleur ratio de Starsurge restent à acquérir.
local models = {
  bear = {},
  cat = { wrath = "shred", maul = "rake", mangle = "ferocious_bite" },
  moonkin = { maul = "moonfire", swipe = "hurricane", mangle = "starsurge" },
}
local resources = { bear = "Frenzy", cat = "Combo", moonkin = "Astral Power", tree = "Sap" }
local function adaptText(t, word)
  return (t:gsub("Charges?", word):gsub("Combo", word):gsub("Frenzy", word))
end

-- Le pouvoir de la meute accompagne les attaques de la forme choisie.
ns.Language.trigger("Bear Attacks")
ns.Language.trigger("Moonkin Attacks")
ns.Language.trigger("End of turn in Cat")
ns.Language.trigger("End of turn in Bear")
local function makeVariant(leg, slot, id, row)
  local key = leg.permanentForm
  local original, model = Cards[id], models[key][id] or id
  local source = Cards[model]
  local v = ns.Util.copyMap(source)
  v.id, v.name, v.original, v.artSource = leg.id .. "_" .. id, row[slot], id, model
  v.variant, v.noReward, v.questUnlock = true, true, nil
  v.path, v.level, v.rarity, v.form = leg.path, original.level, original.rarity, key
  if key == "moonkin" then v.astral, v.resourceKey = row[4], "astral" end
  assert(Card.tiers(model) == Card.tiers(id) and not Cards[v.id], id)
  for n = 0, Card.tiers(model) do
    local d = Card.defById(model, n)
    local t = v
    if n > 0 then
      local k = Card.UP_KEYS[n]
      t = ns.Util.copyMap(source[k])
      v[k] = t
    end
    local word = resources[key]
    t.text = adaptText(d.text, word)
    if id == "leader_of_the_pack" then
      t.text = t.text:gsub("Cat Attacks", ns.Language.formWord(key) .. " Attacks")
    elseif id == "moonkin_aura" then
      t.text = t.text:gsub("in Moonkin", "in " .. ns.Language.formWord(key)):gsub(" and gain ", ", +")
    end
    if model == "swipe" and key == "cat" then
      local amount = n == 3 and 2 or 1
      t.effects = { d.effects[1], { "res", amount } }
      t.text = ("Deal %d to all.\n+%d Combo."):format(d.effects[1][2], amount)
    elseif model == "wrath" and key == "bear" then
      local damage = ({ 3, 5, 6, 8 })[n + 1]
      t.effects = { { "damage", damage, all = true }, { "res", 1 } }
      t.text = ("Deal %d to all.\n+1 Frenzy."):format(damage)
      t.target = nil
    elseif (key == "cat" or key == "moonkin") and
        (model == "starfire" or model == "hurricane" or model == "root_and_fang") then
      t.effects = ns.Util.copyArr(d.effects)
      t.effects[#t.effects + 1] = { "res", 1 }
      t.text = t.text:gsub("\nRetain%.", "") .. "\n+1 " .. word .. "." .. (d.retain and "\nRetain." or "")
    end
  end
  leg.transforms[id], Cards[v.id] = v.id, v
end

for id, row in pairs(families) do
  makeVariant(claw, 1, id, row)
  makeVariant(fang, 2, id, row)
  makeVariant(moon, 3, id, row)
end
Card.clearCache()

-- Notes complémentaires communes à la sélection, aux icônes et aux infobulles.
D.formNotes = {}
for key, resource in pairs(resources) do
  local notes = {
    idol_of_the_wild = "The first Druid card each combat costs 0.",
    wolfshead_helm = "Draw 1 on the first Druid card each turn.",
    idol_of_ferocity = "Draw 1 on every Surge, including the class spell.",
    idol_of_the_moon = "End of turn: gain 4 Absorb in this form.",
    idol_of_rejuvenation = "Tree cards keep their bonus without changing form.",
    furor = "Gain 1 " .. resource .. " on the first Druid card each turn and on type changes, up to the usual limit.",
    eclipse = "The same threshold and damage bonus apply to Cast cards of this form.",
    king_of_the_jungle = "The class spell also triggers Surge bonuses.",
    heart_of_the_wild = "Begin with the reserve for this form. Healing cards use the same reserve.",
    owlkin_frenzy = "Hits grant " .. resource .. " and the end-of-turn Absorb still applies.",
    natural_shapeshifter = "Start each combat with 1 extra " .. resource .. " per rank.",
    living_seed = "Each heal grants 1 Absorb per rank.",
    shapeshifters_ward = "Gain 1 Absorb on the first Druid card each turn.",
    master_shapeshifter = "Gain 1 " .. resource .. " on the second Druid card type change each turn.",
    survival_instincts = "Surviving a lethal hit keeps the current form.",
  }
  if key == "bear" or key == "moonkin" then
    notes.natural_shapeshifter = "Change Druid card type twice in a turn to gain 1 " .. resource .. " per rank, once per combat."
    notes.living_seed = "Healing lost HP grants 1 Absorb per rank."
  end
  if key ~= "bear" then
    notes.mark_of_ursol = "Each Surge grants the Ironfur percentage of the points spent as Absorb."
    notes.feral_instinct = "Attack hits deal 1 more in this form."
    notes.idol_of_brutality = "Attack hits deal 2 more in this form."
  end
  if key ~= "moonkin" then
    notes.moonglow = "End of turn: gain 1 Absorb."
    notes.balance = "End of turn: deal 1 to all."
  end
  if key ~= "cat" then notes.feral = "The first Druid card each turn grants 1 " .. resource .. "." end
  if key == "bear" then
    notes.lifebloom = "Regen still grants Frenzy when Pulverize prevents its healing."
    notes.feral = "The first Druid card type change each turn grants 1 Frenzy."
    notes.shapeshifters_ward = "Gain 1 Absorb on the first Druid card type change each turn."
    notes.living_seed = "The first heal to restore HP each turn grants 1 Absorb per rank."
  end
  if key == "tree" then
    -- Un compte Restauration peut encore avoir l'histoire Farouche à faire.
    notes.split_paw = "In the Grove, win after three heals instead of shifts."
    notes.rowan_seed = "In the Grove, each heal grows a root. Grow twelve."
    notes.king_of_the_jungle = nil
    notes.idol_of_ferocity = "Draw 1 on every Surge."
    notes.idol_of_rejuvenation = "Tree cards give the Druid 3 Absorb."
    notes.living_seed = "Gain 1 Absorb per rank on healing and at the end of the turn."
    notes.restoration = "Regen +1. Targeted companion heals give Bond +3 (+2 to Moonkin)."
  end
  D.formNotes[key] = notes
end
