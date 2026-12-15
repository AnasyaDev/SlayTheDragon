-- Précision, Survie et Maîtrise des bêtes.
local _, ns = ...
local C, H, P, Card = ns.Combat, ns.Hunter, ns.Paths, ns.Card
local min, max = math.min, math.max
local function append(t, line)
  local body, suffix = t:match("^(.-)(\nRetain%.)$")
  return (body or t) .. "\n" .. line .. (suffix or "")
end

-- Le familier éclaire la cible. La marque suit les cartes ciblées et
-- l'éventuel changement de cible au décès de l'adversaire visé.
local function aim(c) return c.cls.aim or 0 end
local function focus(c, enemy)
  if not enemy then return end
  local s = c.cls
  if s.sight and s.sight ~= enemy.uid then
    if not s.steady then s.aim = max(0, aim(c) - 1) end
    s.steady = nil
  end
  s.sight = enemy.uid
end
function H.scout(c, n)
  focus(c, H.petTarget(c))
  if aim(c) == 0 and C.hasEpic(c, "lone_wolf") then n = n + 1 end
  c.cls.aim = min(3, aim(c) + n)
  C.fire(c, "onScout")
  C.gainRes(c, 1, "scout")
end
local shots = { 6, 16, 29 }
function H.sightDamage(c)
  local n = aim(c)
  return C.modify(c, "aimDamage", (shots[n] or 0) + n * (c.player.res or 0), n)
end
-- Un seul soin par tour. Une attaque perforante laisse le bouclier
-- intact et peut donc le traverser de nouveau au tour suivant.
local function deadeyeCover(n, e)
  if n == 3 and e and e.block > 0 then
    return 12, 5
  end
  return n == 3 and 6 or n == 2 and 3 or 0, 0
end
local precision = P.spell("perfect_shot", {
  id = "deadeye", name = "Deadeye Shot", cost = 0,
  text = "Spend Aim to hit the marked foe.",
  spellRule = "1/2/3 Aim: 6/16/29 damage + Frenzy per Aim.\n2+: pierce. 2: gain 3 Absorb. 3: interrupt and gain 6. Against Absorb at 3, gain 12 instead and heal 5.",
  canPlay = function(c) return aim(c) > 0 and H.petTarget(c) ~= nil end,
  castEffect = function(c, ctx)
    local n, base, e = aim(c), H.sightDamage(c), H.petTarget(c)
    c.cls.aim = 0
    ctx.target = e
    local cover, heal = deadeyeCover(n, e)
    if n == 3 then ns.Effects.interrupt(c, ctx, {}) end
    if cover > 0 then C.gainBlock(c, c.player, cover) end
    if heal > 0 then C.heal(c, c.player, heal) end
    if e and not e.dead and not c.result then
      C.dealDamage(c, c.player, e, C.calcDamage(c, c.player, e, base), n >= 2, ctx)
      -- Un tir perforant létal prépare la cible suivante. Ne déclenche
      -- ni les effets de reconnaissance ni la génération de Frénésie.
      if n >= 2 and e.dead and not c.result then
        focus(c, H.petTarget(c))
        c.cls.aim = 1
      end
    end
  end,
  preview = function(c)
    local n, e = aim(c), H.petTarget(c)
    local shot = e and n > 0 and C.calcDamage(c, c.player, e, H.sightDamage(c)) or 0
    local cover, heal = deadeyeCover(n, e)
    local threshold = e and max(0, shot - (n < 2 and e.block or 0)) or 0
    return { value = n .. "/3", good = n > 0, lines = {
      (e and C.enemyName(e) or "No target") .. "  ·  " .. shot .. " damage.",
      "Lethal at " .. threshold .. " HP before special defenses.",
      cover .. " Absorb" .. (heal > 0 and " and heal up to " .. heal .. " HP." or "."),
      c.cls.steady and "Next switch keeps Aim." or "Switching off a live foe costs 1 Aim.",
    } }
  end,
})
precision.text = "Legendary.\nPet attacks build Aim. Lose 1 on a voluntary switch."
precision.intro = "Your pet scouts instead of striking.\nHold your aim for a piercing shot."
precision.deckRule = "Scout for 1 Aim per turn, up to 3. Lone Wolf doubles the first point. Keep Aim on kills. Piercing kills refund 1 Aim."
precision.deckHooks = {
  onCombatStart = function(c) c.cls.aim = 0 end,
  onCardCommitted = function(c, _, inst, d, e)
    if d.target == "enemy" then focus(c, e) end
  end,
  onEnemyDeath = function(c, _, e)
    if c.cls.sight == e.uid then
      local nextTarget = H.petTarget(c)
      c.cls.sight = nextTarget and nextTarget.uid
    end
  end,
}
ns.Effects.steadyPosition = function(c) c.cls.steady = true end
ns.Effects.scout = function(c, ctx, e) H.scout(c, e[2]) end
P.variant(precision, "disengage", "Steady Position", function(t, _, d)
  local n = d.effects[1][2] + 3
  t.effects = { { "absorb", n }, { "steadyPosition" } }
  t.text = append(d.text:gsub("Gain %d+ Absorb", "Gain " .. n .. " Absorb"), "Keep Aim.")
end)
for id, name in pairs({ arcane_shot = "Rangefinder", kill_command = "Spotter's Call", dire_beast = "High Ground",
    intimidation = "Pinning Shot", multi_shot = "Line of Sight", counter_shot = "Cut Short" }) do
  P.variant(precision, id, name, function(t)
    for i, effect in ipairs(t.effects) do
      if effect[1] == "pet" then
        local n = id == "kill_command" and 1 or effect[2]
        t.effects[i] = { "scout", n }
        t.text = t.text:gsub("Pet attacks[^%.]*%.", "+" .. n .. " Aim.")
      end
    end
    if id == "kill_command" then
      table.insert(t.effects, 1, { "damage", 7 })
      t.text = "Deal 7.\n" .. t.text
    end
  end)
