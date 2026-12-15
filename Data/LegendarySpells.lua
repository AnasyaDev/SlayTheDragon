-- Pouvoirs des histoires. Les variantes partent de la fiche effective de chaque
-- palier. On conserve coûts, mots-clés et talents, sans toucher au deck sauvegardé.
local _, ns = ...
local C, Card, U = ns.Combat, ns.Card, ns.Util
local min = math.min

local function spell(legend, d)
  local leg = assert(ns.Cards[legend])
  assert(not ns.Cards[d.id], d.id)
  leg.spellOverride, leg.transforms = d.id, {}
  d.class, d.path, d.classSpell, d.noReward = leg.class, leg.path, true, true
  d.type, d.level, d.rarity = "skill", 1, "basic"
  if d.castEffect then
    -- y compris pendant un tour gratuit. Le verrou est propre au combat.
    local ready, cast = d.canPlay, d.castEffect
    d.castEffect = nil
    d.canPlay = function(c) return c.cls.legendRound ~= c.round and ready(c) end
    d.effects = { { "legendSpell" } }
    d.resolveSpell = function(c, ctx)
      c.cls.legendRound = c.round
      cast(c, ctx)
    end
    d.spellRule = d.spellRule .. "\nOnce per turn."
  end
  ns.Cards[d.id] = d
  return leg
end
ns.Effects.legendSpell = function(c, ctx) ctx.def.resolveSpell(c, ctx) end

local function variant(leg, id, name, change, school)
  local base = assert(ns.Cards[id])
  local v = U.copyMap(base)
  v.id, v.name, v.original, v.variant, v.noReward = leg.path .. "_" .. id, name, id, true, true
  v.path, v.school = leg.path, school or base.school
  assert(v.class == leg.class and not ns.Cards[v.id], v.id)
  for n = 0, Card.tiers(id) do
    local d = Card.defById(id, n)
    local t = v
    if n > 0 then
      local key = Card.UP_KEYS[n]
      t = U.copyMap(base[key])
      v[key] = t
    end
    t.effects, t.text = U.copyArr(d.effects), d.text
    change(t, n, d, v)
  end
  ns.Cards[v.id], leg.transforms[id] = v, v.id
  Card.clearCache()
  return v
