-- Voies du Démoniste. Les incantations du Soleil Noir passent par la file
-- normale du combat. Ainsi une interruption retire toujours la dernière.
local _, ns = ...
local C, P, F, Cards = ns.Combat, ns.Paths, ns.Effects, ns.Cards
local min, max = math.min, math.max

-- Retirer les propriétés d'un pouvoir avant de le transformer en carte active.
local function active(t, kind, target)
  t.hooks, t.slot, t.demon, t.power, t.demonAct, t.demonN, t.replacedTo = nil, nil, nil, nil, nil, nil, nil
  if kind then t.type, t.target = kind, target end
end

-- Affliction. Le changement de cible de l'effigie ne déplace aucun DoT existant.
local aff = Cards.everlasting_affliction
aff.deckRule = "Soul Effigy marks one foe. Attacking another moves up to 3 DoT to the Effigy. Against it alone, consume up to 3 DoT as immediate damage."
local ah = aff.deckHooks
F.soulEffigy = function(c, ctx)
  if not ctx.target.dead and not ctx.copy then c.cls.effigy = ctx.target.uid end
end
P.variant(aff, "summon_imp", "Soul Effigy", function(t, n, d)
  active(t, n == 0 and "skill" or nil, "enemy")
  local amount = d.demonN + 2
  t.effects = { { "soulEffigy" }, { "apply", "pain", amount } }
  t.text = ("Mark Effigy.\nApply DoT %d"):format(amount) .. (d.innate and "\nInnate." or "")
end)
P.variant(aff, "malefic_grasp", "Effigy Grasp", function(t)
  table.insert(t.effects, 1, { "soulEffigy" })
  t.text = "Surge: mark Effigy.\n" .. t.text
end)
ah.onCardPlayed = function(c, _, inst, ctx)
  local t = ctx.target
  if ctx.copy or ctx.def.type ~= "attack" or not t or t.dead or t.side ~= "enemy" then return end
  local effigy = c.cls.effigy and C.enemyByUid(c, c.cls.effigy)
  if not effigy or effigy.dead then return end
  local n = min(3, C.status(t, "pain"))
  if n <= 0 then return end
  if t ~= effigy then
    C.applyStatus(c, t, "pain", -n)
    C.applyStatus(c, effigy, "pain", n)
  elseif #C.aliveEnemies(c) == 1 then
    C.applyStatus(c, t, "pain", -n)
    C.dealDamage(c, nil, t, n, true)
  else return end
  if not c.quiet then C.log(c, { t = "soul_swap", src = t.uid, dst = effigy.uid, amount = n }) end
end
ah.onClassSpell = function(c, _, inst, ctx)
  local e = c.cls.effigy and C.enemyByUid(c, c.cls.effigy)
  if inst.id == "soul_tithe" and ctx.surge >= 3 and e and not e.dead then c.cls.titheEcho = true end
end
ah.onDotTick = function(c, _, unit, damage)
  if not c.cls.titheEcho or not c.cls.effigy or unit.uid ~= c.cls.effigy then return end
  c.cls.titheEcho = nil
  for _, e in ipairs(C.aliveEnemies(c)) do
    if e ~= unit and not c.result then C.dealDamage(c, nil, e, damage, true) end
  end
  if unit.dead then c.cls.effigy = nil end
end
ah.onEnemyDeath = function(c, _, e)
  -- Un tic létal doit encore se propager après la mort de l'effigie.
  if c.cls.effigy == e.uid and c.fxKind ~= "dot" then c.cls.effigy, c.cls.titheEcho = nil, nil end
end
Cards.soul_tithe.spellRule = Cards.soul_tithe.spellRule .. "\nAt 3+ Shards, the next Effigy tick also hits all other enemies once."

-- Destruction. Une marque peut retenir un sort. La réservation est déduite des
-- incantations pendantes et non comptée à part. Une interruption la libère.
local function marks(e) return e.mem.cinders or 0 end
local function free(c, t)
  local n, p = marks(t), c.player
  if p.cast and p.cast.target == t.uid and Cards[p.cast.card.id].cinderCast then n = n - 1 end
  for _, cast in ipairs(p.castMore or {}) do
    if cast.target == t.uid and Cards[cast.card.id].cinderCast then n = n - 1 end
  end
  return n
end
ns.Warlock.freeBrands = free
local function payPact(c)
  local n = min(c.cls.ashen or 0, c.cls.paid or 0)
  if n > 0 then
    c.cls.paid, c.cls.ashen = c.cls.paid - n, nil
    C.heal(c, c.player, n)
  end
