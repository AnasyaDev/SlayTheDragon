-- Spécialisations du Prêtre. Les liens ne conservent que l'uid de la cible.
-- L'ordre des vers et la dette de dégâts sont des données de combat simples.
local _, ns = ...
local C, P = ns.Combat, ns.Paths
local min, max, floor = math.min, math.max, math.floor
local function linked(c)
  local link = c.cls.thread
  if link then
    local e = C.enemyByUid(c, link)
    if e and not e.dead then return e end
  end
end
local function reserve(c) return c.cls.penance or 0 end
local thread = P.spell("golden_thread", {
  id = "absolution", name = "Absolution", cost = 0, school = "holy",
  text = "Discharge Penance or turn it into Absorb.",
  spellRule = "Spend Penance for 2 damage each to the linked foe. At 5+, hit all enemies. With Atonement, heal for half the linked foe's HP lost.\nWithout a link, gain Absorb instead. That shield cannot generate Penance.",
  canPlay = function(c) return reserve(c) > 0 end,
  castEffect = function(c)
    local f, e, n = c.cls, linked(c), reserve(c)
    f.penance = 0
    if e then
      local hp = e.hp
      P.strike(c, 2 * n, n >= 5 and "all" or e)
      local heal = floor((hp - max(0, e.hp)) / 2)
      if not c.result and heal > 0 and C.status(c.player, "atonement") > 0 then C.heal(c, c.player, heal) end
    else
      local b = c.player.block
      C.gainBlock(c, c.player, n)
      f.spentShield = (f.spentShield or 0) + max(0, c.player.block - b)
    end
  end,
  preview = function(c)
    local e, n = linked(c), reserve(c)
    return { value = n .. "/12", good = n > 0, lines = {
      e and ("Linked to " .. C.enemyName(e) .. ". Deal " .. (2 * n) .. (n >= 5 and " to all." or ".")) or ("No link. Gain " .. n .. " Absorb."),
      "Each blocked hit grants its absorbed damage plus 2 Penance." } }
  end,
})
thread.text = "Legendary.\nBlocked hits store up to 12 Penance.\nLink a foe to spend it."
thread.deckRule = "Your first targeted Attack links a foe. Blocked hits grant Penance equal to the absorbed damage plus 2, up to 12. Keep Penance if the link breaks."
thread.intro = "Link a foe, then block incoming hits.\nTurn the damage into Penance."
thread.deckHooks.beforeCard = function(c, _, inst, ctx)
  if not linked(c) and ctx.def.type == "attack" and ctx.target and ctx.target.side == "enemy" then c.cls.thread = ctx.target.uid end
end
thread.deckHooks.afterHit = function(c, src, enemy, loss, absorbed)
  local f = c.cls
  local excluded = min(f.spentShield or 0, absorbed)
  f.spentShield = (f.spentShield or 0) - excluded
  if absorbed > excluded then f.penance = min(12, reserve(c) + absorbed - excluded + 2) end
end
thread.deckHooks.blockKeep = function(c, src, v)
  return max(v, c.cls.woven or 0)
end
thread.deckHooks.onTurnStart = function(c)
  c.cls.woven = nil
  c.cls.spentShield = min(c.player.block, c.cls.spentShield or 0)
