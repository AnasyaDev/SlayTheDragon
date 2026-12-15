-- Les deux faces sont déterministes. Une action copiée ne retourne pas la pièce
-- et ne peut pas inscrire de seconde attaque pour le tour suivant.
local _, ns = ...
local C, P, L = ns.Combat, ns.Paths, ns.Language
local function live(c, t)
  if t and not t.dead then return t end
  for _, e in ipairs(c.enemies) do if not e.dead then return e end end
end

-- Combat. Résoudre le côté affiché après le coup de grâce, avant le retournement.
L.keyword("coinOpen", { name = "Reverse", pattern = "^Reverse%.$", text = "as the first card, trigger the opposite face." })
L.keyword("sealPoison", { name = "Seal", pattern = "^Seal 3 DoT%.$", text = "protect 3 DoT from Venom Burst this turn." })
L.trigger("Tails")
local HIT = 6
local function payout(c, tails, t)
  if tails then C.applyStatus(c, c.player, "parry", 1)
  else P.strike(c, HIT, live(c, t)) end
end
local coin = P.spell("loaded_coin", {
  id = "double_down", name = "Double Down", cost = 0, target = "enemy",
  text = "Spend 2 Combo for both faces.\nLock the coin this turn.",
  spellRule = "Spend 2 Combo. Deal 6 and gain 1 Parry.\nLock the current face until next turn.",
  canPlay = function(c) return c.player.res >= 2 end,
  castEffect = function(c, ctx)
    C.spendRes(c, 2)
    c.cls.coinLock = c.round
    payout(c, true)
    payout(c, false, ctx.target)
  end,
  preview = function(c)
    local f = c.cls
    local lock = f.coinLock == c.round and "Locked this turn." or f.palm and "Next flip prevented." or "Next Attack flips the coin."
    return { value = f.tails and "Tails" or "Heads", good = c.player.res >= 2, lines = {
      f.tails and "Tails: finishers grant 1 Parry." or "Heads: finishers hit for 6 more.", lock } }
  end,
})
coin.text = "Legendary.\nAttacks flip the coin.\nFinishers trigger its face."
coin.deckRule = "Heads deals 6 extra damage. Tails grants 1 Parry. Skills keep the current face."
coin.intro = "Flip the coin with Attacks.\nCash in its face with a finisher."
coin.deckHooks.onCardPlayed = function(c, src, inst, ctx)
  if ctx.copy then return end
  local f = c.cls
  if (ctx.surge or 0) > 0 then payout(c, f.tails, ctx.target) end
  if ctx.def.type ~= "attack" then return end
  if ctx.def.original == "backstab" and c.turn.played == 1 then payout(c, not f.tails, ctx.target) end
  if f.palm then f.palm = nil
  elseif f.coinLock ~= c.round then f.tails = not f.tails end
end
ns.Effects.palmCoin = function(c) c.cls.palm = true end
ns.Effects.crookedCombo = function(c)
  if c.cls.tails then C.gainRes(c, 1, "card") end
end
P.variant(coin, "sinister_strike", "Crooked Cut", P.extra({ "crookedCombo" }, "Tails: +1 Combo."))
P.variant(coin, "feint", "Palm the Coin", P.extra({ "palmCoin" }, "Skip the next flip."))
P.variant(coin, "backstab", "Double Cross", function(t)
  t.text = t.text:gsub("Deal (%d+)%.", "Deal %1.\nReverse.", 1)
end)
P.variant(coin, "eviscerate", "Cash Out", function(t)
  t.text = t.text:gsub("per Combo%.", "per Combo.\nSurge: cash in the coin.")
end)
P.variant(coin, "riposte", "Dealer's Guard", P.extra({ "palmCoin" }, "Skip this flip."))

-- Finesse. L'ombre ne garde que des nombres. Les modificateurs de coups sont
-- relus à l'impact, les conditions d'ouverture sont évaluées à l'inscription.
local function release(c, target)
  local f = c.cls
  local enemy = live(c, target or C.enemyByUid(c, f.echoTarget))
  local n = f.echoDamage
  f.echoDamage, f.echoTarget = nil, nil
  if target then C.applyStatus(c, c.player, "parry", 1) end
  if enemy and n then P.strike(c, n, enemy) end
