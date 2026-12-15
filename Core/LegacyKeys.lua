-- Compatibilité des combats déjà sauvegardés et des enregistrements à clé.
-- Le menu et Meta.expeditionOpts ne proposent plus de nouvelle clé.
local _, ns = ...
local Meta = ns.Meta
local floor, max, min = math.floor, math.max, math.min

-- Affixes mythiques (cumulatifs : la clé +N active les affixes 1..N)
---------------------------------------------------------------------------
-- hooks : crochets de combat (même forme que ceux des bibelots, src = id de l'affixe).
-- run   : crochets d'expédition (même forme que relic.run).
ns.Affixes = ns.Affixes or {}
local A = ns.Affixes
Meta.MAX_KEY = 5
Meta.AFFIX_ORDER = { "fortified", "tyrannical", "bolstering", "necrotic", "famine" }

-- Intensité des affixes, réglée par la simulation (bot heuristique, acte 1, 2 000 à
-- 3 000 expéditions) pour perdre environ 5 points de victoire par niveau. Le boss est le
-- seul vrai verrou de l'acte 1 : +20 % sur VanCleef coûtait 57 points, d'où un bonus de
-- boss plus faible et des boss exclus de Galvanisant (comme en jeu). À re-mesurer quand
-- l'équilibrage des combats change (Sim/sim.lua runner=expedition key=N, docs/expedition.md).
Meta.AFFIX = {
  fortified = { hp = 0.12 },                      -- ennemis normaux : PV
  tyrannical = { eliteHp = 0.05, eliteDamage = 0.05, bossHp = 0.03, bossDamage = 0 },
  bolstering = { force = 1 },                      -- Force donnée aux survivants (hors boss)
  necrotic = { step = 0.05, cap = 6 },             -- soins −5 % par coup reçu, −30 % au plus
  famine = { rest = 0.20 },                        -- fraction soignée au feu de camp
}
local P = Meta.AFFIX

local function scale(v, f) return floor(v * (1 + f) + 0.5) end
local function pct(f) return floor(f * 100 + 0.5) end

A.fortified = {
  name = "Fortified", level = 1,
  text = ("Normal enemies: +%d%% HP."):format(pct(P.fortified.hp)),
  hooks = {
    enemyHp = function(c, src, v, def)
      if def.elite or def.boss then return v end
      return scale(v, P.fortified.hp)
    end,
  },
}

A.tyrannical = {
  name = "Tyrannical", level = 2,
  text = ("Elites: +%d%% HP and damage. Bosses: +%d%% HP%s.")
    :format(pct(P.tyrannical.eliteHp), pct(P.tyrannical.bossHp),
      P.tyrannical.bossDamage > 0 and (" and +%d%% damage"):format(pct(P.tyrannical.bossDamage)) or ""),
  hooks = {
    enemyHp = function(c, src, v, def)
      if def.boss then return scale(v, P.tyrannical.bossHp) end
      if def.elite then return scale(v, P.tyrannical.eliteHp) end
      return v
    end,
    enemyDamage = function(c, src, v, enemy)
      local def = ns.Enemies[enemy.id]
      if def.boss then return scale(v, P.tyrannical.bossDamage) end
      if def.elite then return scale(v, P.tyrannical.eliteDamage) end
      return v
    end,
  },
}

A.bolstering = {
  name = "Bolstering", level = 3,
  text = ("When an enemy dies, the others gain %d Strength (except bosses)."):format(P.bolstering.force),
  hooks = {
    onEnemyDeath = function(c, src, dead)
      for i = 1, #c.enemies do
        local o = c.enemies[i]
        if o ~= dead and not o.dead and not o.boss then
          ns.Combat.applyStatus(c, o, "force", P.bolstering.force)
        end
      end
    end,
  },
}

ns.Statuses.necrotic = { name = "Necrotic", affix = true,
  text = ("Healing received reduced by %d%% per stack (max %d), until the end of combat.")
    :format(pct(P.necrotic.step), P.necrotic.cap) }

A.necrotic = {
  name = "Necrotic", level = 4,
  text = ("Each hit taken reduces healing by %d%% (up to %d%%) until the end of combat.")
    :format(pct(P.necrotic.step), pct(P.necrotic.step * P.necrotic.cap)),
  hooks = {
    onPlayerHit = function(c, src, enemy, loss)
      if (c.player.st.necrotic or 0) < P.necrotic.cap then ns.Combat.applyStatus(c, c.player, "necrotic", 1) end
    end,
    heal = function(c, src, v)
      local n = c.player.st.necrotic or 0
      if n <= 0 then return v end
      return floor(v * max(0, 1 - P.necrotic.step * n) + 0.5)
    end,
  },
}

A.famine = {
  name = "Famine", level = 5,
  text = ("Campfires only heal %d%% of HP."):format(pct(P.famine.rest)),
  run = {
    restFraction = function(exp, v) return min(v, P.famine.rest) end,
  },
}

function Meta.affixesFor(key)
  local list = {}
  for i = 1, min(key or 0, #Meta.AFFIX_ORDER) do list[i] = Meta.AFFIX_ORDER[i] end
  return list
end
