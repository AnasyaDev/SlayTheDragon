-- Legion's Call. Les diablotins sauvages persistent jusqu'à Implosion ou la fin
-- du combat. Ils partagent une réserve distincte du démon majeur (slot demon).
local _, ns = ...
local C, W, Card = ns.Combat, ns.Warlock, ns.Card
local leg = ns.Cards.legion_call
leg.transforms, leg.spellOverride = {}, "implosion"
leg.deckRule = "Each Wild Imp hits a random enemy at turn end for 2 damage, or 3 while you hold at least 2 Soul Shards."
-- 3 × (1,625^n − 1), arrondi. Paliers explicites pour figer la courbe.
local blastDamage = { [0] = 0, 2, 5, 10, 18, 31, 52 }
W.IMP_CAP, W.IMP_HIT = #blastDamage, 2

function W.imps(c) return c.cls.imps or 0 end

local function summon(c, n)
  c.cls.imps = math.min(W.IMP_CAP, W.imps(c) + n)
end
ns.Effects.imps = function(c, ctx, e)
  summon(c, C.modify(c, "impCount", e[2], ctx.def) + (e.surge and (ctx.surge or 0) or 0))
end

-- Une cible par diablotin. Les cibles mortes disparaissent du tirage suivant.
function W.impDamage(c)
  return W.IMP_HIT + (c.player.res >= 2 and 1 or 0)
end

function W.impVolley(c)
  for i = 1, W.imps(c) do
    if c.result then break end
    C.strike(c, "imp", W.impDamage(c), W.randomEnemy(c), "demon_attack", nil, { kind = "other" })
  end
end

function W.blast(c, n)
  n = n or W.imps(c)
  return blastDamage[n] + n * C.modify(c, "impBlast", 0)
end
ns.Effects.implode = function(c, ctx)
  local damage = W.blast(c)
  local spent = math.min(c.player.res, W.imps(c))
  c.cls.imps = 0
  if spent > 0 then
    C.spendRes(c, spent)
    C.heal(c, c.player, spent * W.perShard(c))
  end
  C.strike(c, "implosion", damage, "all", "demon_attack", nil, { kind = "other" })
end
ns.Cards.implosion = {
  id = "implosion", class = "warlock", level = 1, type = "skill", name = "Implosion", cost = 1,
  classSpell = true, noReward = true, path = "demonology", school = "fire", rarity = "basic",
  canPlay = function(c) return W.imps(c) > 0 end,
  text = "Sacrifice all Imps.\n2/5/10/18/31/52 damage to all.",
  spellRule = "Sacrifice all Imps.\nDeal 2/5/10/18/31/52 to all.\nHeal 5 per Shard, one per Imp.",
  effects = { { "implode" } },
}