end
local shade = P.spell("shadow_behind", {
  id = "shadow_recall", name = "Shadow Recall", cost = 0, target = "enemy",
  text = "Strike now with the waiting shadow.",
  spellRule = "Send the shadow to an enemy now and gain 1 Parry.\nWaiting until next turn also grants Stealth.",
  canPlay = function(c) return c.cls.echoDamage ~= nil end,
  castEffect = function(c, ctx) release(c, ctx.target) end,
  preview = function(c)
    local f = c.cls
    if not f.echoDamage then return { value = "-", good = false, lines = {
      f.echoRound == c.round and "Shadow already used." or "Open with a Stealth Attack." } } end
    local e = live(c, C.enemyByUid(c, f.echoTarget))
    return P.preview(f.echoDamage, "Next turn: " .. f.echoDamage .. " to " .. (e and C.enemyName(e) or "a foe") .. " and regain Stealth.")
  end,
})
shade.text = "Legendary.\nFirst Stealth Attack per turn repeats next turn."
shade.deckRule = "The shadow repeats base damage without gaining Combo. Recall it for 1 Parry or wait to regain Stealth."
shade.intro = "Leave a shadow with a hidden Attack.\nRecall it now or wait for Stealth."
shade.deckHooks.beforeCard = function(c, src, inst, ctx)
  if ctx.copy or ctx.def.type ~= "attack" or c.cls.echoRound == c.round or not C.test(c, ctx, "stealth", ctx.target) then return end
  local base, per = 0, 0
  for _, e in ipairs(ctx.def.effects) do
    if (e[1] == "damage" or e[1] == "randomHits") and (not e.cond or C.test(c, ctx, e.cond, ctx.target)) then
      local count = e.times or 1
      if e.per and e.per[2] == "surge" then
        base, per = base + e[2] * count, per + e.per[1] * count
      else base = base + C.amount(c, ctx, e, e[2], ctx.target) * count end
    end
  end
  ctx.echoBase, ctx.echoPer = base, per
end
shade.deckHooks.onSurge = function(c, src, n, ctx)
  if ctx.echoBase then ctx.echoBase = ctx.echoBase + ctx.echoPer * n end
end
shade.deckHooks.onCardPlayed = function(c, src, inst, ctx)
  if not ctx.echoBase or ctx.echoBase <= 0 then return end
  local enemy = live(c, ctx.target)
  if not enemy then return end
  local f = c.cls
  f.echoRound, f.echoDamage, f.echoTarget = c.round, ctx.echoBase, enemy.uid
end
shade.deckHooks.onTurnStart = function(c)
  if c.cls.echoDamage and c.cls.echoRound ~= c.round then
    release(c)
    if not c.result then C.applyStatus(c, c.player, "stealth", 1) end
  end
end
ns.Effects.shadowCut = function(c, ctx)
  if c.cls.echoDamage then c.cls.echoTarget = ctx.target.uid
  elseif not ctx.echoBase then C.applyStatus(c, c.player, "stealth", 1) end
end
ns.Effects.fadeAway = function(c)
  if c.cls.echoDamage then C.applyStatus(c, c.player, "stealth", 1) end
end
P.variant(shade, "sinister_strike", "Shadow Cut", P.extra({ "shadowCut" }, "Aim the shadow or hide."))
P.variant(shade, "feint", "Fade", P.extra({ "fadeAway" }, "Hide if a shadow waits."))
P.variant(shade, "eviscerate", "Afterimage", function(t)
  t.text = t.text:gsub("per Combo%.", "per Combo.\nSurge: shadow counts spent Combo.")
end)
P.variant(shade, "pistol_shot", "Shadow Pistol", P.extra({ "shadowCut" }, "Aim the shadow or hide."))

-- Assassinat. La propagation d'une mort reste celle de l'histoire. Protéger
-- des points ne les retire que de la quantité disponible pour Venom Burst.
local whisper = ns.Cards.last_whisper
whisper.deckRule = "Toxic Dart moves DoT. Deep Injection protects 3 DoT against Venom Burst this turn."
ns.Effects.movePoison = function(c, ctx)
  local target, source = ctx.target
  if target.dead then return end
  for _, e in ipairs(c.enemies) do
    if not e.dead and e ~= target and (e.st.pain or 0) > (source and source.st.pain or 0) then source = e end
  end
  if not source then return end
  local n = math.min(3, source.st.pain)
  C.applyStatus(c, source, "pain", -n)
  C.applyStatus(c, target, "pain", n, "poison")
end
ns.Effects.protectPoison = function(c, ctx) ctx.target.protectRound = c.round end
ns.Effects.armContagion = function(c, ctx, e) c.cls.contagion = e[2] end
whisper.deckHooks.onStatusApplied = function(c, src, unit, id, n)
  local limit = c.cls.contagion
  if not limit or unit.side ~= "enemy" or id ~= "pain" or n <= 0 then return end
  c.cls.contagion = nil
  for _, e in ipairs(c.enemies) do
    if not e.dead and e ~= unit then C.applyStatus(c, e, "pain", math.min(n, limit), "poison") end
  end
end
P.variant(whisper, "pistol_shot", "Toxic Dart", function(t)
  table.insert(t.effects, 1, { "movePoison" })
  t.text = "Move up to 3 DoT here.\n" .. t.text
end)
P.variant(whisper, "ambush", "Deep Injection", function(t)
  table.insert(t.effects, 1, { "protectPoison" })
  t.text = t.text:gsub("Deal (%d+)%.", "Deal %1.\nSeal 3 DoT.", 1)
end)
P.variant(whisper, "blade_flurry", "Toxic Cloud", function(t, n, d, v)
  local cap = ({ 3, 5, 5, 7 })[n + 1]
  v.type, v.power, t.hooks = "skill", nil, nil
  t.effects = { { "armContagion", cap } }
  t.text = ("Spread the next DoT to all other foes, up to %d."):format(cap)
end)
