-- Druid of the Grove. Le moteur gère la ligne, les intentions et les pertes.
-- Ici se trouvent le soin, les ordres du Druide et les variantes de son deck.
local _, ns = ...
local C, D, Cards, Card = ns.Combat, ns.Druid, ns.Cards, ns.Card
local L, P = ns.Language, ns.Party
local leg = assert(Cards.druid_of_the_grove)
L.resource("sap", { name = "Sap", text = "direct heals grant 1 per card or spell." })
L.trigger("Tree Attacks")
L.trigger("End of turn in Tree")
L.keyword("groveMark", { name = "Mark prey", pattern = "Mark prey", text = "companions focus this enemy." })
L.keyword("groveGuard", { name = "Bear guards", pattern = "Bear guards", text = "target Bear to intercept the next direct hit." })
L.keyword("groveHunt", { name = "Pack acts", pattern = "Pack acts",
  text = "all act now with +1 Bond each per Sap above 2." })

L.keyword("groveBond", { name = "Bond", pattern = "Bond", text = "First per action gains +2 per zone after Westfall." })

leg.permanentForm, leg.party, leg.resourceKey = "tree", true, "sap"
leg.spellOverride, leg.transforms = "lifeline", {}
leg.deckRule = "Each zone after Westfall adds 2 to the first Bond per action. Max HP grows from Stranglethorn.\nSurvivors recover after combat. Fallen companions return next zone.\nDirect heals grant 1 Sap per card or spell. Bonds boost the next companion action."
leg.deckHooks = leg.deckHooks or {}
leg.deckHooks.onHeal = function(c)
  -- Un seul gain par résolution, même avec quatre cibles. Regen ne joue pas de carte.
  local ctx = c.cardCtx
  if ctx and not ctx.sap and not ctx.potion then
    ctx.sap = true
    C.gainRes(c, 1, "heal")
  end
end

-- Au prochain tour, après l'effacement des boucliers ordinaires.
leg.deckHooks.onTurnStart = function(c)
  if not c.party then return end
  for i = 1, 4 do
    local u = P.unit(c, i)
    if u.oakWard then
      P.block(c, u, u.oakWard)
      u.oakWard = nil
    end
  end
end

-- Le sort est également prêté pendant l'histoire, avant le déblocage de l'Arbre.
Cards.lifeline = {
  id = "lifeline", name = "Lifeline", class = "druid", path = "restoration", level = 1,
  classSpell = true, noReward = true, rarity = "basic", cost = 1, type = "skill", target = "ally",
  text = "Heal 2 or 1 on self.\nHeal 5 during trial.", spellRule = "In Tree, heal a companion for 2 or yourself for 1.\nDuring the trial, heal any ally for 5.\nOnce per turn.",
  effects = { { "lifeline", 5 } },
  canPlay = function(c) return c.party ~= nil and c.cls.lifelineRound ~= c.round end,
  preview = function(c)
    local ready = c.cls.lifelineRound ~= c.round
    return { value = ready and (c.cls.permanentForm == "tree" and "+2" or "+5") or "-", good = ready,
      lines = { not ready and "Already used this turn." or
        c.cls.permanentForm == "tree" and "Heal a companion for 2 or yourself for 1." or "Heal any ally for 5." } }
  end,
}
ns.Effects.lifeline = function(c, ctx, e)
  c.cls.lifelineRound = c.round
  local amount = c.cls.permanentForm == "tree" and (ctx.target == c.player and 1 or 2) or e[2]
  P.heal(c, ctx.target, amount)
end
ns.Effects.groveBond = function(c, ctx, e)
  if e.all then
    for i = 1, 3 do P.bond(c, c.party[i], e[2], e[3]) end
  else
    P.bond(c, ctx.target, e[2], e[3])
  end
end
ns.Effects.groveWard = function(c, ctx, e)
  local u = ctx.target
  if not u or u.dead then return end
  P.block(c, u, e[2])
  u.oakWard = (u.oakWard or 0) + e[2]
end
ns.Effects.groveMark = function(c, ctx)
  if not ctx.target.dead then P.mark(c, ctx.target) end
end
ns.Effects.groveHunt = function(c, ctx)
  if ctx.surge < 2 or not c.party or c.result then return end
  local extra = ctx.surge - 2
  if extra > 0 then
    for i = 1, 3 do P.bond(c, c.party[i], extra, extra) end
  end
  P.hunt(c, ctx.target)