-- La version de chaque palier est construite au chargement depuis la fiche
-- effective de l'originale. Le deck sauvegardé garde ses identifiants de base.
local function variant(id, name, build)
  local key = "legion_" .. id
  local original = ns.Cards[id]
  local v = { id = key, original = id, name = name, class = "warlock", variant = true, noReward = true,
    type = original.type, level = original.level, school = original.school,
    path = "demonology", rarity = original.rarity, target = original.target,
    power = original.power, demon = original.demon, slot = original.slot,
    replacedTo = original.replacedTo, cast = original.cast, minRes = original.minRes }
  for n = 0, Card.tiers(id) do
    local d = Card.defById(id, n)
    local t = n == 0 and v or {}
    t.cost, t.payHp, t.exhaust, t.cooldown, t.retain, t.innate = d.cost, d.payHp, d.exhaust, d.cooldown, d.retain, d.innate
    t.effects, t.hooks = {}, d.hooks
    build(t, n + 1, d)
    local lines = {}
    if d.demon then lines[#lines + 1] = "Demon."
    elseif d.power then lines[#lines + 1] = "Power."
    elseif d.cast then lines[#lines + 1] = "Cast." end
    if t.payHp then lines[#lines + 1] = "Pay " .. t.payHp .. " HP." end
    lines[#lines + 1] = t.text
    if t.cooldown then lines[#lines + 1] = "Cooldown " .. t.cooldown .. "." end
    if t.exhaust then lines[#lines + 1] = "Exhaust." end
    if t.retain then lines[#lines + 1] = "Retain." end
    if t.innate then lines[#lines + 1] = "Innate." end
    t.text = table.concat(lines, "\n")
    if n > 0 then v[Card.UP_KEYS[n]] = t end
  end
  ns.Cards[key], leg.transforms[id] = v, key
end

local function call(t, n)
  t.effects[#t.effects + 1] = { "imps", n }
  t.text = (t.text and (t.text .. "\n") or "") .. "Summon " .. n .. (n == 1 and " Imp." or " Imps.")
end
local function attack(t, n)
  t.effects[1], t.text = { "damage", n }, "Deal " .. n .. "."
end
local function brood(id, name, numbers)
  variant(id, name, function(t, i)
    if i == 1 then t.target = nil end
    call(t, numbers[i])
  end)
end
brood("corruption", "Imp Hatchery", { 2, 3, 4, 5 })
brood("seed_of_corruption", "Brood Nest", { 3, 4, 4, 6 })
variant("unstable_affliction", "Unstable Portal", function(t, i)
  t.target = nil
  call(t, math.min(6, i + 3))
  if i == 4 then t.retain = true end
end)
brood("soul_swap", "Smuggled Eggs", { 3, 3, 3, 3 })
variant("curse_of_exhaustion", "Clinging Imp", function(t, i, d)
  call(t, ({ 1, 2, 3, 3 })[i])
  t.effects[2] = d.effects[2]
  t.text = t.text .. "\nApply Demoralized " .. d.effects[2][3] .. " ⌛"
end)
variant("immolate", "Firestarter", function(t, i, d)
  attack(t, d.effects[1][2])
  call(t, i + 1)
end)
variant("malefic_grasp", "Open the Gate", function(t, i)
  t.target = nil
  local extra = i == 4 and 2 or 1
  t.effects = { { "surge" }, { "imps", extra, surge = true } }
  t.text = "Surge: summon " .. extra .. " + 1 Imp per Soul Shard."
end)
variant("soul_rot", "March of Imps", function(t, i)
  local base = i == 4 and 4 or 2
  t.effects = { { "surge" }, { "imps", base, surge = true } }
  t.text = "Surge: summon " .. base .. " + 1 Imp per Soul Shard."
end)
variant("agony", "Brood Mother", function(t, i)
  t.hooks = { onTurnStart = function(c) summon(c, 1) end }
  t.text = "Start of turn: summon 1 Imp."
  if i == 4 then call(t, 2) end
end)
variant("soul_link", "Volatile Bond", function(t, i)
  local bonus = ({ 1, 2, 2, 3 })[i]
  t.hooks = { impBlast = function(c, _, v) return v + bonus end }
  t.text = "Implosion deals +" .. bonus .. " per Imp."
end)
W.DEMONS.brood = function(c, inst, d) summon(c, d.demonN) end
variant("summon_darkglare", "Summon Broodlord", function(t, i)
  t.demonAct, t.demonN = "brood", math.min(i, 3)
  t.text = "End of turn: summon " .. t.demonN .. (i == 1 and " Imp." or " Imps.")
end)
W.DEMONS.herder = function(c) W.impVolley(c) end
variant("summon_felhunter", "Summon Herder", function(t, i, d)
  t.demonAct, t.effects = "herder", d.effects
  t.text = (i == 4 and "Draw 1.\n" or "") .. "End of turn: Imps attack again."
end)
ns.Effects.impVolley = function(c) W.impVolley(c) end
variant("conflagrate", "Fire at Will", function(t, i, d)
  attack(t, d.effects[1][2])
  t.effects[2] = { "impVolley" }
  t.text = t.text .. "\nWild Imps attack now."
end)
-- Les cartes qui lisaient le DoT ont désormais une condition atteignable
-- même lorsque le démon majeur est absent.
C.CONDITIONS.brood = function(c) return W.imps(c) > 0 end
ns.Language.condition("brood", { name = "Brood", text = "if you have an Imp." })
variant("haunt", "Imp Scout", function(t, i, d)
  attack(t, d.effects[1][2])
  t.effects[2] = { "draw", d.effects[2][2], cond = "brood" }
  t.text = t.text .. "\nBrood: draw " .. d.effects[2][2] .. "."
end)
local function blast(t, i, d)
  local n = d.effects[1].more[1][1]
  attack(t, d.effects[1][2])
  t.effects[1].more = { { n, "brood" } }
  t.text = t.text .. "\nBrood: deal " .. n .. " more."
end
variant("incinerate", "Pack Fire", blast)
variant("chaos_bolt", "Legion Bolt", blast)
variant("eradication", "Hellfire Pact", function(t, i)
  local n = i == 4 and 4 or 3
  t.hooks = { damage = function(c, _, v, dst, d)
    if d and d.type == "attack" and W.imps(c) > 0 then return v + n end
    return v
  end }
  t.text = "With an Imp, Attacks deal " .. n .. " more."
end)
