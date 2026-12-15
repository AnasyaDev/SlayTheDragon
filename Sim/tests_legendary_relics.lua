-- Reliques des chemins secrets, moteur et bots sans interface.
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local X, C, L, Rng = ns.Expedition, ns.Combat, ns.LegendaryRelics, ns.Rng
local checks = 0
local function check(ok, label)
  assert(ok, label)
  checks = checks + 1
end
ns.Enemies.witness = { name = "Witness", hp = 400, pattern = { "wait" },
  moves = { wait = { name = "Wait", intent = "buff", actions = {} } } }
local function fight(id, deck, hp, party)
  return C.new({ class = party and "druid" or "priest", deck = deck or { { id = "smite" } },
    seed = 12, hp = hp or 60, maxHp = 70, relics = { id }, party = party,
    encounter = { "witness", "witness" } })
end
local function play(c, id, idx)
  for i, card in ipairs(c.hand) do
    if card.id == id then
      local ok, why = C.play(c, i, idx or 1)
      check(ok, id .. " " .. tostring(why))
      return
    end
  end
  error(id .. " missing")
end

local x = X.new({ seed = 27 })
local pool, normal = L.pool(x), {}
for _, id in ipairs(X.relicPool(x)) do normal[id] = true end
check(#pool == 4, "four relics")
local offer = L.offer(x, Rng.new(11))
check(#offer == 2 and offer[1] ~= offer[2], "two distinct choices")
check(table.concat(offer) == table.concat(L.offer(x, Rng.new(11))), "reproducible")
check(#L.offer(x, Rng.new(13), 12) == #pool, "capped")
for _, id in ipairs(pool) do
  local exp = ns.Util.copy(x)
  check(not normal[id] and ns.Relics[id].rarity == "legendary" and ns.Relics[id].noPool, "exclusive " .. id)
  X.gainRelic(exp, id)
  check(#L.pool(exp) == 0 and #L.offer(exp, Rng.new(9)) == 0, "one per run")
  X.startFight(exp, "combat", nil, nil, { group = { "witness", "witness" } })
  check(ns.Save.validateExpedition(exp), "save " .. id)
  local c = exp.combat
  local a = ns.Bots.new("human", Rng.new(1)):act(c)
  check(a and a[1] and c.turn.played == 0, "human bot " .. id)
  ns.Bots.planTurn(c, 12)
  check(c.turn.played == 0, "planner " .. id)
end

local glass = "hourglass_of_eternity"
local c = fight(glass, { { id = "smite", up = 1 }, { id = "inner_fire" } })
play(c, "smite", 2)
play(c, "inner_fire")
local copy = C.clone(c)
local score = ns.Bots.evaluate(copy)
copy.relicState.hourglassId = nil
check(score > ns.Bots.evaluate(copy), "pending copy valued")
copy = C.clone(c)
C.endTurn(copy)
check(copy.enemies[2].hp == 378 and copy.enemies[1].hp == 400, "first card, tier and target")
check(copy.player.mana == C.BASE_MANA and copy.turn.played == 0, "free, no play counter")
check(c.enemies[2].hp == 389 and c.relicState.hourglassId == "smite", "clone isolation")
check(ns.Save.isPlain(c), "plain pending replay")
C.endTurn(copy)
check(copy.enemies[2].hp == 378, "no recursive replay")
C.kill(c, c.enemies[2])
C.endTurn(c)
check(c.enemies[1].hp == 389, "dead target redirects")

c = fight(glass, { { id = "devouring_plague" }, { id = "holy_fire" }, { id = "inner_fire" } })
c.player.res = 2
play(c, "devouring_plague")
play(c, "holy_fire")
play(c, "inner_fire")
check(c.relicState.hourglassId == "inner_fire", "skip surge and cast")
C.endTurn(c)
check(c.player.block == 6 and not c.relicState.hourglassId, "cast resolution does not queue")

c = fight(glass, { { id = "chorus_of_dusk" }, { id = "freezing_trap" }, { id = "corruption" } })
play(c, "chorus_of_dusk")
play(c, "freezing_trap")
play(c, "corruption")
check(c.relicState.hourglassId == "corruption" and c.player.hp == 57, "skip single use and trap")
C.endTurn(c)
check(c.player.hp == 57 and #c.traps == 1, "no additional HP cost or trap")

c = fight(glass, { { id = "druid_of_the_grove_thick_hide" } }, 60, {})
play(c, "druid_of_the_grove_thick_hide", 2)
C.endTurn(c)
check(c.party[2].block == 2 and c.player.block == 0, "grove target")

local upgraded = {}
for i = 1, 8 do upgraded[i] = { id = "smite", up = 3 } end
c = fight("black_anvil", upgraded)
check(C.cost(c, c.hand[1]) == 0 and C.cost(c, c.hand[1]) == 0, "preview never spends")
local n = #c.hand
play(c, "smite")
check(#c.hand == n and c.player.mana == C.BASE_MANA and C.cost(c, c.hand[1]) == 1, "anvil +3")
play(c, "smite")
check(#c.hand == n - 1 and c.player.mana == C.BASE_MANA - 1, "once per turn")
C.endTurn(c)
check(C.cost(c, c.hand[1]) == 0, "refresh anvil")
c = fight("black_anvil", { { id = "smite" }, { id = "inner_fire", up = true } })
play(c, "smite")
check(C.cost(c, c.hand[1]) == 0, "base card does not spend")
play(c, "inner_fire")
check(#c.hand == 0, "no draw at +1")

c = fight("blood_pact", { { id = "smite" }, { id = "inner_fire" } }, 35)
check(c.player.mana == C.BASE_MANA + 1, "threshold inclusive")
play(c, "inner_fire")
play(c, "smite")
check(c.player.hp == 39, "active until turn ends")
C.copyCard(c, ns.Card.new("smite", false, 1), c.enemies[1])
check(c.player.hp == 39, "no healing from copies")
C.endTurn(c)
play(c, "smite")
check(c.player.hp == 39 and c.player.mana == C.BASE_MANA - 1, "threshold checked each turn")

local function levels(exp)
  local sum = 0
  for _, inst in ipairs(exp.deck) do sum = sum + ns.Card.level(inst) end
  return sum
end
local crown = "crown_of_the_fallen"
local before = levels(x)
X.gainRelic(x, crown)
check(levels(x) == before + 2, "crown pickup")
for _, minion in ipairs({ true, false }) do
  c = fight(crown)
  c.enemies[1].minion = minion
  C.kill(c, c.enemies[1])
  C.kill(c, c.enemies[2])
  check(c.result == "won" and c.relicState.crownKills == (minion and 1 or 2), "non-minions only")
  X.fire(x, "onCombatWon", "combat", { seed = 27 }, c)
  check(levels(x) == before + (minion and 2 or 3), "multi-kill win")
end
local full = X.new({ seed = 1 })
full.deck = { { id = "smite", up = 3 }, { id = "chorus_of_dusk" } }
X.gainRelic(full, crown)
check(levels(full) == 3, "no fourth tier or epic upgrade")
print("Legendary relics: " .. checks .. " checks ALL PASS")
