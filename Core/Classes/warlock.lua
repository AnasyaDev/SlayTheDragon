-- Règles propres du Warlock (fiche : docs/classes/warlock.md ; contrat : docs/classes.md).
--
-- Soul Shards : ressource commune c.player.res (« shards », 0 à 5, gardée d'un tour à l'autre, 0 au début de
--   chaque combat). Seule source : les PV payés (« Pay N HP. »), 1 Soul Shard par tranche de HP_PER_SHARD PV
--   réellement perdus (crochet de classe onHpLost, why = "pay" : une perte annulée par Libram of Resilience ne
--   compte pas), le reste gardé dans c.cls.hpRest pour le paiement suivant. Au plafond (Combat.resCap : crochet
--   « resCap », Felcloth Bag, Dark Soul, Demonic Knowledge), le Soul Shard est perdu : journal
--   { t = "shard_lost", n }, statistique warlock_shards_lost, notification « onShardLost » (n) pour Unleash.
-- Bonus de DoT : un « Apply DoT N » d'une carte jouée (Effects.apply : cardDef = la carte en cours, ni copie ni
--   sort de classe) gagne +1 par Soul Shard détenu à la pose (crochet de classe « apply »). Bibelots, démons,
--   Soul Swap (copyDot) et épiques posent par Combat.applyStatus : sans bonus.
-- Malefic : debuff à durée sur un ennemi ; ses tics de DoT (Combat.tickDot) font 2 × DoT (crochet « dotTick »)
--   puis le DoT tombe à la moitié arrondie vers le bas (crochet « dotLeft » : dotDecay n'est pas consulté).
-- Siphon Life : sort de classe (classDef.classSpell, Combat.castSpell), effets { "surge" } puis { "siphon" } :
--   soin = min(DoT total des ennemis vivants, SIPHON_PER_SHARD × Soul Shards dépensés) ; Soul Link laisse des
--   Soul Shards (crochet « surgeKeep »), hors du plafond du soin. Aperçus : Warlock.siphonPreview,
--   Warlock.siphonAfterTick.
-- Démons : Powers à drapeau demon (slot = "demon", replacedTo = "exhaust") ; leur action (champ demonAct, nombre
--   demonN du palier) part à la fin du tour (crochet onTurnEnd de la carte) et une fois de plus par l'effet
--   { "demonAct" } (« The demon acts now. ») ; notification « onDemonAct » (inst). Les démons lisent les Soul
--   Shards par Warlock.shardsFor(c, "demon") (crochet « shardsFor » : Specialization Demonology).
local _, ns = ...

local Combat = ns.Combat
local Card = ns.Card
local Rng = ns.Rng
local floor, min, max = math.floor, math.min, math.max

local Warlock = {}
ns.Warlock = Warlock

-- Réglages (fiche § 1.2, § 1.3) ; talents : Combat.const(c, nom, valeur).
Warlock.HP_PER_SHARD = 3      -- PV payés par Soul Shard
Warlock.SIPHON_PER_SHARD = 5  -- soin de Siphon Life par Soul Shard dépensé (Soul Siphon : 6)
Warlock.SPELL = "siphon_life"

-- État Malefic (fiche § 1.4).
ns.Statuses.malefic = { name = "Malefic", debuff = true, duration = true,
  text = "Its DoT ticks for double, then is halved instead of losing 1." }

-- Condition « surge » (libellé « Surge: » d'un état posé sous Surge : Malefic Grasp, Soul Rot) : la Surge a
-- dépensé quelque chose (même règle que « surged »).
Combat.CONDITIONS.surge = Combat.CONDITIONS.surge or Combat.CONDITIONS.surged
-- Condition « Demon: » (déclarée par Core/Language.lua) : un démon est en jeu.
Combat.CONDITIONS.demon = function(c) return Warlock.demon(c) ~= nil end
-- Montant « demonShards » (« Demon: deal 1 more per Soul Shard. ») : Soul Shards s'il y a un démon, sinon 0.
Combat.AMOUNTS.demonShards = function(c) return Warlock.demon(c) and (c.player.res or 0) or 0 end

-- Déclencheur « Siphon Life: » (Soul Link ; épiques Leech et Harvest).
ns.Language.trigger("Siphon Life")

local function stat(c, key, n) Combat.zstat(c, key, n) end
local function log(c, e) if not c.quiet then Combat.log(c, e) end end

---------------------------------------------------------------------------
-- Soul Shards
---------------------------------------------------------------------------

function Warlock.shards(c) return c.player.res or 0 end

-- Soul Shards lus par une source (who = "demon" : action d'un démon) ; crochet « shardsFor » (who), point
-- d'accroche unique des talents (Specialization Demonology : +1 pour les démons).
function Warlock.shardsFor(c, who)
  return max(0, Combat.zmodify(c, "shardsFor", c.player.res or 0, who))
end

function Warlock.hpPerShard(c) return Combat.const(c, "HP_PER_SHARD", Warlock.HP_PER_SHARD) end
function Warlock.perShard(c) return Combat.const(c, "SIPHON_PER_SHARD", Warlock.SIPHON_PER_SHARD) end

-- PV payés : reste compris, 1 Soul Shard par tranche ; renvoie les Soul Shards gagnés (les perdus au plafond
-- ne comptent pas).
function Warlock.payShards(c, hp)
  local cls = c.cls
  local per = max(1, Warlock.hpPerShard(c))
  local total = (cls.hpRest or 0) + hp
  local n = floor(total / per)
  cls.hpRest = total - n * per
  if n <= 0 then return 0 end
  local cap = Combat.resCap(c)
  local room = cap and max(0, cap - (c.player.res or 0)) or n
  local add = min(n, room)
  if add > 0 then
    Combat.gainRes(c, add, "pay")
    stat(c, "warlock_shards_gained", add)
  end
  local lost = n - add
  if lost > 0 then
    log(c, { t = "shard_lost", n = lost })
    stat(c, "warlock_shards_lost", lost)
    if not c.result then Combat.fire(c, "onShardLost", lost) end
  end
  return add
end

-- PV qu'il faut encore payer pour le prochain Soul Shard (pastille : « 2/3 HP to next »).
function Warlock.hpToNext(c)
  return max(1, Warlock.hpPerShard(c)) - (c.cls and c.cls.hpRest or 0)
end

---------------------------------------------------------------------------
-- DoT et Malefic
---------------------------------------------------------------------------

function Warlock.malefic(unit) return (unit.st.malefic or 0) > 0 end

-- Somme des DoT des ennemis vivants (lecture de Siphon Life : la valeur, pas le tic doublé).
function Warlock.dotTotal(c)
  local n = 0
  for i = 1, #c.enemies do
    local e = c.enemies[i]
    if not e.dead then n = n + (e.st.pain or 0) end
  end
  return n
end

---------------------------------------------------------------------------
-- Siphon Life
---------------------------------------------------------------------------

local function spellCtx(c)
  local inst = c.spell
  return { card = inst, def = inst and Card.def(inst), target = nil, dealt = false, hits = 0, spell = true }
end

-- Soul Shards que dépenserait Siphon Life maintenant (Soul Link : moins ceux qu'elle laisse).
function Warlock.siphonSpend(c)
  local ctx = spellCtx(c)
  local n = (c.player.res or 0) - Combat.zmodify(c, "surgeKeep", 0, ctx)
  if n <= 0 then return 0 end
  return Combat.modify(c, "surge", n, ctx)
end

-- Soin possible (avant les PV max et la réduction de soin) pour un DoT total et des Soul Shards dépensés.
function Warlock.siphonAmount(c, dot, spent)
  return max(0, min(dot, Warlock.perShard(c) * spent))
end

-- Soin rendu (crochet « heal » : Mortal Wound, Veil of Shadow ; PV max) : rendu, perdu au-delà des PV max.
local function healed(c, n)
  if n <= 0 then return 0, 0 end
  local h = Combat.modify(c, "heal", n)
  local p = c.player
  local room = max(0, p.maxHp - p.hp)
  return min(h, room), max(0, h - room)
end

-- Aperçu (pastille, bots) : soin de Siphon Life lancée maintenant ; renvoie soin rendu, soin possible (avant
-- réduction et PV max), part perdue au-delà des PV max.
function Warlock.siphonPreview(c)
  local n = Warlock.siphonAmount(c, Warlock.dotTotal(c), Warlock.siphonSpend(c))
  local got, over = healed(c, n)
  return got, n, over
end

-- DoT d'un ennemi après son prochain tic (moitié sous Malefic, sinon − dotDecay) ; 0 si le tic le tue.
function Warlock.dotAfterTick(c, e)
  local pain = e.st.pain or 0
  if e.dead or pain <= 0 then return 0 end
  local dmg = Combat.zmodify(c, "dotTick", pain, e, pain)
  if dmg >= e.hp then return 0 end
  local left = Combat.zmodify(c, "dotLeft", nil, e, pain)
  if left == nil then left = pain - Combat.modify(c, "dotDecay", 1, e) end
  return max(0, left)
end

-- Aperçu : soin si l'on attendait le prochain tour ennemi avec les mêmes Soul Shards (mêmes retours que
-- siphonPreview, PV actuels).
function Warlock.siphonAfterTick(c)
  local dot = 0
  for i = 1, #c.enemies do dot = dot + Warlock.dotAfterTick(c, c.enemies[i]) end
  local n = Warlock.siphonAmount(c, dot, Warlock.siphonSpend(c))
  local got, over = healed(c, n)
  return got, n, over
end

-- { "siphon" } : après { "surge" } (ctx.surge = Soul Shards dépensés) ; ctx.siphon = soin possible,
-- ctx.healed = soin rendu (Leech, Harvest : onClassSpell).
ns.Effects.siphon = function(c, ctx, e)
  local dot = Warlock.dotTotal(c)
  local n = Warlock.siphonAmount(c, dot, ctx.surge or 0)
  local got = n > 0 and Combat.heal(c, c.player, n) or 0
  ctx.siphon, ctx.healed = n, got
  log(c, { t = "siphon", amount = got, possible = n, dot = dot })
  stat(c, "warlock_siphons")
  stat(c, "warlock_siphon_healed", got)
  stat(c, "warlock_siphon_possible", n)
end

---------------------------------------------------------------------------
-- Démons
---------------------------------------------------------------------------

-- Démon en jeu (instance de la Power) ou nil.
function Warlock.demon(c)
  local powers = c.player.powers
  for i = #powers, 1, -1 do
    if Card.def(powers[i]).demon then return powers[i] end
  end
  return nil
end

function Warlock.randomEnemy(c)
  local list = Combat.aliveEnemies(c)
  if #list == 0 then return nil end
  return Rng.pick(c.rng.cards, list)
end

-- « the last target » : c.player.lastTarget s'il vit, sinon un ennemi au hasard.
function Warlock.lastTarget(c)
  local uid = c.player.lastTarget
  local e = uid and Combat.enemyByUid(c, uid)
  if e and not e.dead then return e end
  return Warlock.randomEnemy(c)
end

local HIT = { kind = "other" }

-- Actions des démons (champ demonAct de la carte, nombre demonN du palier).
Warlock.DEMONS = {
  imp = function(c, inst, d)
    local t = Warlock.randomEnemy(c)
    if t then Combat.strike(c, "auto", d.demonN + Warlock.shardsFor(c, "demon"), t, "demon_attack", nil, HIT) end
  end,
  voidwalker = function(c, inst, d)
    Combat.gainBlock(c, c.player, d.demonN + Warlock.shardsFor(c, "demon"))
  end,
  felguard = function(c, inst, d)
    local n = d.demonN * Warlock.shardsFor(c, "demon")
    local t = n > 0 and Warlock.lastTarget(c)
    if t then Combat.strike(c, "auto", n, t, "demon_attack", nil, HIT) end
  end,
  felhunter = function(c, inst, d)
    local t = Warlock.lastTarget(c)
    if t then Combat.applyStatus(c, t, "malefic", d.demonN) end
  end,
  -- DoT sans bonus de Soul Shard (pas « Apply DoT » d'une carte jouée)
  darkglare = function(c, inst, d)
    local list = Combat.aliveEnemies(c)
    for i = 1, #list do Combat.applyStatus(c, list[i], "pain", d.demonN) end
  end,
  infernal = function(c, inst, d)
    Combat.strike(c, "auto", d.demonN, "all", "demon_attack", nil, HIT)
  end,
  -- Summon Doomguard (épique temporaire de la quête Affliction, docs/quetes.md) : comme l'Infernal
  doomguard = function(c, inst, d)
    Combat.strike(c, "auto", d.demonN, "all", "demon_attack", nil, HIT)
  end,
}

-- Action du démon inst (fin de tour, « The demon acts now. ») ; faux si rien n'a agi.
function Warlock.demonEffect(c, inst)
  if c.result then return false end
  local d = Card.def(inst)
  local f = Warlock.DEMONS[d.demonAct or ""]
  if not f then return false end
  log(c, { t = "demon_act", card = inst.uid, id = inst.id })
  stat(c, "warlock_demon_acts")
  f(c, inst, d)
  if not c.result then Combat.fire(c, "onDemonAct", inst) end
  return true
end

-- Le démon en jeu agit times fois de plus ; sans démon, rien. Renvoie le nombre d'actions.
function Warlock.demonActs(c, times)
  local inst = Warlock.demon(c)
  if not inst then return 0 end
  local n = 0
  for _ = 1, times or 1 do
    if c.result then break end
    if Warlock.demonEffect(c, inst) then n = n + 1 end
  end
  return n
end

-- { "demonAct", n } : « The demon acts now. » (Hand of Gul'dan).
ns.Effects.demonAct = function(c, ctx, e) Warlock.demonActs(c, e[2] or 1) end

-- Crochets d'une carte démon : son action à la fin du tour du joueur.
Warlock.demonHooks = {
  onTurnEnd = function(c, power) Warlock.demonEffect(c, power) end,
}

---------------------------------------------------------------------------
-- Règles de classe
---------------------------------------------------------------------------

ns.ClassRules.warlock = {
  init = function(c, cls)
    cls.hpRest = 0
    c.player.res = 0
  end,
  hooks = {
    -- Soul Shards : PV réellement payés (après hpLoss)
    onHpLost = function(c, cls, n, why)
      if why == "pay" then Warlock.payShards(c, n) end
    end,
    -- bonus de DoT : « Apply DoT N » de la carte en cours (ni copie, ni sort de classe)
    apply = function(c, cls, v, state, t, cardDef)
      if state ~= "pain" or not cardDef or v <= 0 then return v end
      local ctx = c.cardCtx
      if ctx and ctx.def == cardDef and not ctx.copy and not ctx.spell then
        local n = c.player.res or 0
        if n > 0 then
          stat(c, "warlock_dot_bonus", n)
          return v + n
        end
      end
      return v
    end,
    -- Malefic : tic doublé, puis la moitié (dotDecay ignoré)
    dotTick = function(c, cls, v, unit)
      if Warlock.malefic(unit) then
        stat(c, "warlock_malefic_ticks")
        return v * 2
      end
      return v
    end,
    dotLeft = function(c, cls, v, unit, pain)
      if Warlock.malefic(unit) then return floor(pain / 2) end
      return v
    end,
  },
  -- Bots : reste de PV payés, Malefic de chaque ennemi, démon en jeu, dernière cible (démons qui la lisent).
  botKey = function(c)
    local parts = { c.cls.hpRest or 0, c.cls.imps or 0 }
    for i = 1, #c.enemies do parts[#parts + 1] = c.enemies[i].st.malefic or 0 end
    local dm = Warlock.demon(c)
    parts[#parts + 1] = dm and dm.id or "-"
    parts[#parts + 1] = tostring(c.player.lastTarget or 0)
    return table.concat(parts, ":")
  end,
}

---------------------------------------------------------------------------
-- Talents (arbre : Data/Talents/warlock.lua)
---------------------------------------------------------------------------
-- Texte de Siphon Life tiré de SIPHON_PER_SHARD : la fiche dit la valeur du module (posée ici au chargement,
-- avant toute expédition) ; en combat, Warlock.siphonText(c) dit la valeur du combat (Soul Siphon : 6), lue par
-- Combat.spellText(c) (règle de classe spellText) pour l'emplacement du sort et son infobulle.

Warlock.SIPHON_TEXT = "Surge: heal equal to the DoT on all enemies, up to %d per Soul Shard."

function Warlock.siphonText(c)
  return Warlock.SIPHON_TEXT:format(c and Warlock.perShard(c) or Warlock.SIPHON_PER_SHARD)
end

ns.Cards[Warlock.SPELL].text = Warlock.siphonText(nil)
ns.ClassRules.warlock.spellText = function(c, d)
  if d and d.id == "cataclysm" then
    return (d.spellRule:gsub("heals %d+", "heals " .. Warlock.perShard(c)))
  end
  if d and d.id == "implosion" then
    local steps = {}
    for i = 1, Warlock.IMP_CAP do steps[i] = Warlock.blast(c, i) end
    return ("Sacrifice all Imps.\nDeal %s to all.\nHeal %d per Shard, one per Imp."):format(
      table.concat(steps, "/"), Warlock.perShard(c))
  end
  if d and d.siphon then return ((d.spellRule or d.text):gsub("up to %d+", "up to " .. Warlock.perShard(c))) end
  if d then return d.spellRule or d.text end
  return Warlock.siphonText(c)
end

---------------------------------------------------------------------------
-- Cartes épiques (Data/Warlock.lua, fiche § 5)
---------------------------------------------------------------------------
-- Crochets deckHooks posés sur les fiches, src = l'épique en jeu (c.epic ou une de c.moreEpics : Card.def(src)
-- donne les nombres du palier). Aucune ne donne de Soul Shard (§ 1.2). État dans c.cls (données simples) :
--   unleashRound, unleash  actions du démon déjà faites ce round par Unleash (Demonic Empowerment) ;
--   harvest                round de la Siphon Life qui a déjà fait tiquer (Dark Harvest) ;
--   wlEpicFx               vrai pendant un DoT posé par une épique (Spread, Brimstone : sans bonus, pas un DoT de
--                          carte pour Spread).
-- Sur le ctx de la carte ou du sort (transitoire) : ctx.spread (Spread à faire à la fin de la carte), ctx.brim
-- (ennemis déjà relevés par Brimstone pour cette carte), ctx.leech (soin de Siphon Life lu par Leech).
do
  local L = ns.Language
  local Cards = ns.Cards
  L.trigger("DoT applied") -- aussi déclaré par le Prêtre (Misery)
  L.trigger("Lost Soul Shards")
  L.trigger("Soul Shards")
  L.rule("leech", { name = "Leech",
    text = "Siphon Life also gains Absorb equal to N% of its heal, overheal included." })
  L.rule("spread", { name = "Spread",
    text = "A card that applies DoT to one enemy also applies DoT N to each other enemy." })
  L.rule("unleash", { name = "Unleash",
    text = "Each Soul Shard lost to the cap makes the demon act, once per turn at most.",
    upText = "Each Soul Shard lost to the cap makes the demon act, N times per turn at most." })
  L.rule("brimstone", { name = "Brimstone", text = "Each Attack that hits an enemy with DoT raises that DoT by N." })
  L.rule("harvest", { name = "Harvest",
    text = "The first Siphon Life each turn then makes the highest enemy DoT tick.",
    upText = "The first Siphon Life each turn then makes the N highest enemy DoTs tick." })
  L.rule("mastery", { name = "Mastery", text = "End of turn with a demon in play: gain N Absorb, +1 per Soul Shard." })
  L.rule("soulburn", { name = "Soulburn", text = "Soul Shards go up to N instead of 5." })

  local function num(src, k) return Card.def(src)[k] or 0 end
  local function isSiphon(ctx) return ctx and ctx.spell and ctx.def and (ctx.def.siphon or ctx.def.id == "implosion") end

  -- DoT posé par une épique : tel quel (ni crochet « apply » ni bonus de Soul Shard, § 1.2 point 5).
  local function epicDot(c, e, n)
    if n <= 0 or e.dead or c.result then return end
    local busy = c.cls.wlEpicFx
    c.cls.wlEpicFx = true
    Combat.applyStatus(c, e, "pain", n)
    c.cls.wlEpicFx = busy
  end

  -- Carte à DoT sur une seule cible : un « Apply DoT » sans « to all » ; une carte qui en pose à tous : non.
  local function singleDot(d)
    local one = false
    for _, e in ipairs(d and d.effects or {}) do
      if e[1] == "apply" and e[2] == "pain" then
        if e.all then return false end
        if not e.self then one = true end
      end
    end
    return one
  end
  Warlock.singleDot = singleDot

  -- Soul Leech (Westfall) : soin de chaque Siphon Life (après réduction de soin, avant le plafond des PV : onHeal
  -- donne rendu + perdu), puis epicPct % de ce soin en Absorb, arrondi bas.
  Cards.soul_leech.deckHooks = {
    onHeal = function(c, src, got, over)
      local ctx = c.cardCtx
      if isSiphon(ctx) then ctx.leech = (ctx.leech or 0) + (got or 0) + (over or 0) end
    end,
    onClassSpell = function(c, src, inst, ctx)
      if c.result or not isSiphon(ctx) then return end
      local n = floor((ctx.leech or 0) * num(src, "epicPct") / 100)
      if n <= 0 then return end
      log(c, { t = "epic", id = "soul_leech" })
      stat(c, "warlock_leech_absorb", n)
      Combat.gainBlock(c, c.player, n)
    end,
  }

  -- Pandemic (Duskwood) : la carte en cours (ni copie, ni sort de classe) pose du DoT sur sa cible, et c'est une
  -- carte à cible unique : à la fin de la carte, DoT epicN sur chaque autre ennemi vivant, une fois par carte.
  Cards.pandemic.deckHooks = {
    onStatusApplied = function(c, src, unit, id, n)
      local ctx = c.cardCtx
      if id ~= "pain" or (n or 0) <= 0 or not ctx or ctx.spell or ctx.copy or c.cls.wlEpicFx then return end
      if unit == ctx.target and unit.side == "enemy" and singleDot(ctx.def) then ctx.spread = true end
    end,
    onCardPlayed = function(c, src, inst, ctx)
      if c.result or not (ctx and ctx.spread) then return end
      ctx.spread = nil
      local n = num(src, "epicN")
      local done = false
      for i = 1, #c.enemies do
        local e = c.enemies[i]
        if e ~= ctx.target and not e.dead then
          if not done then
            done = true
            log(c, { t = "epic", id = "pandemic", src = ctx.target and ctx.target.uid })
          end
          epicDot(c, e, n)
          stat(c, "warlock_spread", n)
          if c.result then return end
        end
      end
    end,
  }

  -- Demonic Empowerment (Wetlands) : Soul Shards perdus au plafond pendant un paiement (onShardLost, seule source :
  -- Warlock.payShards) : le démon agit une fois par Soul Shard, epicN fois par round au plus ; sans démon, rien
  -- (le compte du round n'est pas entamé).
  Cards.demonic_empowerment.deckHooks = {
    onShardLost = function(c, src, lost)
      if c.result or (lost or 0) <= 0 or not Warlock.demon(c) then return end
      local cls = c.cls
      local used = cls.unleashRound == c.round and (cls.unleash or 0) or 0
      local k = min(lost, num(src, "epicN") - used)
      if k <= 0 then return end
      cls.unleashRound, cls.unleash = c.round, used + k
      log(c, { t = "epic", id = "demonic_empowerment" })
      stat(c, "warlock_unleash", k)
      Warlock.demonActs(c, k)
    end,
  }

  -- Fire and Brimstone (Stranglethorn Vale) : chaque carte Attack qui touche un ennemi porteur de DoT (lu après le
  -- coup) monte ce DoT de epicN, une fois par carte et par ennemi (Rain of Fire : chaque ennemi touché).
  Cards.fire_and_brimstone.deckHooks = {
    onAttackHit = function(c, src, t, ctx)
      if c.result or not t or t.dead or t.side ~= "enemy" or (t.st.pain or 0) <= 0 then return end
      if not (ctx and ctx.def and ctx.def.type == "attack") then return end
      local seen = ctx.brim or {}
      ctx.brim = seen
      if seen[t.uid] then return end
      seen[t.uid] = true
      local n = num(src, "epicN")
      log(c, { t = "epic", id = "fire_and_brimstone", dst = t.uid })
      stat(c, "warlock_brimstone", n)
      epicDot(c, t, n)
    end,
  }

  -- Dark Harvest (Swamp of Sorrows) : après la première Siphon Life du round (le soin a lu le DoT avant), le DoT des
  -- epicN ennemis vivants au DoT le plus haut (égalité : le plus à gauche) tique tout de suite (Combat.tickDot :
  -- doublé puis moitié sous Malefic). Cibles choisies avant les tics.
  function Warlock.harvestTargets(c, n)
    local list = {}
    for i = 1, #c.enemies do
      local e = c.enemies[i]
      if not e.dead and (e.st.pain or 0) > 0 then list[#list + 1] = { e = e, i = i } end
    end
    table.sort(list, function(a, b)
      if a.e.st.pain ~= b.e.st.pain then return a.e.st.pain > b.e.st.pain end
      return a.i < b.i
    end)
    local out = {}
    for i = 1, min(n, #list) do out[i] = list[i].e end
    return out
  end

  Cards.dark_harvest.deckHooks = {
    onClassSpell = function(c, src, inst, ctx)
      if c.result or not isSiphon(ctx) then return end
      local cls = c.cls
      if cls.harvest == c.round then return end
      cls.harvest = c.round
      local list = Warlock.harvestTargets(c, num(src, "epicN"))
      if #list > 0 then log(c, { t = "epic", id = "dark_harvest" }) end
      for i = 1, #list do
        if c.result then return end
        if not list[i].dead then
          stat(c, "warlock_harvest_ticks")
          Combat.tickDot(c, list[i])
        end
      end
    end,
  }

  -- Master Demonologist (Burning Steppes) : fin du tour avec un démon en jeu (après son action) : epicN Absorb, +1
  -- par Soul Shard détenu.
  function Warlock.masteryAbsorb(c, src)
    if not Warlock.demon(c) then return 0 end
    return num(src, "epicN") + Warlock.shards(c)
  end

  Cards.master_demonologist.deckHooks = {
    onTurnEnd = function(c, src)
      if c.result then return end
      local n = Warlock.masteryAbsorb(c, src)
      if n <= 0 then return end
      stat(c, "warlock_mastery_absorb", n)
      Combat.gainBlock(c, c.player, n)
    end,
  }

  -- Dark Soul (Blackrock Mountain) : plafond des Soul Shards epicN au lieu de 5 (crochet resCap, épique en dernier :
  -- Felcloth Bag et Demonic Knowledge restent +1 au-delà).
  Cards.dark_soul.deckHooks = {
    resCap = function(c, src, v)
      local base = ns.Classes.warlock.resource.cap
      return v + num(src, "epicN") - base
    end,
  }

  -- Épique du Warlock en jeu (vue, bots) : id, source ; want = id cherché (plusieurs épiques par expédition).
  function Warlock.epic(c, want)
    local list = Combat.epicList(c)
    for i = 1, #list do
      local e = list[i]
      local d = Card.def(e)
      if d.epic and d.class == "warlock" and (not want or e.id == want) then return e.id, e end
    end
    return nil
  end

  -- Bots : compteurs du round des épiques dans la clé (Unleash, Harvest).
  local R = ns.ClassRules.warlock
  local baseKey = R.botKey
  R.botKey = function(c)
    local k = baseKey(c)
    if c.epic then
      local cls = c.cls
      if cls.harvest == c.round then k = k .. ":h" end
      if cls.unleashRound == c.round then k = k .. ":u" .. (cls.unleash or 0) end
    end
    return k
  end
end

-- Conversion finale, après calcul du coup. Partagée par la carte et son aperçu.
function ns.Warlock.afflictionDot(damage)
  if damage <= 0 then return 0 end
  return math.max(1, math.floor(damage * 0.35 + 0.5))
end
