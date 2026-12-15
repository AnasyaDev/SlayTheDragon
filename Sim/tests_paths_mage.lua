local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local C, Cards = ns.Combat, ns.Cards
local checks = 0
local function check(ok, label)
  assert(ok, label)
  checks = checks + 1
end
ns.Enemies.mirror = { hp = 400, name = "Mirror", pattern = { "wait" },
  moves = { wait = { name = "Wait", intent = "buff", actions = {} } } }
local function fight(leg, ids, up)
  local deck = { { id = leg } }
  for _, id in ipairs(ids) do deck[#deck + 1] = { id = id, up = up } end
  return C.new({ class = "mage", deck = deck, encounter = { "mirror", "mirror" }, hp = 35, maxHp = 42 })
end
local function index(c, id)
  for i, t in ipairs(c.hand) do
    if t.id == id or Cards[t.id].original == id then return i end
  end
  error(id)
end
local function play(c, id, n)
  local ok, why = C.play(c, index(c, id), n or 1)
  check(ok, id .. " " .. tostring(why))
end
local function preview(c)
  return Cards[c.spell.id].preview(c).value
end
for _, leg in ipairs({ "eternal_winter", "borrowed_hour", "phoenix_crown" }) do
  for id, alt in pairs(Cards[leg].transforms) do
    for level = 0, ns.Card.tiers(id) do
      local c = fight(leg, { id }, level)
      c.player.mana, c.player.res = 12, 3
      play(c, alt)
      C.endTurn(c)
      check(ns.Save.isPlain(c) and preview(c), alt)
    end
  end
end
local f = fight("phoenix_crown", { "frostbolt", "frostbolt", "mana_shield", "arcane_blast", "fireball" })
f.player.mana = 10
check(not C.canCastSpell(f), "cold")
play(f, "frostbolt")
play(f, "frostbolt")
check(preview(f) == "1/3", "no double build")
play(f, "mana_shield")
play(f, "arcane_blast")
local hp = f.enemies[2].hp
check(preview(f) == "3/3" and C.castSpell(f, 1) and not C.canCastSpell(f), "dive")
check(f.enemies[2].hp == hp - 18 and preview(f) == "0/3", "spread")
play(f, "fireball")
check(f.cls.echoUid and not f.player.cast and C.cost(f, f.hand[1]) == 0, "instant echo")
local x = C.clone(f)
play(f, "fireball")
check(not f.cls.echoUid and #f.hand == 0 and not f.player.cast and preview(f) == "1/3", "copy cannot copy")
C.endTurn(x)
check(not x.cls.echoUid and x.turn.played == 0 and #x.hand == 5, "echo expires")
C.endTurn(x)
check(preview(x) == "1/3", "ward")
C.endTurn(x)
check(preview(x) == "0/3", "decay")
local a = fight("borrowed_hour", { "frostbolt", "mana_shield", "fireball" })
check(C.castSpell(a) and a.player.mana == 5 and not C.canCastSpell(a) and preview(a) == "-2", "borrow")
play(a, "fireball")
check(a.enemies[1].hp == 376, "extra comet")
play(a, "frostbolt")
check(a.cls.debt == 1, "repayment")
play(a, "mana_shield")
C.endTurn(a)
check(a.cls.debt == 0 and a.player.mana == 2 and a.player.block == 3, "temporal")
local r = fight("borrowed_hour", { "arcane_blast" })
C.gainBlock(r, r.player, 9)
C.castSpell(r)
play(r, "alter_time")
r.player.res = 2
check(C.cost(r, r.hand[1]) == 2, "blast cost")
play(r, "arcane_blast")
check(r.player.res == 3 and r.hand[1].id == "time_barrage", "barrage")
play(r, "time_barrage")
check(r.player.res == 0, "barrage spent")
local doomed = C.clone(r)
C.loseHp(doomed, 50)
check(doomed.result == "lost" and not C.endTurn(doomed), "no resurrection")
C.loseHp(r, 10)
r.player.flags.freeTurn = true
C.endTurn(r)
check(r.player.hp == 35 and r.player.mana == 3 and r.player.block == 9 and r.cls.debt == 0, "rewind with debt")
check(C.castSpell(r) and #r.hand == 1, "single Alter Time")
C.endTurn(r)
check(r.player.mana == 1 and r.cls.debt == 0, "debt paid even on free turns")
local g = fight("eternal_winter", { "mana_shield", "mana_shield", "arcane_missiles" })
g.player.mana = 10
for _, e in ipairs(g.enemies) do C.applyStatus(g, e, "demoralized", 2) end
play(g, "mana_shield", 2)
play(g, "mana_shield", 1)
check(preview(g) == "10" and C.castSpell(g), "protected preview")
check(g.enemies[1].hp == 400 and g.enemies[2].hp == 390, "shatter exclusion")
play(g, "arcane_missiles", 1)
check(g.enemies[1].hp == 380, "four shards")
C.endTurn(g)
check(g.enemies[1].st.demoralized == 2 and preview(g) == "10", "protected duration")
print(checks, "ALL PASS")
