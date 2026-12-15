-- Itinéraires, relecture et sept règles locales. LuaJIT et Lua 5.1.
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local X, R, C, U, Save = ns.Expedition, ns.Roads, ns.Combat, ns.Util, ns.Save
local count = 0
local function check(ok, why)
  count = count + 1
  assert(ok, why or ("contrôle " .. count))
end
local function act(exp, ...)
  local ok, why = X.act(exp, { ... })
  check(ok, exp.phase .. " / " .. tostring(why))
end
local function resume(exp)
  check(Save.validateExpedition(exp))
  return U.copy(exp)
end
local function gate(zone, seed, skip)
  local exp = X.new({ seed = seed, zone = zone, lastZone = zone, quest = false, mode = "mythic" })
  check(not R.gate(exp))
  local a = exp.map.start[1]
  exp.node, exp.floor = exp.map.nodes[a].next[1], 2
  exp.path, exp.skip = { a, exp.node }, skip
  while not R.gate(exp) and exp.floor < 6 do
    exp.node = X.nextNodes(exp)[1]
    exp.floor, exp.skip = exp.map.nodes[exp.node].floor, nil
  end
  return exp, R.gate(exp)
end
local function fight(exp)
  for _, e in ipairs(exp.combat.enemies) do if not e.dead then C.kill(exp.combat, e) end end
  act(exp, "endTurn")
  check(exp.phase == "reward")
end

