-- Conseils de simulation du Warlock (docs/classes/warlock.md, § 11) : chargé par Sim/load.lua.
--
-- Les bots rejouent chaque coup sur une copie : l'ordre dans le tour (DoT payés d'abord, Siphon Life, une carte
-- payante, Malefic Grasp, Conflagrate en dernier), les tics mortels du tour ennemi et la fin du combat (Soul
-- Shards perdus : une victoire ne compte que les PV) se voient déjà dans la recherche, à condition que la
-- position finale soit bien notée. botValue ajoute à l'évaluation commune (Sim/bots.lua, evaluate) :
--   * la valeur des Soul Shards gardés, au lieu d'un prix fixe par Soul Shard (bot.resValue) : le soin que
--     Siphon Life en tirera au prochain tour (DoT lu à ce moment-là, PV manquants, réduction de soin, moins
--     1 mana), plus le bonus des DoT posés d'ici là et la lecture d'un démon en jeu ;
--   * les tics doublés de Malefic encore à venir (evaluate compte un DoT qui baisse de 1 par tour) ;
--   * un seuil de sécurité : sous LOW des PV max, chaque PV manquant pèse plus (les cartes payantes deviennent
--     injouables, plus de Soul Shard : § 1.7, point 7).
-- Lecture du tour ennemi : après Combat.enemyPhase (c.step == "enemy"), les tics de ce tour sont passés et Siphon
-- Life se lance avant les suivants (DoT actuel) ; après la lecture des intentions du bot human (c.step ==
-- "turnEnd"), les tics n'ont pas eu lieu : le DoT lu est celui d'après le prochain tic (Warlock.dotAfterTick,
-- l'aperçu « After next tick » de la pastille).
-- botSkip : ne pas frapper un Infernal (Fel Hide, coups divisés par deux) d'une Attack sans DoT, sauf pour le tuer.
-- Statistiques (rapport class=warlock, Sim/sim.lua) : enveloppes de ns.Effects.surge, ns.Effects.siphon et
-- Combat.tickDot, actives seulement dans le combat réel d'un Warlock (c.stats ; les copies des bots n'en ont
-- pas), et SE.COMBAT_END.warlock à la fin de chaque combat (Sim/expedition.lua).
return function(ns, Bots, SE)
  local Combat, Card, Warlock = ns.Combat, ns.Card, ns.Warlock
  local cr = ns.ClassRules.warlock
  if not (Warlock and cr) then return end
  local floor, min, max = math.floor, math.min, math.max
  local W = Bots.W

  -- Réglages (tune=WarlockBot.CLE=n) ; calés le 14/12/2026 (compte neuf, niveau 1, clé 0 : human 600 et
  -- heuristic 200 expéditions ; CASH_SURE 0,8 → 0,6 et LOW_W 0,5 → 1,5 : Stranglethorn battue 31 → 37 % au bot human)
  local WB = {
    CASH_SURE = 0.6,   -- part du soin espéré des Soul Shards gardés (fin du combat, morts, coups imprévus)
    CASH_MANA = 0.5,   -- mana de Siphon Life retiré du soin espéré (en mana : 1 mana ≈ 6 dégâts)
    SOON = 5,          -- PV que le soin espéré couvre au-delà des PV manquants (coups des tours suivants)
    BONUS_TURNS = 1.5, -- tours où un Soul Shard gardé renforce les DoT posés par les cartes
    DEMON_TURNS = 3,   -- tours au plus où un démon lit les Soul Shards gardés
    LOW = 0.25,        -- seuil de sécurité, en part des PV max
    LOW_W = 1.5,       -- poids en plus d'un PV manquant sous le seuil
  }
  ns.WarlockBot = WB
  local MANA = 6 * W.enemyHp
  local DOT1 = 2.5 * 0.8 * W.enemyHp -- un point de DoT de plus sur une pile (Bots : dotUnits(1))

  -- Cibles de DoT posées par une fiche jouée : simples, « to all » (cache par fiche, palier compris).
  local single, toAll = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
  local function dotOf(d)
    local s = single[d]
    if s == nil then
      local a
      s, a = 0, 0
      for i = 1, #d.effects do
        local e = d.effects[i]
        if e[1] == "apply" and e[2] == "pain" then
          if e.all then a = a + 1 else s = s + 1 end
        end
      end
      single[d], toAll[d] = s, a
    end
    return s, toAll[d]
  end
  local function scan(list, n, s, a)
    for i = 1, #list do
      local d = Card.def(list[i])
      local x, y = dotOf(d)
      n, s, a = n + 1, s + x, a + y
    end
    return n, s, a
  end
  -- Cibles de DoT posées par tour (≈ 3,5 cartes jouées par tour, part du deck du combat qui pose du DoT).
  local function dotTargetsPerTurn(c, alive)
    local n, s, a = scan(c.hand, 0, 0, 0)
    n, s, a = scan(c.draw, n, s, a)
    n, s, a = scan(c.discard, n, s, a)
    if n == 0 then return 0 end
    return Bots.POWER_PLAYS * (s + a * alive) / n
  end

  -- Valeur d'un Soul Shard lu par le démon en jeu, par tour.
  local DEMON_SHARD = {
    imp = function() return W.enemyHp end,
    voidwalker = function() return W.hp * 0.5 end,
    felguard = function(d) return d.demonN * W.enemyHp end,
  }

  local function tri(n) return n * (n + 1) / 2 end

  -- Cataclysm soigne même sans DoT. Une marque libre permet de préparer
  -- une incantation au prochain tour. Les sorts réservés sont déjà valorisés
  -- par Bots.castValue, les marques correspondantes seront consommées.
  local function sunValue(c, shards)
    local brands = 0
    for _, e in ipairs(c.enemies) do
      if not e.dead then brands = brands + Warlock.freeBrands(c, e) end
    end
    local healing = Combat.modify(c, "heal", shards * Warlock.perShard(c))
    local hp = min(healing, c.player.maxHp - c.player.hp + WB.SOON)
    return WB.CASH_SURE * (hp * W.hp + (brands * 12 + min(2, shards) * 8) * W.enemyHp)
  end

  local baseKey = cr.botKey
  cr.botKey = function(c)
    local key = baseKey(c)
    if not c.spell or c.spell.id ~= "cataclysm" then return key end
    local s, p = c.cls, c.player
    local parts = { key, s.ashen or 0, s.paid or 0, s.brim and 1 or 0, s.legendRound == c.round and 1 or 0 }
    for _, e in ipairs(c.enemies) do parts[#parts + 1] = e.mem.cinders or 0 end
    if p.cast then parts[#parts + 1] = p.cast.target or 0 end
    if p.castMore then
      for _, cast in ipairs(p.castMore) do
        parts[#parts + 1] = cast.card.id
        parts[#parts + 1] = cast.target or 0
      end
    end
    return table.concat(parts, ":")
  end

  -- Valeur des Soul Shards gardés (unités de W) ; afterTicks : les tics du prochain tour ennemi sont à venir.
  function WB.shardValue(c, afterTicks)
    local p = c.player
    local S = p.res or 0
    if S <= 0 then return 0 end
    local alive, dot = 0, 0
    for i = 1, #c.enemies do
      local e = c.enemies[i]
      if not e.dead then
        alive = alive + 1
        dot = dot + (afterTicks and Warlock.dotAfterTick(c, e) or (e.st.pain or 0))
      end
    end
    if alive == 0 then return 0 end
    -- soin de Siphon Life au prochain lancer
    local v = 0
    local spend = Warlock.siphonSpend(c)
    local h = Warlock.siphonAmount(c, dot, spend)
    if h > 0 then
      h = Combat.modify(c, "heal", h)
      h = min(h, p.maxHp - p.hp + WB.SOON)
      v = max(0, h * W.hp * WB.CASH_SURE - WB.CASH_MANA * MANA)
    end
    -- bonus des DoT posés ensuite, lecture du démon
    local per = dotTargetsPerTurn(c, alive) * DOT1 * WB.BONUS_TURNS
    local dm = Warlock.demon(c)
    local f = dm and DEMON_SHARD[Card.def(dm).demonAct or ""]
    if f then per = per + f(Card.def(dm)) * WB.DEMON_TURNS end
    return v + S * per
  end

  -- Tics doublés de Malefic encore à venir : écart avec la pile qui baisse de 1 (evaluate), en unités de W.
  local function maleficValue(c, ticked)
    local v = 0
    for i = 1, #c.enemies do
      local e = c.enemies[i]
      local m = e.st.malefic or 0
      local P = e.st.pain or 0
      if not e.dead and m > 0 and P > 0 then
        if ticked then m = m - 1 end
        if m > 0 then
          local boost, left = 0, P
          for _ = 1, m do
            if left <= 0 then break end
            boost = boost + 2 * left
            left = floor(left / 2)
          end
          local base = max(0, e.hp - tri(P) * 0.8)
          local now = max(0, e.hp - boost - tri(left) * 0.8)
          v = v + (base - now) * W.enemyHp * (e.minion and 0.5 or 1)
        end
      end
    end
    return v
  end

  local prevValue = cr.botValue
  cr.botValue = function(c, W2)
    local v = prevValue and prevValue(c, W2) or 0
    local p = c.player
    local ticked = c.step == "enemy"
    if c.spell and c.spell.id == "implosion" then
      v = v + Warlock.imps(c) * Warlock.impDamage(c) * W.enemyHp
    elseif c.spell and c.spell.id == "cataclysm" then
      v = v + sunValue(c, p.res) - p.res * Bots.resValue(c)
    else
      v = v + WB.shardValue(c, not ticked) - (p.res or 0) * Bots.resValue(c)
    end
    v = v + maleficValue(c, ticked)
    local low = WB.LOW * p.maxHp
    if p.hp < low then v = v - (low - p.hp) * W.hp * WB.LOW_W end
    return v
  end

  -- Infernals de Nefarian (Fel Hide) : pas d'Attack sans DoT contre eux, sauf si le coup (moitié) les tue.
  local prevSkip = cr.botSkip
  cr.botSkip = function(c, a)
    if prevSkip and prevSkip(c, a) then return true end
    local e = a[2] and c.enemies[a[2]]
    if not e or (e.st.fel_hide or 0) <= 0 then return false end
    local d = Card.def(c.hand[a[1]])
    if d.type ~= "attack" then return false end
    local dmg = 0
    for i = 1, #d.effects do
      local x = d.effects[i]
      if (x[1] == "apply" and x[2] == "pain") or x[1] == "tickDot" then return false end
      if x[1] == "damage" then dmg = dmg + (x[2] or 0) * (x.times or 1) end
    end
    return floor(dmg / 2) < e.hp
  end

  ---------------------------------------------------------------------------
  -- Statistiques du rapport (class=warlock)
  ---------------------------------------------------------------------------
  local function real(c) return c.class == "warlock" and c.stats ~= nil end
  local zstat = Combat.zstat

  local function appliesMalefic(d)
    for i = 1, #d.effects do
      local e = d.effects[i]
      if e[1] == "apply" and e[2] == "malefic" then return true end
    end
    return false
  end

  -- Soul Shards dépensés par une Surge autre que Siphon Life : Malefic (Malefic Grasp, Soul Rot), le reste.
  local surge0 = ns.Effects.surge
  ns.Effects.surge = function(c, ctx, e)
    if not real(c) then return surge0(c, ctx, e) end
    local before = c.player.res or 0
    surge0(c, ctx, e)
    local spent = before - (c.player.res or 0)
    local d = ctx and ctx.def
    if spent > 0 and d and not ctx.spell then
      zstat(c, appliesMalefic(d) and "warlock_malefic_shards" or "warlock_other_surge_shards", spent)
    end
  end

  -- Siphon Life : DoT lu, lancers où le DoT dépasse le plafond du soin (5 × Soul Shards dépensés).
  local siphon0 = ns.Effects.siphon
  ns.Effects.siphon = function(c, ctx, e)
    if real(c) then
      local dot = Warlock.dotTotal(c)
      zstat(c, "warlock_siphon_dot", dot)
      if dot > Warlock.perShard(c) * (ctx.surge or 0) then zstat(c, "warlock_siphon_capped") end
    end
    return siphon0(c, ctx, e)
  end

  -- Dégâts des tics sous Malefic.
  local tick0 = Combat.tickDot
  Combat.tickDot = function(c, unit)
    if real(c) and not unit.dead and (unit.st.pain or 0) > 0 and Warlock.malefic(unit) then
      local dmg = tick0(c, unit)
      zstat(c, "warlock_malefic_dmg", dmg)
      return dmg
    end
    return tick0(c, unit)
  end

  -- Fin du combat : PV payés, Soul Shards perdus à la victoire, combat où un lancer a touché le plafond.
  SE.COMBAT_END.warlock = function(c, st)
    zstat(c, "warlock_hp_paid", st.hpPaid or 0)
    if c.result == "won" then zstat(c, "warlock_shards_end", c.player.res or 0) end
    if ((st.zone or {}).warlock_siphon_capped or 0) > 0 then zstat(c, "warlock_capped_combats") end
  end
end