end
local function detonate(c, ctx)
  local s, marked = c.cls, {}
  if ctx.surge >= 3 then
    for _, e in ipairs(C.aliveEnemies(c)) do
      if marks(e) > 0 then marked[#marked + 1] = { enemy = e, n = marks(e) } end
    end
  end
  C.heal(c, c.player, ns.Warlock.perShard(c) * ctx.surge)
  if C.castCount(c) >= 2 then P.strike(c, 9, "all") end
  -- Le bonus de dégâts baisse à chaque coup. La perforation vaut pour tous
  -- les coups des incantations marquées, d'après le paiement initial.
  s.cataclysm, s.cinderPierce = ctx.surge, ctx.surge >= 2
  if not c.result and c.player.cast then C.resolveCast(c) end
  s.cataclysm, s.cinderPierce = nil, nil
  for _, m in ipairs(marked) do
    local e = m.enemy
    if not c.result then
      if not e.dead and marks(e) > 0 then payPact(c) end
      e.mem.cinders = nil
      P.strike(c, m.n * 12, "all")
    end
  end
end
local sun = P.spell("black_sun", {
  id = "cataclysm", name = "Cataclysm", cost = 0, minRes = 1, school = "fire",
  text = "Surge: resolve all Cast cards.\nSurge: at 3+, explode brands.",
  spellRule = "Spend all Soul Shards to finish pending casts now. Two queued casts first deal 9 to all.\nEach Shard heals 5 and adds 8 to one hit.\nAt 2+, branded casts bypass Absorb.\nAt 3+, each brand deals 12 to all, even if its foe dies.",
  canPlay = function(c) return C.castCount(c) > 0 end,
  castEffect = detonate,
  preview = function(c)
    local n = C.castCount(c)
    local lines = { ("%d pending casts. %d Soul Shards."):format(n, c.player.res) }
    if n >= 2 then lines[#lines + 1] = "Detonation: 9 damage to all before the casts." end
    for _, e in ipairs(C.aliveEnemies(c)) do
      if marks(e) > 0 then
        lines[#lines + 1] = ("%s: %d brands, %d free."):format(C.enemyName(e), marks(e), free(c, e))
      end
    end
    lines[#lines + 1] = "A branded cast grants 11 Absorb."
    if c.cls.ashen then lines[#lines + 1] = "Ashen Pact: heal up to " .. c.cls.ashen .. " HP." end
    if c.cls.brim then lines[#lines + 1] = "Next strike spreads to branded enemies." end
    return { value = n .. "/2", good = n > 0 and c.player.res > 0, lines = lines }
  end,
})
table.insert(Cards.cataclysm.effects, 1, { "surge" })
sun.text = "Legendary.\nCasts spend brands for 11 Absorb.\nFinish both with Cataclysm."
sun.intro = "Brand foes and queue two Fire casts.\nDetonate before an interruption."
sun.deckRule = "Hold two casts. A brand gives 11 Absorb when consumed by a cast. Without a free brand, hit now for half. Interrupts cancel the latest cast."
local dh = sun.deckHooks
dh.castSlots = function(c, _, v) return max(v, 2) end
dh.instantCast = function(c, _, v, d)
  if v or not d.cinderCast then return v end
  if c.aim then
    local t = C.enemyByUid(c, c.aim)
    return t and free(c, t) <= 0 or false
  end
  for _, t in ipairs(C.aliveEnemies(c)) do if free(c, t) <= 0 then return true end end
  return false
end
dh.onHpLost = function(c, _, n, why)
  if why == "pay" then c.cls.paid = (c.cls.paid or 0) + n end
end
dh.beforeCard = function(c, _, inst, ctx)
  if not ctx.def.cinderCast or ctx.copy then return end
  local e = ctx.target
  if e and marks(e) > 0 and (ctx.cast or free(c, e) > 0) then
    e.mem.cinders = marks(e) - 1
    ctx.branded = true
    C.gainBlock(c, c.player, 11)
    payPact(c)
  end
end
dh.convertHit = function(c, _, dmg, target, ctx)
  if not dmg or not ctx or not ctx.def or ctx.def.school ~= "fire" or ctx.copy then return dmg end
  local s = c.cls
  if (s.cataclysm or 0) > 0 and ctx.cast then
    s.cataclysm = s.cataclysm - 1
    dmg = dmg + 8
  end
  if s.brim and ctx.def.target == "enemy" then
    s.brim = nil
    for _, e in ipairs(C.aliveEnemies(c)) do
      if not c.result and e ~= target and marks(e) > 0 then C.dealDamage(c, c.player, e, dmg) end
    end
  end
  return dmg
end
F.cinderBrand = function(c, ctx, e)
  for _, t in ipairs(F.targetsOf(c, ctx, e)) do t.mem.cinders = min(2, marks(t) + 1) end
end
F.ashenPact = function(c, ctx, e) c.cls.ashen = max(c.cls.ashen or 0, e[2]) end
F.brimstone = function(c) c.cls.brim = true end
F.cinderHit = function(c, ctx, e)
  local hit = (ctx.branded or ctx.cast) and e[2] or math.ceil(e[2] / 2)
  F.damage(c, ctx, { "damage", hit, times = e.times, pierce = ctx.branded and c.cls.cinderPierce })
end
P.variant(sun, "demon_skin", "Ashen Pact", function(t, n, d)
  local cap = n >= 2 and 5 or 3
  t.effects[2] = { "ashenPact", cap }
  t.text = ("Gain %d Absorb.\nReclaim %d HP."):format(d.effects[1][2], cap) .. (d.retain and "\nRetain." or "")
end, "fire")
P.variant(sun, "soul_link", "Brimstone Veil", function(t, n, d)
  active(t, n == 0 and "skill" or nil)
  local block = ({ 4, 6, 6, 9 })[n + 1]
  t.effects = { { "absorb", block }, { "brimstone" } }
  t.text = ("Gain %d Absorb.\nSpread Fire."):format(block) .. (d.innate and "\nInnate." or "")
end, "fire")
local function brand(id, name, all)
  P.variant(sun, id, name, function(t, n, d)
    local hit = d.effects[1][1] == "apply" and d.effects[1][3] or d.effects[1][2]
    if n == 0 then t.ruleHint = "Each foe holds up to two brands, one per cast." end
    if id == "corruption" then hit = hit + 3 end
    t.effects = { { "cinderBrand", all = all }, { "damage", hit, all = all } }
    t.text = ("Pay %d HP.\nBrand%s.\nDeal %d%s."):format(d.payHp, all and " all" or "", hit, all and " to all" or "")
      .. (d.retain and "\nRetain." or "")
  end, "fire")
end
brand("corruption", "Cinder Brand")
brand("unstable_affliction", "Searing Brand")
brand("seed_of_corruption", "Scorching Seeds", true)
brand("immolate", "Ember Brand")
P.variant(sun, "malefic_grasp", "Flame Rift", function(t, n, d)
  local hit = n == 3 and 9 or 6
  if n == 0 then t.minRes = nil end
  t.effects = { { "cinderBrand" }, { "damage", hit }, { "res", 1 } }
  t.text = ("Brand.\nDeal %d.\n+1 Soul Shard."):format(hit) .. (d.retain and "\nRetain." or "")
end, "fire")
local function impact(id, name, hits, times)
  P.variant(sun, id, name, function(t, n, d)
    active(t, n == 0 and "attack" or nil, "enemy")
    if n == 0 then
      t.cast, t.cinderCast = true, true
      t.ruleHint = "Without a free brand, hit now for half damage."
    end
    local hit = hits[n + 1]
    t.effects = { { "cinderHit", hit, times = times } }
    t.text = "Cast.\n" .. (d.payHp and ("Pay %d HP.\n"):format(d.payHp) or "")
      .. ("Deal %d%s."):format(hit, times == 3 and " three times" or "")
      .. (d.innate and "\nInnate." or "") .. (d.temporary and "\nSingle use." or "")
    if d.temporary then t.questUnlock = nil end
  end, "fire")
end
impact("shadow_bolt", "Sun Bolt", { 16, 20, 24, 28 })
impact("summon_imp", "Rain of Cinders", { 4, 5, 6, 7 }, 3)
impact("summon_voidwalker", "Smouldering Core", { 14, 17, 21, 24 })
impact("summon_felhunter", "Hellfire", { 9, 10, 11, 14 })
impact("summon_felguard", "Falling Star", { 26, 32, 34, 36 })
impact("summon_darkglare", "Sunfall", { 8, 10, 12, 14 }, 3)
impact("summon_infernal", "Inferno", { 8, 11, 13, 14 }, 3)
impact("summon_doomguard", "Doomfire", { 16 }, 3)
impact("demonbolt", "Flame Bolt", { 14, 17, 20, 24 })
P.variant(sun, "hand_of_guldan", "Cinder Storm", function(t, _, d)
  t.effects[2] = { "cinderBrand", all = true }
  t.text = ("Pay 3 HP.\nDeal %d to all.\nBrand all."):format(d.effects[1][2])
end, "fire")
ns.Card.clearCache()
