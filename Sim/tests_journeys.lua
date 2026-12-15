-- Lua 5.1 et LuaJIT. Toutes les branches des rencontres liées, sans campagne.
local root = (arg and arg[0] or ""):match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local X, Z, U, Save = ns.Expedition, ns.Zone, ns.Util, ns.Save
local count = 0
local function check(ok, why)
  count = count + 1
  assert(ok, why or ("échec du contrôle " .. count))
end
local function act(exp, ...)
  local ok, why = X.act(exp, { ... })
  check(ok, exp.phase .. " / " .. tostring((...)) .. " / " .. tostring(why))
end
local function resume(exp)
  check(Save.validateExpedition(exp))
  return U.copy(exp)
end
local function new(zone, ch, last)
  local opts = { seed = 420, zone = zone, lastZone = last, quiet = true, quest = false }
  local gate = ch and ch.when and ch.when[1]
  if gate and gate[1] == "journeyClass" then opts.class = gate[2] end
  if gate and gate[1] == "card" then
    check(ns.Cards[gate[2]].rarity == "legendary")
    opts.path, opts.class = gate[2], ns.Cards[gate[2]].class
  end
  local exp = X.new(opts)
  exp.gold = 500
  return exp
end
local function stage(exp, id)
  check(exp.phase == "map" and exp.zone == ns.Events[id].zone)
  check(U.indexOf(X.eventPool(exp), id), id)
  local node = exp.map.start[1]
  exp.map.nodes[node].kind = "event"
  -- Forcer seulement la pioche de la rencontre en masquant les autres.
  local seen = U.copy(exp.seenEvents)
  for _, other in ipairs(X.eventPool(exp)) do
    if other ~= id then exp.seenEvents[other] = true end
  end
  act(exp, "path", node)
  check(exp.event.id == id, id)
  seen[id] = true
  exp.seenEvents = seen
end
local function finish(exp)
  if exp.phase == "combat" then
    for _, enemy in ipairs(exp.combat.enemies) do ns.Combat.kill(exp.combat, enemy) end
    act(exp, "endTurn")
    check(exp.phase == "reward" and exp.combatsInAct == 0)
  end
  if exp.phase == "select" then act(exp, "skipSelect") end
  if exp.phase == "reward" and not exp.reward.cardsDone then act(exp, "skipCards") end
  if exp.phase ~= "map" then act(exp, "leave") end
end
local function travel(exp)
  X.enterZone(exp, Z.next(exp.zone))
  exp = resume(exp)
  act(exp, "continue")
  return exp
end
local function hidden(id, ci, ch)
  if not ch.when then return end
  local gate = ch.when[1]
  local exp = new(ns.Events[id].zone)
  if gate[1] == "journeyClass" and gate[2] == exp.class then exp.class = "mage" end
  X.openEvent(exp, id)
  check(X.choiceHidden(exp, ch))
  check(not X.eventChoiceOk(exp, ci))
  check(not X.act(exp, { "choose", ci }))
  for _, o in ipairs(X.eventOptions(exp)) do check(o.index ~= ci) end
end