end
ns.Effects.bindThread = function(c, ctx) c.cls.thread = ctx.target.uid end
ns.Effects.weaveWard = function(c, ctx, e) c.cls.woven = (c.cls.woven or 0) + e[2] end
P.variant(thread, "smite", "Sentence", P.extra({ "bindThread" }, "Link this foe."))
P.variant(thread, "sw_pain", "Binding Word", function(t)
  table.insert(t.effects, { "bindThread" })
  table.insert(t.effects, { "absorb", 5 })
  t.text = "Link this foe.\nGain 5 Absorb.\n" .. t.text
end, "holy")
P.variant(thread, "inner_fire", "Woven Ward", function(t, n)
  local keep = n >= 2 and 4 or 3
  t.effects[#t.effects + 1] = { "weaveWard", keep }
  t.text = t.text .. "\nKeep " .. keep .. " Absorb."
end)
P.variant(thread, "pw_shield", "Sanctuary", function(t, n)
  if n == 3 then
    t.effects[2] = { "apply", "atonement", 2, self = true }
    t.text = t.text:gsub("Atonement 1", "Atonement 2")
  else
    table.insert(t.effects, { "apply", "atonement", 1, self = true })
    t.text = t.text:gsub("Cooldown", "Gain Atonement 1 ⌛\nCooldown")
  end
end)
P.variant(thread, "mind_blast", "Reckoning", P.extra({ "bindThread" }, "Link this foe."), "holy")

-- Sacré. Une répétition n'écrase pas le dernier vers. Une attaque portant
-- Regen inscrit d'abord son coup puis son application de Regen.
local function verse(c, key)
  local f = c.cls
  local s = f.verses or ""
  if not s:find(key, 1, true) then f.verses = s .. key end
end
local function miracle(c)
  local verses = c.cls.verses or ""
  local last = verses:sub(-1)
  if last == "H" then return last, 4 * #verses, "Heal " .. 4 * #verses end
  if last == "R" then return last, 7 * #verses, "Next turn: " .. 7 * #verses .. " Absorb" end
  if last == "A" then return last, 8 * #verses, "Deal " .. 8 * #verses .. " to all" end
  return "", 0, "No verses"
end
local book = P.spell("unanswered_prayer", {
  id = "amen", name = "Amen", cost = 0, school = "holy",
  text = "Spend all verses.\nThe last one decides the miracle.",
  spellRule = "Per verse, the last verse grants one effect.\nHeal: heal 4. Regen: 7 Absorb next turn. Holy Attack: deal 8 to all.\nAt 2 or more verses, gain 1 mana.",
  canPlay = function(c) return (c.cls.verses or "") ~= "" end,
  castEffect = function(c)
    local last, n = miracle(c)
    if #c.cls.verses >= 2 then ns.Effects.mana(c, {}, { "mana", 1 }) end
    c.cls.verses = ""
    if last == "H" then C.heal(c, c.player, n)
    elseif last == "R" then c.cls.prayerBlock = n
    else P.strike(c, n, "all") end
  end,
  preview = function(c)
    local _, n, line = miracle(c)
    local names = {}
    local labels = { A = "Attack", H = "Heal", R = "Regen" }
    for k in (c.cls.verses or ""):gmatch(".") do names[#names + 1] = labels[k] end
    return { value = #names .. "/3", good = n > 0, lines = {
      #names > 0 and table.concat(names, " > ") or "Use a Holy Attack, a direct heal or Regen.",
      line .. (#names >= 2 and ". +1 mana." or "."), c.cls.prayerBlock and ("Next turn: +" .. c.cls.prayerBlock .. " Absorb.") or nil } }
  end,
})
book.text = "Legendary.\nHeal, Regen and Holy Attacks each add a unique verse."
book.deckRule = "Collect up to three verses in any order. Your last new verse determines the miracle. Spend two or more for 1 mana."
book.intro = "Write three verses in any order.\nThe last verse decides the miracle."
book.deckHooks.beforeCard = function(c, src, inst, ctx)
  if ctx.def.school == "holy" and ctx.def.type == "attack" then verse(c, "A") end
end
book.deckHooks.onHeal = function(c)
  local ctx = c.cardCtx
  if not ctx or ctx.spell or ctx.potion then return end
  for _, e in ipairs(ctx.def.effects) do
    if e[1] == "heal" then verse(c, "H") return end
  end
end
book.deckHooks.onStatusApplied = function(c, src, unit, id, n)
  if unit == c.player and id == "regen" and n > 0 then verse(c, "R") end
end
book.deckHooks.onTurnStart = function(c)
  if not c.cls.prayerBlock then return end
  C.gainBlock(c, c.player, c.cls.prayerBlock)
  c.cls.prayerBlock = nil
end
P.variant(book, "inner_fire", "First Verse", function(t, n)
  local regen = n >= 2 and 2 or 1
  t.effects[#t.effects + 1] = { "apply", "regen", regen, self = true }
  t.text = t.text .. "\nGain Regen " .. regen
end)
P.variant(book, "pw_shield", "Benediction", function(t, n)
  table.insert(t.effects, 1, { "heal", 3 })
  t.text = "Heal 3.\n" .. t.text
end)
P.variant(book, "sw_pain", "Candlelight", function(t, n, d, v)
  v.type = "attack"
  local hit = 4 + n
  table.insert(t.effects, 1, { "damage", hit })
  t.text = "Deal " .. hit .. ".\n" .. t.text
end, "holy")
P.variant(book, "smite", "Choir of Light", P.extra({ "absorb", 4 }, "Gain 4 Absorb."))
P.variant(book, "renew", "Parting Hymn", function(t)
  table.insert(t.effects, 1, { "heal", 2 })
  t.text = "Heal 2.\n" .. t.text
end)

-- Ombre. Les deux variantes permanentes existantes restent celles du deck.
-- Pour les autres sorts sacrés, seule la face des cartes en main change.
-- Aucun changement d'identité de l'instance ou de ses paliers.
local madness = ns.Cards.surrender_to_madness
local hooks, back = madness.deckHooks, {}
local faces = { path = "void", class = "priest", transforms = {} }
madness.faces = faces.transforms
madness.deckRule = "At 5 Insanity, Holy spells turn. Each grants 2 Insanity and costs 1 more HP than the last this turn. Drop below 5 to leave. Enter once per turn."
local function face(id, name, change)
  local v = P.variant(faces, id, name, change or function() end, "shadow")
  v.artSource, v.voidFace = id, true
  back[v.id] = id
  ns.Cards[id].facePath = madness.id
  ns.Cards[id].faceHint = "At 5 Insanity: " .. name .. "."
  v.faceHint = "Gain 2 Insanity at an increasing HP cost."
end
ns.Effects.voidVeil = function(c, ctx, e)
  c.cls.veil = (c.cls.veil or 0) + e[2]
end
ns.Effects.voidLeech = function(c, ctx, e)
  c.cls.leech = (c.cls.leech or 0) + e[2]
end
ns.Effects.voidEcho = function(c, ctx, e)
  for _, enemy in ipairs(C.aliveEnemies(c)) do
    if not c.result and C.status(enemy, "pain") > 0 then
      local dest = ctx.target
      ctx.target = enemy
      ns.Effects.damage(c, ctx, { "damage", e[2] })
      ctx.target = dest
    end
  end
end
face("pw_shield", "Black Veil", function(t, n, d)
  local block, delay = n > 0 and 5 or 4, d.effects[1][2]
  t.effects[1] = { "absorb", block }
  table.insert(t.effects, { "voidVeil", delay })
  t.text = t.text:gsub("Gain %d+ Absorb%.", "Gain " .. block .. " Absorb.\nDelay " .. delay .. " HP.")
end)
face("flash_heal", "Vampiric Embrace", function(t, n, d)
  local amount = d.effects[1][2] + 3
  t.effects[1] = { "voidLeech", amount }
  t.text = t.text:gsub("Heal %d+%.", "Leech up to " .. amount .. " HP.")
end)
face("holy_nova", "Void Echo", function(t, n, d)
  local amount = d.effects[1][2] + 7
  t.effects = { { "voidEcho", amount } }
  t.text = "Deal " .. amount .. " to foes with DoT."
  if n == 3 then table.insert(t.effects, { "draw", 1 }); t.text = t.text .. "\nDraw 1." end
end)
for id, name in pairs({
  angelic_feather = "Raven Feather", chastise = "Dark Verdict", empyreal_blaze = "Abyssal Blaze",
  evangelism = "Heresy", greater_heal = "Void Mending", halo = "Black Halo", holy_fire = "Pale Flame",
  luminous_barrier = "Shroud of Night", pain_suppression = "Pain Suppression", penance = "Torment",
  radiance = "Dark Radiance", renew = "Haunted Renewal", solace = "Hollow Solace",
}) do face(id, name) end
-- Les pouvoirs changent en main. Une fois posés, ils gardent les effets
-- de la face jouée, y compris si le Prêtre sort ensuite du Vide.
local function shadowBonus(t, n, d, kind)
  local value = n > 0 and 3 or 2
  local shield = kind == "shield"
  t.text = "Power.\nShadow: " .. (shield and ("gain " .. value .. " Absorb.") or ("heal " .. value .. "."))
  if d.innate then t.text = t.text .. "\nInnate." end
  t.hooks = { onCardPlayed = function(c, src, inst, ctx)
    if ctx.def.school ~= "shadow" or ctx.copy then return end
    if shield then C.gainBlock(c, c.player, value) else C.heal(c, c.player, value) end
  end }
end
face("rapture", "Night Shroud", function(t, n, d) shadowBonus(t, n, d, "shield") end)
face("spirit_of_redemption", "Soul Hunger", function(t, n, d)
  shadowBonus(t, n == 3 and 1 or 0, d, "heal")
end)
face("apotheosis", "Dark Ascension", function(t)
  t.text = t.text:gsub("Cast cards:", "Shadow:")
  t.hooks = {
    maxMana = function(c, src, v) return v + 1 end,
    cost = function(c, src, v, d) return d.school == "shadow" and max(0, v - 1) or v end,
  }
end)
face("shadow_inner_fire", "Veil of Midnight", function(t, n)
  t.effects[1] = { "absorb", 8 + n * 2 }
  t.text = t.text:gsub("Gain %d+ Absorb", "Gain " .. (8 + n * 2) .. " Absorb")
end)
ns.Card.clearCache()

local function sync(c)
  local f = c.cls
  if c.player.res < 5 then f.inVoid = nil
  elseif f.enteredVoid ~= c.round then f.enteredVoid, f.inVoid = c.round, true end
  local map = f.inVoid and madness.faces or back
  for i, inst in ipairs(c.hand) do
    local id = map[inst.id]
    if id then
      local flipped = ns.Util.copyMap(inst)
      flipped.id = id
      c.hand[i] = flipped
    end
  end
end
hooks.onResource, hooks.onCardDrawn, hooks.onCardAdded = sync, sync, sync
local start, commit = hooks.onTurnStart, hooks.onCardCommitted
hooks.onTurnStart = function(c, src)
  local f = c.cls
  local debt = f.voidDebt or 0
  f.voidDebt, f.veil, f.voidCosts = nil, nil, nil
  if debt > 0 then C.loseHp(c, debt, "black_veil") end
  if not c.result then
    start(c, src)
    sync(c)
  end
end
hooks.payHp = function(c, src, v, d)
  if d.voidFace then return v + 1 + (c.cls.voidCosts or 0) end
  return v
end
hooks.onCardCommitted = function(c, src, inst, d)
  commit(c, src, inst, d)
  if d.voidFace and not c.result then
    c.cls.voidCosts = (c.cls.voidCosts or 0) + 1
    C.gainRes(c, 2, "card")
  end
end
hooks.beforeHit = function(c, src, n)
  local f = c.cls
  local delay = min(f.veil or 0, max(0, n - c.player.block))
  if delay > 0 then
    f.veil = f.veil - delay
    f.voidDebt = (f.voidDebt or 0) + delay
  end
  return n - delay
end
hooks.onDamageDealt = function(c, src, t, n)
  local amount = min(n, c.cls.leech or 0)
  if amount > 0 then
    c.cls.leech = c.cls.leech - amount
    C.heal(c, c.player, amount)
  end
end
local pulse = ns.Cards.void_pulse
local originalPreview = pulse.preview
pulse.preview = function(c)
  local info = originalPreview(c)
  local f = c.cls
  info.lines[2] = f.inVoid and ("Void spells cost " .. ((f.voidCosts or 0) + 1) .. " extra HP. Each gives 2 Insanity.")
    or f.enteredVoid == c.round and "Void reopens next turn at 5 Insanity." or "At 5 Insanity, Holy spells turn into Void spells."
  if (f.voidDebt or 0) > 0 then info.lines[#info.lines + 1] = "HP due next turn: " .. f.voidDebt end
  if (f.leech or 0) > 0 then info.lines[#info.lines + 1] = "Leech remaining: " .. f.leech end
  return info
end
