-- Reliques des chemins secrets, distinctes des légendaires de classe.
local _, ns = ...
local C, Card, X, Rng = ns.Combat, ns.Card, ns.Expedition, ns.Rng
local L, ids = {}, {}
ns.LegendaryRelics = L

local function relic(id, def)
  def.noPool, def.rarity, def.tier = true, "legendary", 0
  ns.Declare.relic(id, def)
  ids[#ids + 1] = id
end

-- Une seule par expédition. La liste est toujours neuve et suit l'ordre de déclaration.
function L.pool(exp)
  for _, id in ipairs(exp.relics) do
    local r = ns.Relics[id]
    if r and r.rarity == "legendary" then return {} end
  end
  local pool = {}
  for i, id in ipairs(ids) do pool[i] = id end
  return pool
end

function L.offer(exp, rng, n)
  local pool, offer = L.pool(exp), {}
  for i = 1, math.min(n or 2, #pool) do
    offer[i] = table.remove(pool, Rng.int(rng, 1, #pool))
  end
  return offer
end

relic("hourglass_of_eternity", {
  name = "Hourglass of Eternity",
  text = "Next turn, repeat your first Attack or Skill for free. Skips Cast, Trap, Surge and Single use.",
  hooks = {
    onCardPlayed = function(c, src, inst, ctx)
      local s, d, t = c.relicState, ctx.def, ctx.target
      if s.hourglassId or ctx.copy or ctx.cast or d.cast or d.trap or ctx.surge or d.temporary then return end
      if d.type ~= "attack" and d.type ~= "skill" then return end
      -- Identifiants seuls, pour ne jamais partager la cible entre deux branches du bot.
      s.hourglassId, s.hourglassUp, s.hourglassUid = inst.id, inst.up, inst.uid
      if t and t.side == "enemy" then s.hourglassEnemy = t.uid end
      if t and t.side == "ally" then s.hourglassAlly = t.idx end
    end,
    onTurnStart = function(c)
      local s = c.relicState
      if not s.hourglassId then return end
      local inst = Card.new(s.hourglassId, s.hourglassUp, s.hourglassUid)
      local target
      if s.hourglassEnemy then target = C.enemyByUid(c, s.hourglassEnemy) end
      if s.hourglassAlly then target = ns.Party.unit(c, s.hourglassAlly) end
      s.hourglassId, s.hourglassUp, s.hourglassUid = nil, nil, nil
      s.hourglassEnemy, s.hourglassAlly = nil, nil
      C.copyCard(c, inst, target)
    end,
  },
})

relic("black_anvil", {
  name = "The Black Anvil",
  text = "Your first upgraded card each turn costs 1 less mana. At +3, it also draws 1 card.",
  hooks = {
    cost = function(c, src, v, d, inst)
      if inst and inst.up and c.relicState.anvilRound ~= c.round then return math.max(0, v - 1) end
      return v
    end,
    onCardCommitted = function(c, src, inst)
      if not inst.up or c.relicState.anvilRound == c.round then return end
      c.relicState.anvilRound = c.round
      if Card.level(inst) == Card.MAX_UP then C.drawCards(c, 1) end
    end,
  },
})

relic("blood_pact", {
  name = "Blood Pact",
  text = "Start a turn at 50% HP or less to gain 1 mana and heal 2 HP per card played that turn.",
  hooks = {
    onTurnStart = function(c)
      local p = c.player
      if p.hp * 2 > p.maxHp then return end
      c.relicState.bloodRound = c.round
      p.mana = p.mana + 1
      if not c.quiet then C.log(c, { t = "mana", n = 1, total = p.mana }) end
    end,
    onCardCommitted = function(c)
      if c.relicState.bloodRound == c.round then C.heal(c, c.player, 2) end
    end,
  },
})

relic("crown_of_the_fallen", {
  name = "Crown of the Fallen",
  text = "Upgrade 2 random cards, then 1 per win with 2+ kills. Excludes Epics and minions.",
  hooks = {
    onEnemyDeath = function(c, src, dead, info)
      if not info.minion then
        local s = c.relicState
        s.crownKills = (s.crownKills or 0) + 1
      end
    end,
  },
  run = {
    onPickup = function(exp)
      X.upgradeRandom(exp, 2, Rng.stream(exp.seed, "fallen_crown"))
    end,
    onCombatWon = function(exp, kind, fight, c)
      if (c.relicState.crownKills or 0) >= 2 then
        X.upgradeRandom(exp, 1, Rng.stream(fight.seed, "fallen_crown"))
      end
    end,
  },
})
