-- Routes des nouvelles expéditions. La carte et ses tirages restent indépendants.
local _, ns = ...
local X, Rng = ns.Expedition, ns.Rng
local R = { groups = {}, secrets = {}, weather = {}, stories = {} }
ns.Roads = R

function R.prepare(exp)
  if not exp.roads then return end
  if exp.act == 1 then
    local zones, sites = {}, {}
    local first = ns.Zone.order(exp.startZone)
    if not first then return end
    for i = first, first + exp.acts - 1 do
      local zone = ns.Zone.ORDER[i]
      if R.weather[zone] then zones[#zones + 1] = zone end
      if R.secrets[zone] then sites[#sites + 1] = zone end
    end
    if #sites > 0 then exp.secretZone = sites[Rng.int(Rng.stream(exp.seed, "secret"), 1, #sites)] end
    -- Deux flux Park-Miller au même rang sont corrélés. Décaler les
    -- tirages pour que chaque passage voie les sept phénomènes possibles.
    local weather = Rng.stream(exp.seed, "weather")
    Rng.next(weather)
    if #zones > 0 then exp.weatherZone = zones[Rng.int(weather, 1, #zones)] end
  end
  exp.secretAvailable = exp.zone == exp.secretZone and #ns.LegendaryRelics.pool(exp) >= 2 or nil
end

function R.phenomenon(exp)
  if exp.zone ~= exp.weatherZone then return end
  local story = R.stories[exp.zone]
  return story and story[exp.weatherChoice] or R.weather[exp.zone]
end

-- Le joueur a déjà vu le phénomène en action. Attendre la sortie de case
-- (butin et éventuelles suites compris), même si un vol a sauté l'étape 2.
function R.tellStory(exp)
  if not exp.weatherStories or exp.zone ~= exp.weatherZone or not exp.path or #exp.path ~= 2 then return end
  local story = R.stories[exp.zone]
  if not story or exp.seenEvents[story.id] then return end
  X.openEvent(exp, story.id)
  return true
end

X.EFFECTS.weatherChoice = {
  apply = function(exp, e) exp.weatherChoice = e[2] end,
}

function R.epilogue(exp)
  if exp.zone == exp.weatherZone and exp.weatherChoice then
    local branch = R.phenomenon(exp)
    return branch and branch.ending
  end
end

-- Le premier embranchement avec un combat accessible après deux étapes.
-- L'entrée partage la case et les sorties de ce combat. Aucune quête déplacée.
function R.gate(exp)
  if not exp.secretAvailable or exp.floor < 2 then return end
  local fallback
  for _, id in ipairs(X.nextNodes(exp)) do
    local kind = exp.map.nodes[id].kind
    if kind == "elite" then return id end
    if kind == "combat" and not fallback then fallback = id end
  end
  return fallback
end

function R.offer(exp)
  local loot = Rng.stream(exp.seed, "secret:relics")
  Rng.next(loot)
  Rng.next(loot)
  return ns.LegendaryRelics.offer(exp, loot, 2)
end

function R.guardians(exp)
  local site = R.secrets[exp.zone]
  return exp.mode == "mythic" and site.mythic or site.group
end

X.EFFECTS.secret = {
  apply = function(exp, e, _, ctx)
    local id = exp.event.offer[e[2]]
    local k = exp.map.nodes[exp.node].kind
    if id then
      local reward = X.rollReward(exp, "elite")
      reward.relic = id
      -- Une élite imposée par la carte (WANTED) ne peut remplacer le
      -- gardien. Le genre conserve les règles et le butin des élites.
      ctx.follow = { kind = "fight", fight = "elite", pool = "secret", reward = reward,
        extra = { group = R.guardians(exp) } }
    else
      ctx.follow = { kind = "fight", fight = k }
    end
  end,
}

-- Sac sans remise pour chaque difficulté. Les groupes imposés (quêtes,
-- embuscades, gardiens) et les boss n'en consomment aucune entrée.
function R.draw(exp, pool, rng, list)
  local additions = R.groups[exp.zone] and R.groups[exp.zone][pool]
  if additions then
    list = ns.Util.copyArr(list)
    for _, group in ipairs(additions) do list[#list + 1] = group end
  end
  local state = X.zoneState(exp)
  state.bags = state.bags or {}
  local bag = state.bags[pool]
  if not bag or #bag == 0 then
    bag = {}
    for i = 1, #list do bag[i] = i end
    state.bags[pool] = bag
    local prev = exp.lastEnc[pool]
    if prev and #bag > 1 then
      bag[prev], bag[#bag] = bag[#bag], bag[prev]
      return list, table.remove(bag, Rng.int(rng, 1, #bag - 1))
    end
  end
  return list, table.remove(bag, Rng.int(rng, 1, #bag))
end
