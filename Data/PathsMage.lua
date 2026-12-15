-- Voies du Mage. Aucun état de tour sur les fiches de carte, y compris les
-- copies éphémères et l'instant enregistré par Alter Time.
local _, ns = ...
local C, P, F, Cards = ns.Combat, ns.Paths, ns.Effects, ns.Cards
local min, max = math.min, math.max

-- Feu. Compter le jeu de la carte, jamais la résolution différée ou une copie.
local function heat(c) return c.cls.heat or 0 end
local fire = P.spell("phoenix_crown", {
  id = "phoenix_dive", name = "Phoenix Dive", cost = 1, school = "fire", target = "enemy",
  text = "Spend Heat. Deal 6 per point.\nAt 2+, hit all.",
  spellRule = "Spend all Heat for 6 damage per point. At 2 or more, hit all foes.\nAt 3, your next Fire Cast is instant and gives a free instant copy this turn.",
  canPlay = function(c) return heat(c) > 0 end,
  castEffect = function(c, ctx)
    local n = heat(c)
    c.cls.heat, c.cls.lastFire = nil, nil
    if n == 3 then c.cls.rekindle = true end
    P.strike(c, n * 6, n >= 2 and "all" or ctx.target)
  end,
  preview = function(c)
    local n = heat(c)
    local lines = { n == 0 and "Play a Fire card first." or
      ("%d base damage %s."):format(6 * n, n >= 2 and "to all enemies" or "to one enemy") }
    if c.cls.lastFire then lines[#lines + 1] = "Last Fire card: " .. Cards[c.cls.lastFire].name end
    if c.cls.rekindle then lines[#lines + 1] = "Next Fire Cast is instant and creates a free copy." end
    if c.cls.echoUid then lines[#lines + 1] = "Play the free copy before the turn ends." end
    return { value = n .. "/3", good = n > 0, lines = lines }
  end,
})
fire.text = "Legendary.\nDifferent Fire cards build Heat.\nLose 1 on idle turns."
fire.intro = "Alternate Fire cards to build Heat.\nAt three, earn an instant copy."
fire.deckRule = "Each Fire card different from the last adds 1 Heat, up to 3. Lose 1 after a turn without Fire."
local fh = fire.deckHooks
fh.onCardCommitted = function(c, _, inst, d)
  local s = c.cls
  if d.school ~= "fire" or inst.uid == s.echoUid then return end
  if s.lastFire ~= d.id then s.heat = min(3, heat(c) + 1) end
  s.lastFire, s.fireRound = d.id, c.round
end
fh.instantCast = function(c, _, v, d, inst, commit)
  local s = c.cls
  if inst.uid == s.echoUid then return true end
  if not s.rekindle or d.school ~= "fire" then return v end
  if commit then s.rekindle, s.diveUid = nil, inst.uid end
  return true
end
fh.cost = function(c, _, v, d, inst)
  if inst and inst.uid == c.cls.echoUid then return 0 end
  return v
end
fh.afterCast = function(c, _, inst)
  local s = c.cls
  if inst.uid == s.echoUid then
    C.removeCard(c, inst, "echo", "vanish")
    s.echoUid = nil
  elseif inst.uid == s.diveUid then
    s.diveUid = nil
    local copy = C.addCard(c, inst.id, "hand", { up = inst.up })
    s.echoUid = copy.uid
  end
end
fh.onTurnEnd = function(c)
  local s = c.cls
  if s.fireRound ~= c.round and s.wardRound ~= c.round then s.heat = max(0, heat(c) - 1) end
  if s.echoUid then
    for _, pile in ipairs({ c.hand, c.draw, c.discard }) do
      for _, inst in ipairs(pile) do
        if inst.uid == s.echoUid then C.removeCard(c, inst, "echo", "vanish") break end
      end
    end
    s.echoUid = nil
  end
end
F.flameWard = function(c) c.cls.wardRound = c.round + 1 end
P.variant(fire, "mana_shield", "Cauterizing Ward", function(t, _, d)
  t.effects[2] = { "flameWard" }
  t.text = "Gain " .. d.effects[1][2] .. " Absorb.\nKeep Heat next turn." .. (d.retain and "\nRetain." or "")
end, "fire")
P.variant(fire, "frostbolt", "Kindling", function(t, _, d)
  t.effects[2] = { "apply", "instant", 1, self = true }
  t.text = "Deal " .. d.effects[1][2] .. ".\nGain Instant 1"
end, "fire")
P.variant(fire, "arcane_blast", "Flashpoint", P.extra({ "apply", "pain", 2, icon = "burn" }, "Apply DoT 2"), "fire")
P.variant(fire, "ice_lance", "Ember Lance", function(t, n)
  local hit = ({ 5, 8, 10, 12 })[n + 1]
  t.effects = { { "damage", hit }, { "apply", "pain", 2, icon = "burn" } }
  t.text = ("Deal %d.\nApply DoT 2"):format(hit)
end, "fire")

-- Arcanes. Le remboursement arrive après la remise du mana et des éventuelles
-- incantations, même si les cartes du tour gratuit ne coûtent rien.
local function repay(c, n)
  local s = c.cls
  local amount = min(n, s.debt or 0)
  if amount > 0 then
    s.debt = s.debt - amount
    C.fire(c, "onRepay", amount)
  end
  return amount
end
local function remember(c, ctx)
  if ctx.copy or c.cls.altered then return end
  local p = c.player
  c.cls.altered = true
  c.cls.moment = { hp = p.hp, block = p.block, mana = p.mana }
end
Cards.alter_time = {
  id = "alter_time", name = "Alter Time", class = "mage", path = "arcane", school = "arcane",
  type = "skill", rarity = "rare", level = 1, cost = 0, token = true, variant = true, noReward = true, noUpgrade = true,
  retain = true, vanish = true, effects = { { "fn", remember } },
  text = "Restore HP, Absorb and mana next turn.\nRetain.",
}
local function forecast(c)
  local p, s = c.player, c.cls
  local n = s.moment and s.moment.mana or C.modify(c, "maxMana", C.BASE_MANA)
  local debt = s.debt or 0
  local lines = { ("Debt: %d. Next turn: %d mana before bonuses."):format(debt, max(1, n - debt)) }
  if not s.altered then lines[#lines + 1] = "First loan gives Alter Time. Save HP, Absorb and mana once." end
  if s.moment then
    lines[#lines + 1] = ("Next turn: restore %d HP and %d Absorb if alive."):format(s.moment.hp, s.moment.block)
  end
  if debt == 0 and s.legendRound ~= c.round then
    lines[#lines + 1] = ("After borrowing: %d mana now, %d next turn."):format(p.mana + 2, max(1, n - 2))
  end
  return { nextMana = max(1, n - debt), value = debt > 0 and ("-" .. debt) or "+2", good = debt == 0, lines = lines }
end
local arcane = P.spell("borrowed_hour", {
  id = "borrow_time", name = "Borrow Time", cost = 0, school = "arcane",
  text = "+2 mana.\nPay it back next turn.",
  spellRule = "Gain 2 mana. Repay next turn, keeping at least 1 mana. Unpaid debt carries over.\nThe first loan grants Alter Time. Debt still applies.",
  canPlay = function(c) return (c.cls.debt or 0) == 0 end,
  castEffect = function(c, ctx)
    c.cls.debt = 2
    F.mana(c, ctx, { "mana", 2 })
    if not c.cls.loan then
      c.cls.loan = true
      C.addCard(c, "alter_time", "hand")
    end
    C.fire(c, "onBorrow", 2)
  end,
  preview = forecast,
})
arcane.text = "Legendary.\nBorrow 2 mana.\nFirst loan gives Alter Time."
arcane.deckRule = "Alter Time restores saved HP, Absorb and mana next turn if you survive. Chrono Bolt repays 1 debt."
arcane.intro = "Borrow two mana from the next turn.\nRewind once with Alter Time."
local ah = arcane.deckHooks
ah.onTurnStart = function(c)
  local p, s = c.player, c.cls
  local snap = s.moment
  if snap and not c.result and not p.dead then
    s.moment = nil
    p.hp, p.block, p.mana = min(snap.hp, p.maxHp), snap.block, max(1, snap.mana)
  end
  local n = repay(c, max(0, p.mana - 1))
  if n > 0 then F.mana(c, {}, { "mana", -n }) end
  if s.temporal then C.gainBlock(c, p, s.temporal) s.temporal = nil end
end
ah.cost = function(c, _, v, d)
  if d.id == "arcane_arcane_blast" then return v + math.floor(c.player.res / 2) end
  return v
end
ah.onCardCommitted = function(c, _, inst, d)
  if d.id == "arcane_fireball" then
    c.cls.comet = c.player.mana + C.cost(c, inst) >= 4
  end
end
F.repayDebt = function(c) repay(c, 1) end
F.temporal = function(c, ctx, e) c.cls.temporal = (c.cls.temporal or 0) + e[2] end
F.timeBarrage = function(c, ctx)
  if ctx.copy or c.cls.barrageRound == c.round then return end
  c.cls.barrageRound = c.round
  C.addCard(c, "time_barrage", "hand", { up = ctx.card.up })
end
F.comet = function(c, ctx, e)
  F.damage(c, ctx, { "damage", e[2], times = c.cls.comet and 3 or 2 })
end
local barrage = ns.Util.copyMap(Cards.arcane_barrage)
barrage.id, barrage.token, barrage.noReward, barrage.artSource = "time_barrage", true, true, "arcane_barrage"
barrage.vanish, barrage.variant = true, true
Cards.time_barrage = barrage
P.variant(arcane, "frostbolt", "Chrono Bolt", function(t, _, d)
  local hit = d.effects[1][2]
  t.effects = { { "damage", hit }, { "repayDebt" }, { "res", 1 } }
  t.text = ("Deal %d.\nRepay 1 debt.\n+1 Charge."):format(hit)
end, "arcane")
P.variant(arcane, "mana_shield", "Temporal Shield", function(t, _, d)
  local amount = d.effects[1][2]
  t.effects[2] = { "temporal", 3 }
  t.text = ("Gain %d Absorb.\nGain 3 Absorb next turn."):format(amount) .. (d.retain and "\nRetain." or "")
end, "arcane")
P.variant(arcane, "arcane_blast", "Arcane Blast", function(t, _, d)
  local hit = d.effects[1][2]
  t.effects = { { "damage", hit, per = { 4, "res" } }, { "res", 1 }, { "timeBarrage" } }
  t.text = ("Deal %d + 4 per Charge.\n+1 Charge.\nAdd Barrage."):format(hit)
end, "arcane")
P.variant(arcane, "fireball", "Arcane Comet", function(t, n, _, v)
  local hit = ({ 8, 10, 12, 14 })[n + 1]
  v.cast, t.cost = nil, 3
  t.effects = { { "comet", hit } }
  t.text = ("Deal %d twice.\nAt 4+ mana, hit once more."):format(hit)
end, "arcane")
P.variant(arcane, "flamestrike", "Arcane Storm", function(t, _, d)
  t.effects[2] = { "res", 2 }
  t.text = ("Cast.\nDeal %d to all.\n+2 Charges."):format(d.effects[1][2])
end, "arcane")

-- Givre. Un seul sceau en jeu. La durée protégée ne saute qu'une décroissance.
local frost = Cards.eternal_winter
frost.deckRule = "Permafrost protects one enemy's Demoralized duration from decay and Ice Fracture until next turn."
frost.deckHooks.onRoundEnd = function(c)
  local t = c.cls.permafrost and C.enemyByUid(c, c.cls.permafrost)
  if t and not t.dead and t.st.demoralized then t.fresh.demoralized = true end
  c.cls.permafrost = nil
end
F.permafrost = function(c, ctx) c.cls.permafrost = ctx.target.uid end
P.variant(frost, "mana_shield", "Permafrost", function(t, _, d, v)
  v.target = "enemy"
  t.effects[2] = { "permafrost" }
  t.text = ("Gain %d Absorb.\nPreserve frost."):format(d.effects[1][2]) .. (d.retain and "\nRetain." or "")
end, "frost")
P.variant(frost, "arcane_missiles", "Ice Shards", function(t, _, d)
  local hit = d.effects[1][2]
  t.effects = { { "damage", hit, times = 3 }, { "damage", hit, cond = "frozen" }, d.effects[2] }
  t.text = ("Deal %d three times.\nFrozen: deal %d more.\n+%d Charge."):format(hit, hit, d.effects[2][2])
end, "frost")
P.variant(frost, "flamestrike", "Whiteout", function(t, n, d)
  local turns = n >= 2 and 2 or 1
  t.effects[2] = { "apply", "demoralized", turns, all = true }
  t.text = ("Cast.\nDeal %d to all.\nApply Demoralized %d ⌛ to all"):format(d.effects[1][2], turns)
end, "frost")
ns.Card.clearCache()
