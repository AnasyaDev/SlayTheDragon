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
    local parts = { c.cls.hpRest or 0 }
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
ns.ClassRules.warlock.spellText = function(c) return Warlock.siphonText(c) end