-- Le passage se trouve toujours sur une des sorties jouables, même avec une
-- seule option. Le détour conserve la topologie et peut être refusé.
for zone, site in pairs(R.secrets) do
  for seed = 1, 25 do
    local exp, id = gate(zone, seed)
    check(id and U.indexOf(X.nextNodes(exp), id), zone .. " " .. seed)
    check(not U.indexOf(X.eventPool(exp), site.event))
    local road = U.copy(exp)
    road.secretAvailable = nil
    act(road, "path", id)
    act(exp, "path", id)
    check(exp.phase == "event" and exp.event.id == site.event and not R.gate(exp))
    check(X.eventText(exp):find(ns.Enemies[site.escort].name, 1, true))
    local opts = X.eventOptions(exp)
    check(#opts == 3 and opts[1].relic ~= opts[2].relic and not opts[3].relic)
    check(ns.Events[site.event].choices[1].label == "First relic")
    local alt = resume(exp)
    act(alt, "choose", 3)
    check(alt.fight.seed == road.fight.seed and alt.fight.kind == road.fight.kind)
    check(table.concat(alt.fight.encounter) == table.concat(road.fight.encounter))
    check(alt.fight.reward.relic == road.fight.reward.relic and alt.rng.loot.s == road.rng.loot.s)
    local i = seed % 2 + 1
    exp = resume(exp)
    local lastElite = exp.lastEnc.elite
    act(exp, "choose", i)
    check(exp.lastEnc.elite == lastElite, "a guardian does not consume an ordinary elite")
    check(exp.combat.zs.mythic and exp.combat.zs["roads_" .. zone])
    check(exp.fight.kind == "elite" and exp.fight.pool == "secret" and exp.fight.encounter[1] == site.group[1])
    check(#exp.combat.enemies == 3 and exp.combat.enemies[3].id == site.escort)
    local relic = opts[i].relic
    check(exp.fight.reward.relic == relic and not U.indexOf(exp.relics, relic))
    exp = resume(exp)
    if seed == 1 then
      C.kill(exp.combat, exp.combat.player)
      act(exp, "endTurn")
      check(exp.result == "lost" and not U.indexOf(exp.relics, relic))
    else
      fight(exp)
      check(U.indexOf(exp.relics, relic) and #ns.LegendaryRelics.pool(exp) == 0)
      act(exp, "leave")
      check(exp.phase == "map" and exp.node == id and not R.gate(exp))
      check(table.concat(X.nextNodes(exp)) == table.concat(exp.map.nodes[id].next))
    end
  end
  local exp, id = gate(zone, 12, 1)
  check(id ~= nil)
  act(exp, "path", id)
  check(exp.phase == "event" and exp.event.id == site.event and not exp.skip)
end

-- WANTED doit rester attachée aux élites de la route. Le gardien ne
-- devient jamais la cible de l'affiche, même si la couronne est sur une élite.
for _, kind in ipairs({ "elite", "combat" }) do
  local exp, id = gate("duskwood", 12)
  for _, other in ipairs(X.nextNodes(exp)) do exp.map.nodes[other].kind = "combat" end
  exp.map.nodes[id].kind = kind
  id = R.gate(exp)
  local wanted = X.EFFECTS.wanted
  local roll = wanted.roll(exp, exp.rng.events)
  wanted.apply(exp, nil, roll)
  local bounty = exp.zs.duskwood.wanted
  act(exp, "path", id)
  local keep = resume(exp)
  local label = X.eventOptions(keep)[3].outcome
  check((label:find(bounty.name, 1, true) ~= nil) == (kind == "elite"))
  act(keep, "choose", 3)
  check((keep.fight.wanted == true) == (kind == "elite"))
  check((keep.zs.duskwood.wanted == nil) == (kind == "elite"))
  act(exp, "choose", 1)
  check(not exp.fight.wanted and not exp.fight.reward.wanted and exp.zs.duskwood.wanted == bounty)
  check(exp.fight.encounter[1] == "bell_keeper" and exp.combat.enemies[1].id == "bell_keeper")
  fight(exp)
  check(not exp.stats.wanted or exp.stats.wanted == 0)
  act(exp, "leave")
  exp = resume(exp)
  local nx = X.nextNodes(exp)[1]
  exp.map.nodes[nx].kind = "elite"
  act(exp, "path", nx)
  check(exp.fight.wanted and exp.fight.reward.wanted and not exp.zs.duskwood.wanted)
  check(ns.Enemies[exp.fight.encounter[1]].name == bounty.name)
end

-- Les 21 associations sont disponibles. La nouvelle option est figée dans
-- l'enregistrement et absente du rejeu d'une ancienne expédition.
local seen = {}
for i = 1, 250 do
  local opts = { seed = i, class = "mage" }
  local exp = X.new(opts)
  local key = exp.secretZone .. exp.weatherZone
  seen[key] = true
  if i == 1 then
    local rec = ns.Record.begin({}, exp, opts)
    local again = ns.Record.newExp(rec)
    check(again.secretZone == exp.secretZone and again.weatherZone == exp.weatherZone)
    rec.start.roads = nil
    local old = ns.Record.newExp(rec)
    check(not old.roads and not old.weatherZone and not old.secretZone)
    X.startFight(old, "combat")
    check(not old.combat.zs or not old.combat.zs.roads_westfall)
  end
end
for site in pairs(R.secrets) do
  for zone in pairs(R.weather) do check(seen[site .. zone], site .. "/" .. zone) end
end

-- Les règles doivent survivre au clonage et s'éteindre au passage de zone.
for _, zone in ipairs(ns.Zone.ORDER) do
  local exp = X.new({ seed = 73, zone = zone, lastZone = zone, quiet = true })
  check(R.phenomenon(exp) == R.weather[zone])
  X.startFight(exp, "boss")
  check(exp.combat.zs["roads_" .. zone])
  local c = C.new({ class = "priest", seed = 2, hp = 42, maxHp = 70, zone = zone,
    kind = "combat", phenomenon = true, encounter = { "gnoll", "gnoll", "gnoll" },
    deck = { { id = "smite" }, { id = "inner_fire" } } })
  local copy = C.clone(c)
  check(copy.zs["roads_" .. zone] ~= c.zs["roads_" .. zone])
  local p, e = c.player, c.enemies[1]
  if zone == "westfall" then
    check(p.block == 4 and e.block == 4)
    C.endTurn(c)
    check(p.block == 0)
  elseif zone == "duskwood" then
    local function play(id) C.fire(c, "onCardCommitted", ns.Card.new(id), ns.Cards[id]) end
    play("smite")
    check(p.block == 0)
    play("inner_fire")
    play("smite")
    check(p.block == 5)
  elseif zone == "wetlands" then
    C.endTurn(c)
    check(c.round == 2 and p.block == 6 and e.block == 3)
  elseif zone == "stranglethorn" then
    local mana = p.mana
    C.kill(c, e)
    C.kill(c, c.enemies[2])
    check(p.mana == mana + 1)
  elseif zone == "swamp" then
    c.round, e.hp = 3, 10
    C.fire(c, "onTurnStart")
    check(p.hp == 46 and e.hp == 14)
  elseif zone == "steppes" then
    local mana = p.mana
    c.round = 3
    C.fire(c, "onTurnStart")
    check(p.mana == mana + 1 and e.st.force == 1)
  elseif zone == "blackrock" then
    local n = #c.hand
    c.draw = { ns.Card.new("smite"), ns.Card.new("smite") }
    for _ = 1, 2 do C.fire(c, "onCardCommitted", ns.Card.new("smite", true), ns.Cards.smite) end
    check(#c.hand == n + 1)
  end
end
-- Les coups annoncés et portés utilisent la même lumière. La perte d'un
-- allié ajoute de la Force, mais seule la lanterne éteint le bonus mythique.
for _, mode in ipairs({ "normal", "heroic", "mythic" }) do
  local c = C.new({ class = "priest", mode = mode, seed = 1, zone = "duskwood", kind = "elite",
    hp = 90, maxHp = 90, encounter = { "bell_keeper", "grave_lantern", "hollow_hound" },
    deck = { { id = "smite" } } })
  local keeper = c.enemies[1]
  local bonus = mode == "mythic" and 7 or 0
  check(C.intentInfo(c, keeper).damage == 7 + bonus)
  local alt = C.clone(c)
  C.kill(alt, alt.enemies[3])
  check(C.intentInfo(alt, alt.enemies[1]).damage == 10 + bonus)
  C.kill(c, c.enemies[2])
  check(C.intentInfo(c, keeper).damage == 10)
  C.kill(c, c.enemies[3])
  check(C.intentInfo(c, keeper).damage == 13)
  C.endTurn(c)
  check(c.player.hp == 77 and C.intentInfo(c, keeper).cast)
  check(C.intentInfo(c, keeper).damage == 21)
end
local exp = X.new({ seed = 7 })
exp.weatherZone = "westfall"
X.enterZone(exp, "duskwood")
check(not R.phenomenon(exp))
print(count, "ALL PASS")