end
ns.Effects.groveGuard = function(c, ctx)
  if ctx.target == c.party[1] then P.guard(c) end
end
ns.Effects.groveHeal = function(c, ctx, e)
  local n = e[2]
  if e.per then n = n + e.per[1] * (ctx.target.st.regen or 0) end
  if n > 0 then P.heal(c, ctx.target, n) end
end
ns.Effects.groveBlock = function(c, ctx, e)
  local n = e[2]
  if e.more then n = C.amount(c, ctx, e, n, ctx.target) end
  P.block(c, ctx.target, n)
end
ns.Effects.groveRegen = function(c, ctx, e) P.regen(c, ctx.target, e[2]) end
ns.Effects.groveTranquility = function(c, ctx, e)
  for i = 1, 4 do
    local u = P.unit(c, i)
    if u and not u.dead then
      P.heal(c, u, e[2])
      if c.result then break end
      P.regen(c, u, e[3])
    end
  end
end

-- Les variantes réduisent le soin de base et la régénération, avant les
-- bonus des talents. Chaque effet et son texte sont ajustés ensemble.
local function reduced(n) return math.floor(n / 2) end
local function support(v, t, d)
  v.target = "ally"
  t.text = t.text:gsub("Gain (%d+) Absorb", "Give %1 Absorb"):gsub("Gain Regen (%d+)", "Give Regen %1.")
    :gsub("gain (%d+) more", "give %1 more")
  t.effects = {}
  for i, effect in ipairs(d.effects) do
    local e = ns.Util.copyMap(effect)
    if e[1] == "heal" then
      e[1], e[2] = "groveHeal", reduced(e[2])
      if e.per then e.per = { math.ceil(e.per[1] / 2), e.per[2] } end
      local n = e.per and e.per[1] or e[2]
      t.text = t.text:gsub("Heal %d+", "Heal " .. n)
    elseif e[1] == "absorb" then e[1] = "groveBlock"
    elseif e[1] == "apply" and e[2] == "regen" then
      e = { "groveRegen", reduced(e[3]) }
      t.text = t.text:gsub("Regen %d+", "Regen " .. e[2])
    end
    t.effects[i] = e
  end
end

local function variant(id, name, adapt, alternate)
  local src = assert(Cards[id], id)
  local v = ns.Util.copyMap(src)
  v.id, v.name, v.original, v.artSource = leg.id .. "_" .. (alternate or id), name or src.name, id, id
  v.variant, v.noReward, v.questUnlock = true, true, nil
  v.path, v.form, v.resourceKey = "restoration", "tree", "sap"
  for n = 0, Card.tiers(id) do
    local d, t = Card.defById(id, n), v
    if n > 0 then
      local k = Card.UP_KEYS[n]
      t = ns.Util.copyMap(src[k])
      v[k] = t
    end
    t.text = d.text:gsub("Charges?", "Sap"):gsub("Combo", "Sap"):gsub("Frenzy", "Sap")
      :gsub("Cat Attacks", "Tree Attacks"):gsub("in Moonkin", "in Tree"):gsub(" and gain ", ", +")
    if adapt then adapt(v, t, d, n + 1) end
  end
  local map = alternate and leg.alternates or leg.transforms
  map[id], Cards[v.id] = v.id, v
end