end
P.variant(precision, "bestial_wrath", "Longshot", function(t)
  t.effects[2] = { "damage", 0, per = { 6, "surge" } }
  t.text = t.text:gsub("pet attacks once per Frenzy", "deal 6 per Frenzy")
end)
P.variant(precision, "the_beast_within", "Keen Sight", function(t)
  t.text = t.text:gsub("pet attacks%.", "+1 Aim.")
end)
P.variant(precision, "spirit_bond", "Cover", function(t, n)
  local amount = n >= 2 and 3 or 2
  t.hooks = { onCardPlayed = function(c, _, inst, ctx)
    if ctx.def.type == "attack" then C.gainBlock(c, c.player, amount) end
  end }
  t.text = t.text:gsub("Pet attacks:", "Attacks:")
end)

-- Survie. Les emplacements sont signifiants. Le deuxième se déclenche sur
-- l'incantation ou le renforcement. Une fois le premier consommé, il avance.
local function fire(c, i, e)
  if not c.traps[i] or not e or e.dead or c.result then return end
  if i ~= 1 then c.traps[1], c.traps[i] = c.traps[i], c.traps[1] end
  C.triggerTrap(c, e)
end
function H.snareTrigger(c, e, mv, k, i)
  if mv.cast then
    if i == 1 then fire(c, 2, e) end
  elseif k == "attack" then fire(c, 1, e)
  elseif k == "buff" then fire(c, 2, e) end
