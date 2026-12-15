-- Armes, Fureur et Protection. Seuls les identifiants et les compteurs sont
-- conservés dans le combat, jamais des références aux cartes ou aux ennemis.
local _, ns = ...
local C, Card, P = ns.Combat, ns.Card, ns.Paths
local min, max, floor = math.min, math.max, math.floor
local function hit(c, e, n, pierce)
  if e and not e.dead and not c.result then
    C.dealDamage(c, c.player, e, C.calcDamage(c, c.player, e, n), pierce)
  end
end
local function plus(t, fx, line)
  t.effects[#t.effects + 1] = fx
  local body, suffix = t.text:match("^(.-)(\nRetain%.)$")
  t.text = (body or t.text) .. "\n" .. line .. (suffix or "")
end

-- Armes. Les failles sont propres à la cible. Une même attaque améliorée
-- ou rejouée ne crée pas une deuxième faille.
local function current(c)
  local s = c.cls
  local e = s.focus and C.enemyByUid(c, s.focus)
  local opening = e and not e.dead and s.openings[e.uid]
  return opening and opening.count or 0, e
end

local arms = P.spell("final_measure", {
  id = "mortal_verdict", name = "Mortal Verdict", cost = 1,
  text = "Spend openings to pierce the last target.",
  spellRule = "Spend your last target's openings. Deal 6 per opening through Absorb.\nAt 2+, apply Sundered first. At 3, Execute works at any HP this turn.",
  canPlay = function(c) return current(c) > 0 end,
  castEffect = function(c)
    local n, e = current(c)
    c.cls.openings[e.uid] = nil
    if n >= 2 then C.applyStatus(c, e, "armor_broken", 2) end
    if n == 3 then c.cls.verdict = c.round end
    hit(c, e, 6 * n, true)
  end,
  preview = function(c)
    local n, e = current(c)
    local status = n > 0 and C.enemyName(e) .. "  ·  " .. n * 6 .. " base damage through Absorb."
      or "Play a targeted Attack to open a gap."
    return { value = n .. "/3", good = n > 0, lines = { status,
      c.cls.verdict == c.round and "Execute works at any HP this turn." or "Each different Attack opens one gap.",
      c.cls.holdGaps and "Next target change keeps all openings." or "Changing targets leaves one opening behind." } }
  end,
})
arms.text = "Legendary.\nDifferent Attacks open up to 3 gaps on one foe."
arms.intro = "Vary attacks on a single target.\nSpend openings to pierce its guard."
arms.deckRule = "Each distinct targeted Attack opens one gap. Switching targets leaves one gap on the old target."
arms.deckHooks = {
  onCombatStart = function(c) c.cls.openings = {} end,
  beforeCard = function(c, _, inst, ctx)
    local s, e = c.cls, ctx.target
    if ctx.copy or ctx.def.type ~= "attack" or not e or e.dead or ctx.def.target ~= "enemy" then return end
    if s.focus and s.focus ~= e.uid then
      local old = s.openings[s.focus]
      if old and not s.holdGaps then
        s.openings[s.focus] = { count = 1, seen = { [old.last] = true }, last = old.last }
      end
      s.holdGaps = nil
    end
    s.focus = e.uid
    local gaps = s.openings[e.uid] or { count = 0, seen = {} }
    local id = ctx.def.original or inst.id
    if not gaps.seen[id] and gaps.count < 3 then
      gaps.count = gaps.count + 1
      gaps.seen[id], gaps.last = true, id
    end
    s.openings[e.uid] = gaps
    if s.edge then
      local amount = s.edge
      s.edge = nil
      hit(c, e, amount, true)
    end
  end,
}
ns.Effects.keepGaps = function(c) c.cls.holdGaps = true end
ns.Effects.sharpen = function(c, ctx)
  if ctx.spent then c.cls.edge = (c.cls.edge or 0) + ctx.def.edge end
end
local baseExecute = C.CONDITIONS.execute
C.CONDITIONS.execute = function(c, ctx, t)
  return baseExecute(c, ctx, t) or (ctx and ctx.def and ctx.def.original == "execute"
    and t and not t.dead and c.cls.verdict == c.round) or false
end
P.variant(arms, "strike", "Measured Cut", function(t)
  plus(t, { "res", 1 }, "+1 Rage.")
end)
P.variant(arms, "defend", "Half Guard", function(t)
  plus(t, { "keepGaps" }, "Keep openings.")
end)
P.variant(arms, "bloodrage", "Sharpen Edge", function(t, n)
  t.payHp, t.spend, t.edge = nil, 2, ({ 7, 10, 10, 13 })[n + 1]
  t.effects = { { "draw", 1 }, { "sharpen" } }
  t.text = "Draw 1.\nSpend 2: next hit pierces for " .. t.edge .. "." .. (n >= 2 and "\nInnate." or "")
end)
P.variant(arms, "execute", "Closing Cut", function() end)

-- Fureur. La main d'une carte est déterminée à la création du deck de combat.
-- Une parade inverse le prochain côté sans faire avancer la série.
local function side(c, d)
  local hand = d.handSide
  if hand == "either" then return c.cls.lastHand or "R" end
  if c.cls.flipHand then return hand == "L" and "R" or "L" end
  return hand
end
local function tempo(c) return c.cls.tempo or 0 end
local fury = P.spell("red_tempo", {
  id = "blood_rush", name = "Blood Rush", cost = 0,
  text = "End the streak. Heal 3 per pair.",
  spellRule = "End the streak. Heal 3 per complete pair.\nAt 2+ pairs, the next Attack costs 1 less.",
  canPlay = function(c) return tempo(c) >= 2 end,
  castEffect = function(c)
    local pairs = floor(tempo(c) / 2)
    c.cls.tempo, c.cls.lastHand = 0, nil
    if pairs >= 2 then c.cls.rush = true end
    C.heal(c, c.player, 3 * pairs)
  end,
  preview = function(c)
    local n, s = tempo(c), c.cls
    local status = s.lastHand and (s.lastHand == "L" and "Last hand: left." or "Last hand: right.") or "Start with either side."
    return { value = n .. "/6", good = n >= 2, lines = { status,
      "Next finisher: +" .. 3 * n .. " damage. Blood Rush: heal " .. 3 * floor(n / 2) .. ".",
      s.flipHand and "Next sided Attack is reversed." or "Alternate left and right to keep the streak.",
      s.rush and "Next Attack costs 1 less." or "Two pairs earn a discount." } }
  end,
})
fury.text = "Legendary.\nAlternate hands. Repeat a side for a finisher."
fury.intro = "Alternate left and right attacks.\nCash in your streak for hits or HP."
fury.deckRule = "Alternate up to 6 hits. Each pair grants 3 Absorb. Repeat a side to finish for +3 damage per hit. Twin Impact always finishes."
fury.deckHooks = {
  beforeCard = function(c, _, inst, ctx)
    local d, s = ctx.def, c.cls
    if not d.handSide or ctx.copy then return end
    local h = side(c, d)
    if d.handSide ~= "either" then s.flipHand = nil end
    if h == s.lastHand then
      ctx.tempoBonus = 3 * tempo(c)
      s.lastHand, s.tempo = nil, 0
    else
      local previous = tempo(c)
      s.lastHand, s.tempo = h, min(6, previous + 1)
      if s.tempo > previous and s.tempo % 2 == 0 then C.gainBlock(c, c.player, 3) end
    end
  end,
  damage = function(c, _, v, dst, d)
    local ctx = c.cardCtx
    if d and ctx and ctx.def == d and ctx.tempoBonus and ctx.hits == 0 then return v + ctx.tempoBonus end
    return v
  end,
  cost = function(c, _, v, d)
    if c.cls.rush and d.type == "attack" then return max(0, v - 1) end
    return v
  end,
  onCardCommitted = function(c, _, inst, d)
    if d.type == "attack" then c.cls.rush = nil end
  end,
}
ns.Effects.flipHand = function(c) c.cls.flipHand = not c.cls.flipHand end
local function handed(h)
  return function(t) t.handSide = h end
end
local right = P.variant(fury, "strike", "Right Hook", handed("R"))
local left = ns.Util.copy(right)
left.id, left.name, left.artSource = "fury_left_strike", "Left Hook", "strike"
left.handSide = "L"
for _, key in ipairs(Card.UP_KEYS) do if left[key] then left[key].handSide = "L" end end
ns.Cards[left.id] = left
fury.alternates = { strike = left.id }
P.variant(fury, "defend", "Cross Guard", function(t)
  plus(t, { "flipHand" }, "Flip next hand.")
end)
P.variant(fury, "heroic_strike", "Twin Impact", handed("either"))
local sides = {
  rend = "L", overpower = "R", slam = "L", cleave = "R", mortal_strike = "R", execute = "L",
  colossus_smash = "R", pummel = "L", bladestorm = "L", raging_blow = "R", whirlwind = "L",
  victory_rush = "R", bloodthirst = "L", rampage = "R", onslaught = "L", revenge = "R",
  thunder_clap = "L", devastate = "R", shield_slam = "L", arms_gift = "L", fury_gift = "R",
}
for id, h in pairs(sides) do
  P.variant(fury, id, h .. " · " .. ns.Cards[id].name, handed(h))
end

-- Protection. Les contres sont armés jusqu'à la fin du round et exigent un
-- point effectivement absorbé. Une même frappe peut déclencher les deux gardes.
local wall = ns.Cards.immovable_object
local oldHit = wall.deckHooks.afterHit
wall.deckRule = "Absorbing damage triggers a prepared counter. Ring of Steel answers each attacker once. Unused counters expire next turn."
wall.deckHooks.afterHit = function(c, src, e, loss, absorbed)
  oldHit(c, src, e, loss, absorbed)
  if absorbed <= 0 or e.dead or c.result then return end
  local s, n = c.cls, 0
  if (s.counters or 0) > 0 then s.counters, n = s.counters - 1, 5 end
  if s.ring and not s.ring[e.uid] then s.ring[e.uid], n = true, n + 4 end
  if n > 0 then
    if s.doubleCounter then n, s.doubleCounter = n * 2, nil end
    hit(c, e, n)
  end
end
wall.deckHooks.onTurnStart = function(c)
  c.cls.counters, c.cls.ring, c.cls.doubleCounter = nil, nil, nil
end
ns.Effects.armCounter = function(c) c.cls.counters = (c.cls.counters or 0) + 1 end
ns.Effects.ringSteel = function(c) c.cls.ring = {} end
ns.Effects.lastCounter = function(c)
  ns.Effects.armCounter(c)
  if c.player.hp * 2 <= c.player.maxHp then c.cls.doubleCounter = true end
end
P.variant(wall, "strike", "Shield Jab", function(t) plus(t, { "armCounter" }, "Arm a counter.") end)
P.variant(wall, "whirlwind", "Ring of Steel", function(t) plus(t, { "ringSteel" }, "Counter each foe.") end)
P.variant(wall, "execute", "Last Reversal", function(t, n)
  local absorb = ({ 8, 11, 12, 15 })[n + 1]
  if n == 0 then t.target, t.type = nil, "skill" end
  t.effects = { { "absorb", absorb }, { "lastCounter" } }
  t.text = "Gain " .. absorb .. " Absorb.\nCounter twice as hard at low HP." .. (n >= 2 and "\nRetain." or "")
end)
local breaker = ns.Cards.shield_breaker
local oldPreview = breaker.preview
breaker.preview = function(c)
  local pv = oldPreview(c)
  local s, remain = c.cls, max(0, c.player.block - 15)
  local n = s.counters or 0
  pv.lines[#pv.lines + 1] = ("Armed counters: %d. Each deals 5."):format(n)
  if s.ring then pv.lines[#pv.lines + 1] = "Ring of Steel: 4 damage per attacker." end
  if s.doubleCounter then pv.lines[#pv.lines + 1] = "Next counter deals double damage." end
  if n > 0 or s.ring then
    local copy = C.clone(c)
    copy.player.block = remain
    if not c.result and c.phase == "player" then
      C.endPlayerTurn(copy)
      if not copy.result then C.enemyPhase(copy) end
    end
    local covered = n - (copy.cls.counters or 0)
    for _ in pairs(copy.cls.ring or {}) do covered = covered + 1 end
    pv.lines[#pv.lines + 1] = "Covered after spending: " .. covered .. " before your hit."
  end
  return pv
end
Card.clearCache()
