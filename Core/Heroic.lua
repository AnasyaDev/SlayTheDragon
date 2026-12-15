-- Les règles héroïques partagent les crochets de combat des zones. Seul l'état z du
-- combat est sauvegardé. Aucune modification des fiches de boss du mode normal.
local _, ns = ...
local Combat, ZR = ns.Combat, ns.ZoneRule
local H = {}
ns.Heroic = H

function H.rule(zone, id)
  local rule = H.rules[zone]
  if rule and rule.boss == id then return rule end
  local alternate = H.alternate[id]
  if alternate and alternate.zone == zone then return alternate end
end

local function living(c, z)
  if c.result or not z.uid then return end
  local e = Combat.enemyByUid(c, z.uid)
  if e and not e.dead then return H.rule(c.zone, e.id), e end
end

local function active(c, z)
  local rule, e = living(c, z)
  if e and (e.st.stunned or 0) == 0 then return rule, e end
end

-- Un seul calcul pour le déclenchement et le compteur affiché avant de jouer.
function H.count(c, rule)
  if rule.cardType then return c.turn.byType[rule.cardType] or 0 end
  return c.turn.played
end

local function announce(c, e, rule)
  ZR.float(c, e.uid, rule.name, "attackText")
  Combat.zstat(c, "heroicReactions")
end

ZR.define("heroic", {
  always = function(opts)
    return opts and ns.Meta.isHeroic(opts.mode) and opts.kind == "boss" and H.rules[opts.zone] ~= nil
  end,
  init = function(c, z)
    for _, e in ipairs(c.enemies) do
      if e.boss and H.rule(c.zone, e.id) then z.uid = e.uid break end
    end
  end,
  hooks = {
    onTurnStart = function(c, z)
      z.last = nil
      local rule, e = active(c, z)
      if rule and rule.start and rule.start(c, e, z) ~= false then announce(c, e, rule) end
    end,
    -- Les contres du joueur restent acquis même si le boss est étourdi.
    onEnemyDeath = function(c, z, dead)
      local rule, e = living(c, z)
      if rule and rule.death then rule.death(c, e, z, dead) end
    end,
    onEnemyPhase = function(c, z, unit)
      if unit.uid ~= z.uid then return end
      local rule = H.rule(c.zone, unit.id)
      if rule.phase then rule.phase(c, unit, z) end
    end,
    onClassSpell = function(c, z, inst)
      local rule, e = active(c, z)
      if rule and rule.spell and rule.spell(c, e, z, inst) then announce(c, e, rule) end
    end,
    onHeal = function(c, z)
      local ctx = c.cardCtx
      if not ctx or ctx.potion or ctx.copy then return end
      local rule, e = active(c, z)
      if rule and rule.heal and rule.heal(c, e, z) then announce(c, e, rule) end
    end,
    onCardCommitted = function(c, z, inst, d, target)
      local rule, e = living(c, z)
      if not rule then return end
      if rule.prepare then rule.prepare(c, e, z, d, target) end
      if (e.st.stunned or 0) > 0 or not rule.react or (rule.cardType and rule.cardType ~= d.type) then return end
      if rule.every then
        local n = H.count(c, rule)
        if n ~= rule.every and not (rule.repeatable and n % rule.every == 0) then return end
      end
      if rule.safe and rule.safe(c, e, z) then return end
      if not rule.trigger or rule.trigger(c, d, e, z) then
        announce(c, e, rule)
        rule.react(c, e, z)
      end
    end,
  },
})
