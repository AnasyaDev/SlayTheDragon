-- Défi optionnel après une victoire héroïque. Aucun lien avec les anciennes clés.
-- L'absorption vient des règles ordinaires. Une garde brisée reste neutralisée jusqu'au prochain déclenchement.
local _, ns = ...
local C, ZR = ns.Combat, ns.ZoneRule
local M = {
  loss = 15, interval = 2, elite = 150,
  health = { westfall = 115, duskwood = 225, wetlands = 300, stranglethorn = 165,
    swamp = 125, steppes = 170, blackrock = 170 },
  alternate = { mirejaw = 280, gloomfang = 220, hollowroot = 225, ashenwing = 185 },
  damage = { nekrosh = 130, mirejaw = 130, gloomfang = 110, hollowroot = 140 },
}
ns.Mythic = M
function M.shield(zone)
  return 10 + 5 * ((ns.Zone.order(zone) or 1) - 1)
end

function M.bossHealth(zone, id)
  return M.alternate[id] or M.health[zone]
end

M.text = ("Every %d turns, the enemy with the highest max HP gains Absorb. Remove it or hit that enemy's HP by turn end, or lose %d HP."):format(M.interval, M.loss)
M.description = "Heroic rules and rewards. Elites and bosses have more HP and use Dread Ward. Some bosses hit harder. " .. M.text

function M.target(c)
  local z = c.zs and c.zs.mythic
  local e = z and not z.broken and z.uid and C.enemyByUid(c, z.uid)
  if e and not e.dead and e.block > 0 then return e end
end

ZR.define("mythic", {
  always = function(o)
    return o and o.mode == "mythic" and (o.kind == "elite" or o.kind == "boss")
  end,
  hooks = {
    -- Comme les PV, les dégâts du boss sont fixés à l'entrée en combat.
    -- Un combat sauvegardé avant ce réglage conserve ses dégâts d'origine.
    onCombatStart = function(c, z)
      if c.kind ~= "boss" then return end
      for _, e in ipairs(c.enemies) do
        if M.damage[e.id] then
          z.bossUid, z.damage = e.uid, M.damage[e.id]
          return
        end
      end
    end,
    enemyDamage = function(c, z, v, enemy)
      if z.damage and enemy.uid == z.bossUid then return math.floor(v * z.damage / 100 + 0.5) end
      return v
    end,
    enemyHp = function(c, z, v, def)
      local pct = c.kind == "elite" and M.elite
      if def.boss then
        local groups = ns.Encounters[c.zone] and ns.Encounters[c.zone].boss
        local alt = groups and groups[2] and groups[2][1]
        pct = M.bossHealth(c.zone, alt and def == ns.Enemies[alt] and alt)
      end
      return pct and math.floor(v * pct / 100 + 0.5) or v
    end,
    onTurnStart = function(c, z)
      z.uid, z.broken = nil, nil
      if c.round % M.interval ~= 0 or c.result then return end
      local target
      for _, e in ipairs(c.enemies) do
        if not e.dead and (not target or e.maxHp > target.maxHp) then target = e end
      end
      if target then
        z.uid = target.uid
        ZR.float(c, z.uid, "Dread Ward", "defendText")
        C.gainBlock(c, target, M.shield(c.zone))
        C.zstat(c, "dreadWards")
      end
    end,
    -- La perforation (notamment Deadeye Shot) atteint les PV sans consommer
    -- l'Absorb. Le tour est aussi validé si un changement de phase la recrée.
    onEnemyDamaged = function(c, z, enemy, loss)
      if z.uid == enemy.uid and (loss > 0 or enemy.block == 0) then z.broken = true end
    end,
    -- Après les actions automatiques (compagnons, cartes en main), avant la riposte.
    onHandEnd = function(c, z)
      if M.target(c) then
        C.zstat(c, "dreadWardFailed")
        C.loseHp(c, M.loss, "dread_ward")
      end
      z.uid = nil
    end,
  },
})
