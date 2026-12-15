local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local C, Card = ns.Combat, ns.Card
local checks = 0
local function check(x, message)
  assert(x, message)
  checks = checks + 1
end
ns.Enemies.tester = { name = "Dummy", hp = 400, pattern = { "hit" }, moves = {
  hit = { name = "Hit", intent = "attack", actions = { { "attack", 6 } } },
  chant = { name = "Chant", intent = "cast", cast = true, actions = { { "attack", 10 } } },
  roar = { name = "Roar", intent = "buff", actions = { { "buff", "force", 1 } } },
} }
local function fight(path, ids, up)
  local deck = { { id = path, up = false } }
  for _, id in ipairs(ids or {}) do deck[#deck + 1] = { id = id, up = up or false } end
  local c = C.new({ class = ns.Cards[path].class, deck = deck, seed = 12, hp = 30, maxHp = 70, encounter = { "tester", "tester" } })
  c.player.mana = 20
  return c
end
local function play(c, id, idx)
  for i, t in ipairs(c.hand) do
    if t.id == id then
      local ok, why = C.play(c, i, idx or 1)
      check(ok, id .. " " .. tostring(why))
      return
    end
  end
  error("missing " .. id)
end
local function preview(c) return Card.def(c.spell).preview(c) end
local function all(paths)
  for _, path in ipairs(paths) do
    for id, alt in pairs(ns.Cards[path].transforms) do
      for n = 0, Card.tiers(id) do
        local c = fight(path, { id }, n)
        c.player.res = 4
        play(c, alt)
        check(preview(c).value, id)
        C.endTurn(c)
        check(not c.result, id)
      end
    end
  end
end

all({ "final_measure", "red_tempo", "immovable_object" })
local a = fight("final_measure", { "strike", "strike", "heroic_strike", "rend", "execute" })
play(a, "arms_strike")
play(a, "arms_strike")
check(preview(a).value == "1/3", "same attack")
local copy = C.clone(a)
copy.enemies[1].block = 80
local hp = copy.enemies[1].hp
check(C.castSpell(copy) and copy.enemies[1].hp == hp - 6 and copy.enemies[1].block == 80, "pierce")
check(preview(a).value == "1/3", "independent clone")
play(a, "heroic_strike")
play(a, "rend")
check(preview(a).value == "3/3" and C.castSpell(a), "three openings")
check(a.enemies[1].st.armor_broken and not C.canCastSpell(a), "verdict")
a.player.res = 5
play(a, "arms_execute")
check(a.player.res == 1, "execute above half")
local b = fight("final_measure", { "strike", "rend", "defend", "heroic_strike" })
play(b, "arms_strike")
play(b, "rend")
local reset = C.clone(b)
play(reset, "heroic_strike", 2)
check(reset.cls.openings[reset.enemies[1].uid].count == 1, "one opening remains")
play(b, "arms_defend")
play(b, "heroic_strike", 2)
check(b.cls.openings[b.enemies[1].uid].count == 2, "half guard")
local r = fight("red_tempo", { "strike", "strike", "strike", "strike", "heroic_strike" })
play(r, "fury_strike")
play(r, "fury_left_strike")
check(r.player.block == 3, "guard after one pair")
local finisher = C.clone(r)
hp = finisher.enemies[1].hp
play(finisher, "fury_left_strike")
check(finisher.cls.tempo == 0 and finisher.enemies[1].hp == hp - 12, "finisher")
play(r, "fury_strike")
play(r, "fury_left_strike")
check(r.player.block == 6 and r.cls.tempo == 4 and C.castSpell(r) and r.player.hp == 36, "two pairs")
check(C.cost(r, r.hand[1]) == 0, "discount")
play(r, "fury_heroic_strike")
check(not r.cls.rush, "discount used")
local flip = fight("red_tempo", { "strike", "strike", "strike", "defend" })
play(flip, "fury_strike")
play(flip, "fury_defend")
play(flip, "fury_strike")
check(flip.cls.tempo == 2 and flip.cls.lastHand == "L", "flip")
do
  local g = fight("red_tempo", { "arms_gift", "fury_gift" })
  play(g, "fury_arms_gift")
  check(g.cls.lastHand == "L", "Long Measure uses the left hand")
  play(g, "fury_fury_gift")
  check(g.cls.lastHand == "R" and g.cls.tempo == 2 and g.player.block == 9, "One Two counts once")
  local key = ns.ClassRules.warrior.botKey
  for k, v in pairs({ lastHand = "L", tempo = 4, flipHand = true, rush = true, legendRound = g.round }) do
    local x = C.clone(g)
    x.cls[k] = v
    check(key(g) ~= key(x), "bot sees " .. k)
  end
  local cap = fight("red_tempo", { "strike", "strike" })
  cap.cls.tempo, cap.cls.lastHand = 5, "L"
  play(cap, "fury_strike")
  play(cap, "fury_left_strike")
  check(cap.cls.tempo == 6 and cap.player.block == 3, "no extra pair above the cap")
end
local wall = fight("immovable_object", { "strike", "whirlwind", "execute" })
play(wall, "protection_strike")
play(wall, "protection_whirlwind")
play(wall, "protection_execute")
local before = wall.enemies[1].hp
local after = wall.enemies[2].hp
C.endTurn(wall)
check(wall.enemies[1].hp == before - 18 and wall.enemies[2].hp == after - 9, "counters")
print(checks, "ALL PASS")