end
local survival = P.spell("last_snare", {
  id = "spring_the_trap", name = "Spring the Trap", cost = 0, target = "trap",
  text = "Trigger a chosen Trap.",
  spellRule = "Choose a Trap icon. Trigger it now on the last enemy targeted, or the first living enemy.",
  canPlay = function(c) return #c.traps > 0 end,
  castEffect = function(c, ctx) fire(c, ctx.trapIndex, H.petTarget(c)) end,
  preview = function(c)
    local lines = {}
    local enemy = H.petTarget(c)
    if enemy then lines[1] = "Target: " .. C.enemyName(enemy) end
    if c.cls.trapGuard ~= c.round then
      lines[#lines + 1] = ("First trigger: hit all for %d and gain 4 Absorb."):format(4 + c.player.res)
    end
    for i, tr in ipairs(c.traps) do
      lines[#lines + 1] = (i == 1 and "Direct attack: " or "Cast or buff: ") .. Card.def(tr.card).name
    end
    return { value = #c.traps .. "/2", good = #c.traps > 0, lines = lines }
  end,
})
survival.text = "Legendary.\nTwo Traps. Attacks trigger the first. Casts trigger the second."
survival.intro = "Set one trap for attacks and one\nfor spells. Choose which to spring."
survival.deckRule = "Direct attacks trigger slot 1. Casts and buffs trigger slot 2. The first Trap trigger each turn gives 4 Absorb and hits all foes for 4 plus Frenzy. Resisted stuns give 5 more Absorb."
survival.deckHooks = {
  onCombatStart = function(c) c.cls.snare = true end,
  onTrapTriggered = function(c)
    if c.cls.trapGuard ~= c.round then
      c.cls.trapGuard = c.round
      C.gainBlock(c, c.player, 4)
      P.strike(c, 4 + c.player.res, "all")
    end
  end,
  trapSlots = function() return 2 end,
  trapLaunch = function() return false end,
  beforeCard = function(c, _, inst, ctx)
    if ctx.def.trap and ctx.target and C.stunImmune(ctx.target) then
      for _, e in ipairs(ctx.def.effects) do
        if e[1] == "apply" and e[2] == "stunned" then C.gainBlock(c, c.player, 5) break end
      end
    end
  end,
}
ns.Cards.snare_wire = {
  id = "snare_wire", name = "Wire Trap", class = "hunter", path = "survival", artSource = "counterattack",
  variant = true, vanish = true, trap = true, noReward = true, noUpgrade = true,
  rarity = "basic", cost = 0, level = 1, type = "skill", effects = { { "damage", 7 } }, text = "Trap.\nDeal 7.",
}
ns.Effects.tripwire = function(c)
  if #c.traps >= 2 then return end
  local card = Card.new("snare_wire", false, c.nextUid)
  c.nextUid = c.nextUid + 1
  c.traps[#c.traps + 1] = { card = card }
  C.log(c, { t = "trap_set", card = card.uid })
end
ns.Effects.falseTrail = function(c)
  if #c.traps == 2 then c.traps[1], c.traps[2] = c.traps[2], c.traps[1] end
end
ns.Effects.flushOut = function(c, ctx)
  if c.cls.flush == c.round or not c.traps[1] then return end
  c.cls.flush = c.round
  C.copyCard(c, c.traps[1].card, ctx.target)
end
P.variant(survival, "arcane_shot", "Tripwire", function(t)
  t.effects[#t.effects] = { "tripwire" }
  t.text = t.text:gsub("Pet attacks%.", "Arm a Wire Trap.")
end)
P.variant(survival, "disengage", "False Trail", function(t)
  t.effects[#t.effects + 1] = { "falseTrail" }
  t.text = append(t.text, "Swap Traps.")
end)
P.variant(survival, "kill_command", "Flush Out", function(t)
  t.effects[#t.effects] = { "flushOut" }
  table.insert(t.effects, 1, { "damage", 5 })
  t.text = t.text:gsub("Pet attacks twice%.", "Deal 5.\nCopy Trap 1.")
end)

-- Les échos ordinaires appellent un loup. Diversifier les ordres débloque
-- la quatrième frappe. Les premières sauvegardes ne stockaient que le total.
local function echoes(c) return c.cls.packEchoes or 0 end
local function packHits(c)
  local n, seq = echoes(c), c.cls.orders or {}
  if n == 3 and seq[3] and seq[1] ~= seq[2] and seq[2] ~= seq[3] and seq[1] ~= seq[3] then return 4 end
  return n
end
local function order(c, kind)
  local s = c.cls
  s.orders = s.orders or {}
  while #s.orders < echoes(c) do s.orders[#s.orders + 1] = "Wolf" end
  if #s.orders >= 3 then table.remove(s.orders, 1) end
  s.orders[#s.orders + 1] = kind or "Wolf"
  s.packEchoes = #s.orders
end
ns.Effects.packEcho = function(c) order(c) end
ns.Effects.packOrder = function(c, ctx, e) order(c, e[2]) end
ns.Effects.packGuard = function(c) C.gainBlock(c, c.player, echoes(c)) end
local function packHunt(c)
  local orders, hits = c.cls.orders or {}, packHits(c)
  c.cls.orders, c.cls.packEchoes = {}, 0
  for i = 1, hits do
    local target = H.petTarget(c)
    if c.result or not target then break end
    if orders[i] == "Bear" then C.gainBlock(c, c.player, 4)
    elseif orders[i] == "Lynx" then C.applyStatus(c, target, "pain", 3, "bleed")
    elseif orders[i] == "Hawk" then C.applyStatus(c, target, "demoralized", 1) end
    if H.petPresent(c) then H.petAttack(c, "pack", min(2, c.player.res)) else P.strike(c, 6, "last") end
  end
end
local pack = P.spell("pack_echo", {
  id = "pack_hunt", name = "Pack Hunt", cost = 1,
  text = "Spend all Echoes.\nThe pack hits once per Echo.",
  spellRule = "First Attack after a Skill each turn adds a Wolf Echo.\nSpend all Echoes for one attack each, counting up to 2 Frenzy. Solo hits deal 6.\nThree distinct orders add a fourth hit.",
  canPlay = function(c) return echoes(c) > 0 end,
  castEffect = packHunt,
  preview = function(c)
    local pv = P.preview(echoes(c) .. "/3", ("Hits: %d"):format(packHits(c)))
    local seq = c.cls.orders or {}
    if #seq > 0 then pv.lines[#pv.lines + 1] = table.concat(seq, " · ") end
    if #seq == 3 then pv.lines[#pv.lines + 1] = "Next order replaces " .. seq[1] .. "." end
    return pv
  end,
})
pack.deckRule = "Bear adds 4 Absorb. Lynx adds 3 DoT. Hawk weakens for one turn. At three Echoes, new orders replace the oldest."
P.variant(pack, "serpent_sting", "Pack Signal", P.extra({ "packEcho" }, "+1 Echo."))
P.variant(pack, "disengage", "Circle the Prey", P.extra({ "packGuard" }, "+1 Absorb per Echo."))
for id, animal in pairs({ growl = "Bear", barbed_shot = "Lynx", counter_shot = "Hawk" }) do
  P.variant(pack, id, "Call the " .. animal, function(t)
    t.effects[#t.effects + 1] = { "packOrder", animal }
    if id == "counter_shot" then
      for i, effect in ipairs(t.effects) do
        if effect[1] == "pet" then t.effects[i] = { "res", effect[2] } end
      end
      t.text = t.text:gsub("Pet attacks twice%.", "+2 Frenzy."):gsub("Pet attacks%.", "+1 Frenzy.")
    end
    t.text = "+1 Echo.\n" .. t.text
  end)
end
Card.clearCache()