variant("wrath", "Briar Mark", function(v, t, d, k)
  local hit, bleed = ({ 4, 6, 8, 10 })[k], k >= 3 and 2 or 1
  t.effects = { { "damage", hit }, { "groveMark" }, { "apply", "pain", bleed, icon = "bleed" } }
  t.text = ("Deal %d.\nMark prey.\nApply DoT %d"):format(hit, bleed)
end)
variant("thick_hide", "Living Bark", function(v, t, d, k)
  local block, heal = ({ 2, 3, 4, 5 })[k], k >= 3 and 2 or 1
  v.target = "ally"
  t.effects = { { "groveBlock", block }, { "groveHeal", heal } }
  t.text = ("Give %d Absorb.\nHeal %d."):format(block, heal) .. (d.retain and "\nRetain." or "")
end)
variant("maul", "Stand Guard", function(v, t, d, k)
  local block = ({ 5, 8, 10, 12 })[k]
  v.type, v.target = "skill", "ally"
  t.effects = { { "groveBlock", block }, { "groveGuard" } }
  t.text = ("Give %d Absorb.\nBear guards."):format(block)
end)
-- L'ordre des exemplaires dans le deck, avant mélange, détermine
-- l'alternative. Les améliorations et l'identité de la carte restent stables.
leg.alternates = {}
variant("thick_hide", "Wild Bond", function(v, t, d, k)
  local n, aoe = ({ 7, 8, 9, 9 })[k], k == 1 and 3 or 4
  v.target = "ally"
  t.effects = { { "groveBond", n, aoe } }
  t.text = ("Bond an ally.\nBear +%d Absorb, Cat +%d, Moonkin +%d.\nSelf +1 Sap."):format(n, n, aoe)
    .. (d.retain and "\nRetain." or "")
end, "wild_bond")
variant("maul", "Oak Ward", function(v, t, d, k)
  local n = ({ 2, 3, 4, 5 })[k]
  v.type, v.target = "skill", "ally"
  t.effects = { { "groveWard", n } }
  t.text = ("Give %d Absorb now and again next turn."):format(n)
end, "oak_ward")
variant("mark_of_the_wild", "Pack Roar", function(v, t, d, k)
  local n, aoe = ({ 4, 5, 6, 6 })[k], k >= 3 and 3 or 2
  t.effects = { { "groveBond", n, aoe, all = true }, { "draw", 1 } }
  t.text = ("Bond all.\nBear +%d Absorb, Cat +%d, Moonkin +%d.\nDraw 1."):format(n, n, aoe)
    .. (d.retain and "\nRetain." or "")
end)
variant("ferocious_bite", "Wild Hunt", function(v, t, d, k)
  local hit, per = ({ 3, 5, 5, 5 })[k], k >= 3 and 2 or 1
  v.minRes = nil
  t.effects = { { "surge" }, { "damage", hit, per = { per, "surge" } }, { "groveHunt" } }
  t.text = ("Surge: deal %d + %d per Sap.\nPack acts at 2+ Sap."):format(hit, per) .. (d.retain and "\nRetain." or "")
end)

-- Les frappes d'ours deviennent des sorts de ronces, utilisables même seul.
variant("swipe", "Bramble Patch", function(v, t, d, k)
  local damage = d.effects[1][2]
  local bleed = k == 4 and 3 or 1
  t.effects = { { "damage", damage, all = true }, { "apply", "pain", bleed, all = true } }
  t.text = ("Deal %d to all.\nApply DoT %d to all"):format(damage, bleed)
end)
variant("mangle", "Rootburst", function(v, t, d, k)
  local hit = k == 1 and 4 or 5
  t.effects = { { "surge" }, { "damage", 0, per = { hit, "surge" } }, { "res", 2 } }
  t.text = ("Surge: deal %d per Sap.\n+2 Sap."):format(hit) .. (d.retain and "\nRetain." or "")
end)
variant("tranquility", nil, function(v, t, d, k)
  local heal, regen = k == 1 and 1 or 2, k == 1 and 1 or 2
  t.effects = { { "groveTranquility", heal, regen } }
  t.text = ("Heal all for %d.\nGive Regen %d to all.\nExhaust."):format(heal, regen) .. (d.retain and "\nRetain." or "")
end)
for _, id in ipairs({ "rejuvenation", "regrowth", "swiftmend", "healing_touch",
    "borrowed_hide", "grove_balm", "grove_shelter" }) do variant(id, nil, support) end
variant("frenzied_regeneration", "Ironbark", support)

-- Contrôle, attaques et pouvoirs s'appuient sur les mêmes effets, alimentés par la sève.
for id, name in pairs({
  shred = "Lashing Vine", rake = "Briar Thorn", rip = "Grasping Roots", skull_bash = "Silencing Root",
  tigers_fury = "Spring Rain", demoralizing_roar = "Wild Chorus", leader_of_the_pack = "Grove Keeper",
  starfire = "Sunbeam", moonfire = "Spore Cloud", starsurge = "Overrun", faerie_fire = "Faerie Fire",
  insect_swarm = "Insect Swarm", hurricane = "Leaf Storm", entangling_roots = "Entangling Roots",
  starfall = "Wrath of Nature", natures_grace = "Nature's Grace", moonkin_aura = "Canopy",
  thorns = "Thorns", natures_swiftness = "Nature's Swiftness", rebirth = "Rebirth",
  gift_of_nature = "Gift of Nature", root_and_fang = "Root and Fang",
}) do variant(id, name) end
Card.clearCache()