end
local function extra(effect, text)
  return function(t)
    t.effects[#t.effects + 1] = effect
    local at = t.text:find("Apply ") or t.text:find("Gain Parry")
    if at then t.text = t.text:sub(1, at - 1) .. text .. "\n" .. t.text:sub(at)
    else t.text = t.text .. "\n" .. text end
  end
end
local function strike(c, n, target)
  C.strike(c, c.spell.id, n, target, "legend_hit", nil, { kind = "other" })
end
local function preview(value, line)
  return { value = tostring(value), good = true, lines = { line } }
end

-- Druide. La mémoire des formes survit aux fins de tour. Trois parmi les quatre suffisent.
local function forms(c)
  local n = 0
  for _, form in ipairs(ns.Druid.FORMS) do
    if c.cls.tracks and c.cls.tracks[form] then n = n + 1 end
  end
  return min(3, n)
end
function ns.Druid.track(c, form)
  c.cls.tracks = c.cls.tracks or {}
  c.cls.tracks[form] = true
end
ns.Effects.wildTrack = function(c, ctx, e) ns.Druid.track(c, e[2]) end
local wild = spell("the_wild_within", {
  id = "primal_union", name = "Primal Union", cost = 1,
  text = "2 tracks, +5 Absorb.\n3 deal 8 to all instead.",
  spellRule = "Track each distinct form entered.\nSpend all tracks.\n2 grant 5 Absorb. At 3, deal 8 to all instead.",
  canPlay = function(c) return forms(c) >= 2 end,
  castEffect = function(c)
    local n = forms(c)
    c.cls.tracks = nil
    if n == 2 then C.gainBlock(c, c.player, 5) else strike(c, 8, "all") end
  end,
  preview = function(c)
    local names = {}
    for _, form in ipairs(ns.Druid.FORMS) do
      if c.cls.tracks and c.cls.tracks[form] then names[#names + 1] = form end
    end
    return preview(forms(c) .. "/3", #names > 0 and ("Tracked: " .. table.concat(names, ", ")) or "No tracks yet.")
  end,
})
variant(wild, "maul", "Twin Claws", extra({ "wildTrack", "cat" }, "Track Cat."))
variant(wild, "ferocious_bite", "Feral Memory", extra({ "wildTrack", "bear" }, "Surge: track Bear."))

-- Mage et Voleur. Chaque ennemi perd ses propres charges avant le coup.
-- Prendre la liste avant les dégâts pour ne pas consommer le poison propagé par un décès.
local function discharge(status, limit, factor)
  local function amount(c, e)
    if status == "demoralized" and c.cls.permafrost == e.uid then return 0 end
    local n = C.status(e, status)
    if status == "pain" and e.protectRound == c.round then n = math.max(0, n - 3) end
    return min(limit, n)
  end
  local function total(c)
    local n = 0
    for _, e in ipairs(c.enemies) do if not e.dead then n = n + amount(c, e) end end
    return n * factor
  end
  return function(c) return total(c) > 0 end, function(c)
    local hits = {}
    for _, e in ipairs(C.aliveEnemies(c)) do
      local n = amount(c, e)
      if n > 0 then
        hits[#hits + 1] = { enemy = e, damage = n * factor }
        C.applyStatus(c, e, status, -n)
      end
    end
    for _, hit in ipairs(hits) do
      if not c.result then strike(c, hit.damage, hit.enemy) end
    end
  end, function(c)
    local lines = {}
    for _, e in ipairs(c.enemies) do
      if not e.dead and amount(c, e) > 0 then
        lines[#lines + 1] = ("%s: %d base damage"):format(ns.Enemies[e.id].name, factor * amount(c, e))
      end
    end
    return { value = tostring(total(c)), good = total(c) > 0, lines = lines }
  end
end
local frozen, shatter, icePreview = discharge("demoralized", 3, 5)
local winter = spell("eternal_winter", {
  id = "ice_fracture", name = "Ice Fracture", cost = 1, school = "frost",
  text = "Spend up to 3 Demoralized per foe.\nDeal 5 per point.",
  spellRule = "Consume up to 3 turns of Demoralized on each enemy.\nDeal 5 per turn consumed to that enemy.\nPermafrost protects its target.",
  canPlay = frozen, castEffect = shatter, preview = icePreview,
})
variant(winter, "fireball", "Glacial Spike", function(t)
  t.effects[2] = { "apply", "demoralized", 1 }
  t.text = t.text:gsub("Apply DoT %d+", "Apply Demoralized 1 ⌛")
end, "frost")
variant(winter, "arcane_blast", "Ice Lance", extra({ "apply", "demoralized", 1 }, "Apply Demoralized 1 ⌛"), "frost")

local poisoned, venom, poisonPreview = discharge("pain", 5, 6)
local whisper = spell("last_whisper", {
  id = "venom_burst", name = "Venom Burst", cost = 0,
  text = "Spend DoT on all foes (max 5 each).\nDeal 6 per point.",
  spellRule = "Consume up to 5 DoT on each enemy.\nDeal 6 per DoT consumed to that enemy.\nOnly remaining DoT can spread.\nDeep Injection protects 3 DoT this turn.",
  canPlay = poisoned, castEffect = venom, preview = poisonPreview,
})
variant(whisper, "feint", "Toxic Mist", extra({ "apply", "pain", 1, icon = "poison", all = true }, "Apply DoT 1 to all"))
ns.Effects.venomCut = function(c, ctx)
  ns.Effects.apply(c, ctx, { "apply", "pain", ctx.surge, icon = "poison" })
end
variant(whisper, "eviscerate", "Venomous Cut", extra({ "venomCut" }, "Surge: apply DoT 1 per Combo."))

-- Guerrier. Garder la protection pour la phase ennemie ou l'engager sur une cible.
local function shield(c) return min(15, c.player.block) end
local wall = spell("immovable_object", {
  id = "shield_breaker", name = "Shield Breaker", cost = 1, target = "enemy",
  text = "Spend up to 15 Absorb.\nDeal that much damage.",
  spellRule = "Spend up to 15 Absorb.\nDeal that much damage to one enemy.",
  canPlay = function(c) return shield(c) > 0 end,
  castEffect = function(c, ctx)
    local n = shield(c)
    c.player.block = c.player.block - n
    strike(c, n, ctx.target)
  end,
  preview = function(c) return preview(shield(c), ("Absorb left: %d"):format(c.player.block - shield(c))) end,
})
variant(wall, "bloodrage", "Iron Resolve", extra({ "absorb", 2 }, "Gain 2 Absorb."))
variant(wall, "heroic_strike", "Guarded Blow", extra({ "absorb", 3, cond = "spent" }, "If spent, +3 Absorb."))

-- Prêtre. La folie accumulée peut être consacrée à la survie au lieu d'un Surge.
local function insanity(c) return min(5, c.player.res) end
local madness = spell("surrender_to_madness", {
  id = "void_pulse", name = "Void Pulse", cost = 0, school = "shadow",
  text = "Heal 2 per Insanity spent.\nAt 5, deal 10 to all.",
  spellRule = "Spend up to 5 Insanity.\nHeal 2 per point. At 5, also deal 10 to all.",
  canPlay = function(c) return insanity(c) > 0 end,
  castEffect = function(c)
    local n = insanity(c)
    C.spendRes(c, n)
    C.heal(c, c.player, 2 * n)
    if n == 5 then strike(c, 10, "all") end
  end,
  preview = function(c) return preview(insanity(c) .. "/5", ("Base healing: %d"):format(2 * insanity(c))) end,
})
variant(madness, "smite", "Mind Spike", extra({ "res", 1 }, "+1 Insanity."), "shadow")
variant(madness, "inner_fire", "Veil of Dusk", extra({ "res", 1 }, "+1 Insanity."))

-- Démoniste Affliction. Conserver les crochets de Siphon Life et sa réserve de fragments.
local tithe = spell("everlasting_affliction", {
  id = "soul_tithe", name = "Soul Tithe", cost = 1, minRes = 1, school = "shadow", siphon = true,
  text = "Surge: heal up to 5 per Soul Shard.\nSurge: at 3+, DoT 1 to all.",
  spellRule = ns.Warlock.siphonText(nil) .. "\nAt 3+ Shards spent, apply DoT 1 to all.",
  effects = { { "surge" }, { "siphon" }, { "soulTithe" } },
})
ns.Effects.soulTithe = function(c, ctx)
  if ctx.surge >= 3 then
    for _, e in ipairs(C.aliveEnemies(c)) do C.applyStatus(c, e, "pain", 1) end
  end
end
ns.Effects.titheGuard = function(c)
  if ns.Warlock.dotTotal(c) >= 10 then C.gainBlock(c, c.player, 1) end
end
variant(tithe, "demon_skin", "Shroud of Pain", extra({ "titheGuard" }, "10+ total DoT: +1 Absorb."))
variant(tithe, "corruption", "Soul Blight", extra({ "res", 1 }, "+1 Soul Shard."))

-- Les définitions calculées avant l'enregistrement des sorts doivent être relues.
Card.clearCache()

-- Fabrique commune aux voies spécialisées. Les paliers et la prévision sont
-- les mêmes pour une carte proposée, une carte du deck et sa version en main.
ns.Paths = { spell = spell, variant = variant, extra = extra, strike = strike, preview = preview }
