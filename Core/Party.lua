-- Compagnons du Bosquet. Les indices alliés sont stables pendant toute la zone,
-- y compris après un décès. Le soigneur (4) reste le joueur ordinaire du moteur.
local _, ns = ...
local C = ns.Combat
local P = {}
ns.Party = P

local names = { "Bear", "Cat", "Moonkin" }
local health = { 16, 10, 12 }
P.BEAR_BLOCK = 1
P.BEAR_HIT, P.CAT_HIT, P.MOON_HIT = 1, 3, 1
local HIT = { kind = "pet" }

-- Les trois premières zones enseignent le groupe. Après les Wetlands,
-- la progression suit la zone, sans cumul à chaque reprise.
local previousGrowth = { stranglethorn = 3, swamp = 5, steppes = 6, blackrock = 7 }
local growth = { stranglethorn = 4, swamp = 8, steppes = 9, blackrock = 10 }
function P.maxHp(zone, i, legacy)
  return health[i] + ((legacy and previousGrowth or growth)[zone] or 0)
end

function P.init(c, opts)
  local team = { preference = opts.preference }
  c.party = team
  for i = 1, 3 do
    local absent = opts.members and not opts.members[i] or false
    local dead = absent or (opts.dead and opts.dead[i]) or false
    local maxHp = P.maxHp(c.zone, i, not c.zoneScale)
    team[i] = { side = "ally", idx = i, uid = -i, name = names[i], dead = dead, absent = absent,
      hp = dead and 0 or maxHp, maxHp = maxHp, block = 0, st = {}, fresh = {} }
  end
end

function P.unit(c, i)
  if i == 4 then return c.player end
  if c.party and (i == 1 or i == 2 or i == 3) then return c.party[i] end
end

function P.heal(c, unit, n)
  if not unit or unit.dead or n <= 0 then return 0 end
  return C.heal(c, unit, n, true)
end

function P.block(c, unit, n)
  if unit and not unit.dead and n > 0 then C.gainBlock(c, unit, n) end
end

function P.regen(c, unit, n)
  if not unit or unit.dead or n <= 0 then return end
  -- Le joueur passe déjà par ce crochet dans Combat.applyStatus.
  if unit.side == "ally" then n = C.modify(c, "applySelf", n, "regen") end
  if n > 0 then C.applyStatus(c, unit, "regen", n) end
end

function P.mark(c, e)
  if c.party then c.party.mark = e and not e.dead and e.uid or nil end
end

function P.guard(c)
  if c.party and not c.party[1].dead then c.party.guard = true end
end

local function living(c, e)
  if e and not e.dead then return e end
  for i = 1, #c.enemies do
    if not c.enemies[i].dead then return c.enemies[i] end
  end
end

-- Un lien renforce une seule action. Plusieurs liens se cumulent. Une
-- chasse déclenchée par carte peut le consommer avant la fin du tour.
-- Le bonus de zone ne s'applique qu'au premier lien de chaque action.
function P.bondGrowth(c, unit)
  if not unit.bond and c.cls.permanentForm == "tree" then
    return 2 * ((ns.Zone.order(c.zone) or 1) - 1)
  end
  return 0
end

function P.bond(c, unit, n, aoe)
  if not unit or unit.dead then return end
  if unit == c.player then C.gainRes(c, 1, "bond") return end
  unit.bond = (unit.bond or 0) + P.bondGrowth(c, unit) + (unit.idx == 3 and aoe or n)
end

local function takeBond(c, u)
  local n = u.bond or 0
  if n > 0 then
    u.bond = nil
    if c.stats then C.zstat(c, "party_bond_" .. names[u.idx]) end
  end
  return n
end

-- Actions automatiques ou ordre supplémentaire sur la cible d'une carte.
function P.hunt(c, enemy)
  local team = c.party
  if not team or c.result then return end
  local t = enemy or (team.mark and C.enemyByUid(c, team.mark))
  if not team[1].dead then
    P.block(c, team[1], P.BEAR_BLOCK + takeBond(c, team[1]))
    C.strike(c, "bear", P.BEAR_HIT, living(c, t), "party_attack", nil, HIT)
  end
  if not c.result and not team[2].dead then
    t = living(c, t)
    if t then
      local n = P.CAT_HIT + takeBond(c, team[2]) + ((t.st.pain or 0) > 0 and 2 or 0)
      C.strike(c, "cat", n, t, "party_attack", nil, HIT)
    end
  end
  if not c.result and not team[3].dead then
    C.strike(c, "moonkin", P.MOON_HIT + takeBond(c, team[3]), "all", "party_attack", nil, HIT)
  end