local starts, returns, promises, visited = 0, 0, {}, {}
for id, ev in pairs(ns.Events) do
  if ev.journey and not ev.arrival then
    starts = starts + 1
    check(not U.indexOf(X.eventPool(new(ev.zone, nil, ev.zone)), id))
    for ci, ch in ipairs(ev.choices) do
      hidden(id, ci, ch)
      local exp = new(ev.zone, ch)
      stage(exp, id)
      act(exp, "choose", ci)
      local target = exp.zs[ev.zone].journey
      check(ns.Events[target].journey == id)
      promises[target] = true
      check(not next(exp.newFlags))
      check(exp.stats.events[id] == ci)
      finish(exp)
      check(exp.phase == "map")
      for _, other in ipairs(X.eventPool(exp)) do check(not ns.Events[other].journey) end
      repeat exp = travel(resume(exp)) until exp.zone == ns.Events[target].zone
      check(exp.event.id == target and exp.phase == "event")
      check(exp.node == nil and exp.stats.cleared == 1 and #exp.path == 0)
      check(#exp.zs[exp.zone].arrivals == 0)
      check(not U.indexOf(X.eventPool(exp), target))
      check(Save.validateExpedition(exp))
    end
  end
end
for id, ev in pairs(ns.Events) do
  if ev.arrival then
    returns = returns + 1
    check(promises[id], id .. " inaccessible")
    check(not visited[id] and ev.node and Z.order(ev.zone) > Z.order(ns.Events[ev.journey].zone))
    visited[id] = true
    for ci, ch in ipairs(ev.choices) do
      hidden(id, ci, ch)
      local exp = new(ev.zone, ch)
      X.openEvent(exp, id)
      act(exp, "choose", ci)
      exp = resume(exp)
      finish(exp)
      check(exp.phase == "map" and exp.node == nil and exp.floor == 0 and exp.stats.cleared == 0, id)
      check(exp.stats.events[id] == ci and exp.stats.bosses == 0 and #exp.path == 0)
      if exp.nextCombat then
        act(exp, "path", exp.map.start[1])
        check(not exp.nextCombat and exp.combatsInAct == 1 and exp.fight.pool == "easy")
        check(Save.validateExpedition(exp))
      end
    end
  end
end
check(starts == 15 and returns == 31)
do
  local start = { seed = 420, class = "priest", quest = false }
  local legacy = ns.Record.newExp({ start = start })
  local fresh = X.new(start)
  local function pool(exp) return "|" .. table.concat(X.eventPool(exp), "|") .. "|" end
  check(not pool(legacy):find("|road_", 1, true), "anciens enregistrements")
  check(pool(fresh):find("|road_cart|", 1, true), "nouveau tirage")
  local db = Save.new()
  local rec = ns.Record.begin(db, fresh, start)
  check(pool(ns.Record.newExp(rec)) == pool(fresh), "rejeu avec les suites")
end

-- Même zone cible pour deux décisions. La seconde rencontre doit attendre
-- la fin du combat et de son butin, sans consommer d'étape de carte.
local exp = new("westfall")
stage(exp, "road_cart")
act(exp, "choose", 2)
check(exp.gold == 545)
finish(exp)
exp = travel(exp)
stage(exp, "road_letter")
act(exp, "choose", 1)
finish(exp)
exp = travel(exp)
check(exp.event.id == "road_cart_bounty")
act(exp, "choose", 1)
check(exp.fight.pool == "event_dragonmaw")
exp = resume(exp)
finish(exp)
check(exp.event.id == "road_letter_sealed" and exp.stats.cleared == 2)
act(exp, "choose", 1)
act(exp, "select", 1)
check(exp.phase == "map" and exp.node == nil and exp.stats.cleared == 2)
check(#exp.zs.wetlands.arrivals == 0)
act(exp, "path", exp.map.start[1])
check(exp.fight.pool == "easy")

-- Même tirage à plein tarif sur une carte jumelle. La remise porte sur
-- tout l'étal une seule fois, y compris si l'on sauvegarde après un achat.
exp = new("westfall")
stage(exp, "road_cart")
act(exp, "choose", 1)
finish(exp)
ns.Journeys.enabled = false
check(not U.indexOf(X.eventPool(new("westfall")), "road_cart"))
exp = travel(exp)
ns.Journeys.enabled = true
check(exp.event.id == "road_cart_stall")
local regular = U.copy(exp)
regular.phase, regular.event = "map", nil
regular.map.nodes[regular.map.start[1]].kind = "merchant"
act(regular, "path", regular.map.start[1])
act(exp, "choose", 1)
check(exp.shop.discount == 25 and X.removePrice(exp) == X.removePrice(regular))
for _, group in ipairs({ "cards", "potions", "relics" }) do
  for i, it in ipairs(exp.shop[group]) do
    local original = regular.shop[group][i]
    check(it.id == original.id and it.price == math.max(1, math.floor(original.price * 0.75 + 0.5)))
  end
end
local balance = exp.gold - exp.shop.cards[1].price
act(exp, "buyCard", 1)
exp = resume(exp)
check(exp.gold == balance and not X.act(exp, { "buyCard", 1 }))
act(exp, "leave")
check(exp.phase == "map" and exp.stats.cleared == 1 and exp.node == nil)
print(("ALL PASS · %d contrôles, %d amorces, %d suites"):format(count, starts, returns))
