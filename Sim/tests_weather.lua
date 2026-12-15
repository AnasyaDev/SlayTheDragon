-- Règles des phénomènes après le choix, relecture et reprise à chaque étape.
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local X, R, C, U = ns.Expedition, ns.Roads, ns.Combat, ns.Util
local n = 0
local function check(ok, why)
  n = n + 1
  assert(ok, why or ("contrôle " .. n))
end
local function act(exp, ...)
  local ok, err = X.act(exp, { ... })
  check(ok, exp.phase .. " " .. tostring(err))
end
local function resume(exp)
  check(ns.Save.validateExpedition(exp))
  return U.copy(exp)
end
local function twoStages(e)
  for turn = 1, 2 do
    local nextId = X.nextNodes(e)[1]
    e.map.nodes[nextId].kind = "combat"
    act(e, "path", nextId)
    check(e.combat.zs["roads_" .. e.zone])
    for _, foe in ipairs(e.combat.enemies) do C.kill(e.combat, foe) end
    act(e, "endTurn")
    check(e.phase == "reward")
    act(e, "leave")
    if turn == 1 then check(e.phase == "map") end
  end
end

for _, zone in ipairs(ns.Zone.ORDER) do
  local opts = { class = "priest", zone = zone, lastZone = zone, seed = 121, quest = false }
  local e = X.new(opts)
  local story = assert(R.stories[zone])
  check(e.weatherZone == zone and not U.indexOf(X.eventPool(e), story.id))
  local rec = ns.Record.begin({}, e, opts)
  check(ns.Record.newExp(rec).weatherStories)
  rec.start.weatherStories = nil
  local old = ns.Record.newExp(rec)
  twoStages(old)
  check(old.phase == "map" and not old.weatherStories)
  twoStages(e)
  check(e.phase == "event" and e.event.id == story.id and #X.eventOptions(e) == 3)
  for i = 1, 3 do
    local x = resume(e)
    act(x, "choose", i)
    check(x.event.result ~= "" and x.phase == "event")
    x = resume(x)
    act(x, "leave")
    check(x.phase == "map" and x.stats.cleared == 2 and #x.path == 2 and x.node == old.node)
    for k, rng in pairs(x.rng) do check(rng.s == old.rng[k].s, zone .. "/" .. k) end
    local b = story[x.weatherChoice]
    check(b and R.phenomenon(x) == b and R.epilogue(x) == b.ending)
    check(X.eventPool(x)[1] == X.eventPool(old)[1] and R.gate(x) == R.gate(old))
    if i == 3 then check(not b.rule and b.text == R.weather[zone].text) end
    X.startFight(x, "boss")
    x = resume(x)
    local rule = b.rule or "roads_" .. zone
    check(x.combat.zs[rule] and (i == 3 or not x.combat.zs["roads_" .. zone]))
    check(C.clone(x.combat).zs[rule] ~= x.combat.zs[rule])
    check(not R.tellStory(x))
    if zone ~= "blackrock" then
      X.enterZone(x, ns.Zone.next(zone))
      check(not R.phenomenon(x) and not R.epilogue(x))
      X.startFight(x, "combat")
      check(not ns.ZoneRule.active(x.combat, rule))
    end
  end
end

-- Une rencontre liée sur la deuxième case conserve sa suite et son résultat.
-- La décision locale arrive seulement après la sortie de cette rencontre.
do
  local e = X.new({ seed = 25, class = "priest", quest = false })
  e.weatherZone = "westfall"
  local a = e.map.start[1]
  e.node, e.floor, e.path, e.nodeCleared = a, 1, { a }, true
  local b = X.nextNodes(e)[1]
  e.map.nodes[b].kind = "event"
  for _, other in ipairs(X.eventPool(e)) do
    if other ~= "road_cart" then e.seenEvents[other] = true end
  end
  act(e, "path", b)
  check(e.event.id == "road_cart")
  act(e, "choose", 1)
  check(e.event.id == "road_cart" and e.event.result ~= "")
  act(e, "leave")
  check(e.event.id == "weather_westfall")
  act(e, "choose", 1)
  act(e, "leave")
  X.enterZone(e, "duskwood")
  act(e, "continue")
  check(e.event.id == "road_cart_stall" and not R.phenomenon(e))
end

-- Le raccourci de la première étape décale la décision après la troisième.
do
  local e = X.new({ seed = 26, zone = "westfall", lastZone = "westfall", quest = false })
  local a = e.map.start[1]
  e.node, e.floor, e.path, e.nodeCleared, e.skip = a, 1, { a }, true, 1
  local id = X.nextNodes(e)[1]
  e.map.nodes[id].kind = "merchant"
  act(e, "path", id)
  act(e, "leave")
  check(e.floor == 3 and e.event.id == "weather_westfall")
  act(e, "choose", 3)
  act(e, "leave")
  check(e.phase == "map" and #e.path == 2)
end

local function fight(zone, key)
  local deck = {}
  for i = 1, 12 do deck[i] = { id = "smite" } end
  local c = C.new({ class = "priest", seed = 2, hp = 42, maxHp = 70, zone = zone,
    kind = "combat", phenomenon = true, weatherRule = R.stories[zone][key].rule,
    encounter = { "gnoll", "gnoll", "gnoll" }, deck = deck })
  return c, c.player, c.enemies[1]
end
local function play(c, id, up)
  c.turn.played = c.turn.played + 1
  C.fire(c, "onCardCommitted", ns.Card.new(id, up), ns.Cards[id])
end
local function turn(c, round)
  c.round, c.turn.played, c.player.block = round, 0, 0
  C.fire(c, "onTurnStart")
end
local c, p, foe = fight("westfall", "sails")
check(p.mana == C.BASE_MANA + 1 and p.block == 0 and foe.block == 6)
turn(c, 2)
check(p.mana == C.BASE_MANA + 1 and foe.block == 6)
c, p = fight("westfall", "canvas")
local copy = C.clone(c)
copy.turn.played = 3
C.endPlayerTurn(copy)
check(copy.player.block == 0)
c.turn.played = 2
C.endPlayerTurn(c)
check(p.block == 9)
c, p = fight("duskwood", "echo")
local cards = #c.hand
check(C.play(c, 1, 1))
copy = C.clone(c)
check(C.play(c, 1, 1))
check(#c.hand == cards and p.block == 0)
play(copy, "inner_fire")
check(#copy.hand == cards - 1 and copy.player.block == 0)
c, p = fight("duskwood", "bell")
cards = #c.hand
play(c, "inner_fire")
play(c, "inner_fire")
check(p.block == 4 and #c.hand == cards + 1)
c, p, foe = fight("wetlands", "flood")
turn(c, 2)
check(foe.block == 5 and p.block == 0 and p.mana == C.BASE_MANA + 1)
c, p = fight("wetlands", "ebb")
cards = #c.hand
check(p.block == 4)
turn(c, 2)
check(p.block == 0 and #c.hand == cards + 1)
c, p, foe = fight("stranglethorn", "trail")
cards = #c.hand
C.dealDamage(c, p, foe, math.ceil(foe.hp / 2))
check(#c.hand == cards + 2)
C.dealDamage(c, p, c.enemies[2], math.ceil(c.enemies[2].hp / 2))
check(#c.hand == cards + 2)
turn(c, 2)
C.dealDamage(c, p, foe, 1)
C.dealDamage(c, p, c.enemies[3], 500)
check(#c.hand == cards + 2)
c, p, foe = fight("stranglethorn", "snare")
C.kill(c, foe)
C.kill(c, c.enemies[2])
check(p.block == 10 and p.mana == C.BASE_MANA)
c, p, foe = fight("swamp", "basin")
foe.hp = 5
turn(c, 3)
turn(c, 6)
check(p.hp == 50 and foe.hp == 5)
c, p = fight("swamp", "roof")
p.mana = 0
C.fire(c, "onTurnEnd")
check(p.block == 0)
p.mana = 2
C.fire(c, "onTurnEnd")
check(p.block == 7)
c, p, foe = fight("steppes", "burn")
check(p.mana == C.BASE_MANA + 1)
turn(c, 2)
turn(c, 3)
check(foe.st.force == 1 and p.mana == C.BASE_MANA + 1)
c, p, foe = fight("steppes", "vent")
for _ = 1, 4 do play(c, "smite") end
check(p.block == 5)
turn(c, 3)
check(foe.st.force == 1 and p.mana == C.BASE_MANA)
c, p = fight("blackrock", "temper")
cards = #c.hand
play(c, "smite")
play(c, "smite", true)
check(p.block == 0)
turn(c, 2)
play(c, "smite", true)
check(p.block == 5 and #c.hand == cards)
c, p = fight("blackrock", "pair")
play(c, "smite", true)
turn(c, 2)
play(c, "smite")
check(p.mana == C.BASE_MANA)
play(c, "smite", true)
play(c, "smite", true)
check(p.mana == C.BASE_MANA + 1)
print(n, "ALL PASS")