end

function P.preference(e)
  local move = C.moveOf(e.id, e.intent)
  local def = ns.Enemies[e.id]
  local prefs = def.preferences or P.moves[e.id]
  local pref = (prefs and prefs[e.intent]) or (move and move.preference) or def.preference or P.roles[e.id] or "melee"
  if pref == "melee" and e.partyPreference then return e.partyPreference end
  return pref
end

local function choose(team, preference)
  if preference == "shooter" then return 4 end
  local pick
  for i = 1, 3 do
    local u = team[i]
    if not u.dead then
      if preference ~= "predator" then return i end
      -- Le premier de la ligne garde la priorité en cas d'égalité.
      if not pick or u.hp * pick.maxHp < pick.hp * u.maxHp then pick = u end
    end
  end
  return pick and pick.idx or 4
end

-- Figer le choix au moment de l'annonce, avant les soins. Un changement de
-- cible imposé par une autre intention appelle de nouveau cette fonction.
function P.announce(c, e)
  e.partyPreference = c.party.preference
  e.partyTarget = choose(c.party, P.preference(e))
end

-- Journal éphémère de la seule copie utilisée par la prévision.
function P.record(c, e, idx, n)
  local trace = c.partyTrace
  if not trace then return end
  local _, k = C.enemyByUid(c, e.uid)
  if not k then return end
  if not trace.targets[k] then trace.targets[k], trace.damage[k] = {}, {} end
  local targets, damage = trace.targets[k], trace.damage[k]
  if not damage[idx] then targets[#targets + 1] = idx end
  damage[idx] = (damage[idx] or 0) + n
end

-- Un seul détournement par ordre de garde. Une rafale ne change jamais de cible.
-- Si le joueur est visé, rendre la main au chemin ordinaire (Parry, interruption…).
function P.attack(c, e, a, announced)
  local team = c.party
  local pref = announced and P.preference(e) or ns.Enemies[e.id].preference or P.roles[e.id] or "melee"
  local targets = {}
  if pref == "sweep" then
    for i = 1, 3 do if not team[i].dead then targets[#targets + 1] = i end end
    if #targets == 0 then return false end
  else
    local idx = announced and e.partyTarget
    if not idx or P.unit(c, idx).dead then idx = choose(team, pref) end
    if idx ~= 1 and team.guard and not team[1].dead then
      idx, team.guard = 1, nil
      if c.tally then c.tally.partyGuard = (c.tally.partyGuard or 0) + 1 end
    end
    if idx == 4 then return false end
    targets[1] = idx
  end
  -- Les prévisions n'ont pas de statistiques. Distinguer une frappe
  -- mortelle à pleine vie et une rafale entière sur la même cible.
  local full
  if c.stats then
    full = {}
    for _, idx in ipairs(targets) do
      full[idx] = team[idx].hp == team[idx].maxHp
      if full[idx] then C.zstat(c, "party_full_" .. (c.zone or "other")) end
    end
  end
  for _ = 1, (a.times or 1) do
    for j = 1, #targets do
      local unit = team[targets[j]]
      if not unit.dead then
        local n = C.calcDamage(c, e, unit, C.enemyBase(c, e, a))
        n = math.ceil(n / #targets)
        if c.partyTrace then P.record(c, e, unit.idx, n) end
        local before = unit.hp
        C.dealDamage(c, e, unit, n)
        if full and unit.dead then
          local zone = c.zone or "other"
          C.zstat(c, "party_lost_" .. zone)
          if full[unit.idx] then
            C.zstat(c, (before == unit.maxHp and "party_oneshot_" or "party_burst_") .. zone)
          end
        end
      end
    end
  end
  return true
end

-- Résoudre exactement les deux phases sur une copie (incluant DoT, interruptions,
-- pièges, morts, invocations et fin anticipée). Aucun tirage dans le vrai combat.
function P.preview(c)
  if not c.party then return end
  local clone = C.clone(c)
  local t = { hp = {}, targets = {}, damage = {} }
  clone.partyTrace = t
  for i = 1, #clone.enemies do t.targets[i], t.damage[i] = {}, {} end
  if not clone.result and clone.phase == "player" then
    C.endPlayerTurn(clone)
    if not clone.result then C.enemyPhase(clone) end
  end
  for i = 1, 4 do t.hp[i] = P.unit(clone, i).hp end
  return t
end
