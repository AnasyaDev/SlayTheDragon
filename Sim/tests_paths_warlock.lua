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
local function fight(leg, ids, up, solo)
  local deck = { { id = leg } }
  for _, id in ipairs(ids) do deck[#deck + 1] = { id = id, up = up } end
  local c = C.new({ class = "warlock", deck = deck, encounter = solo and { "mirror" } or { "mirror", "mirror" },
    hp = 40, maxHp = 70, tally = true })
  c.player.mana = 20
  return c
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
local sun, aff = "black_sun", "everlasting_affliction"
for _, leg in ipairs({ sun, aff }) do
  for id, alt in pairs(Cards[leg].transforms) do
    for level = 0, ns.Card.tiers(id) do
      local c = fight(leg, { id }, level)
      c.player.res = 3
      play(c, alt)
      C.endTurn(c)
      check(ns.Save.isPlain(c) and not ns.Warlock.demon(c), alt)
    end
  end
end
do
  local t = C.new({ class = "warlock", hp = 40, maxHp = 70, encounter = { "mirror" },
    talents = ns.Talent.entries("warlock", { specialization = 1, improved_corruption = 3, soul_siphon = 1 }, "destruction"),
    deck = { { id = sun }, { id = "corruption" }, { id = "shadow_bolt" } } })
  t.player.mana = 10
  play(t, "corruption")
  check(t.enemies[1].hp == 391, "Improved Corruption boosts Cinder Brand")
  check(C.calcDamage(t, t.player, t.enemies[1], 10, {type="attack"}) == 11, "Destruction recognizes brands")
  play(t, "shadow_bolt")
  t.player.res = 2
  check(C.spellText(t):find("heals 6", 1, true), "Soul Siphon preview")
  check(C.castSpell(t) and t.player.hp == 49, "Soul Siphon with Cataclysm")
end
local c = fight(sun, { "corruption", "corruption", "shadow_bolt", "summon_imp", "demon_skin" })
local e = c.enemies[1]
play(c, "corruption")
play(c, "corruption")
check(e.mem.cinders == 2 and e.hp == 388 and c.player.hp == 34, "two brands")
play(c, "demon_skin")
play(c, "shadow_bolt")
play(c, "summon_imp")
check(preview(c) == "2/2" and C.castSlots(c) == 2 and e.hp == 388, "two casts")
local delayed = C.clone(c)
C.endTurn(delayed)
check(delayed.enemies[1].hp == 360 and delayed.player.hp == 37 and delayed.enemies[1].mem.cinders == 0,
  "normal resolution and pact")
local save = ns.Util.copy(c)
C.interruptPlayer(save, save.enemies[1])
check(C.castCount(save) == 1 and save.player.cast.card.id == "destruction_shadow_bolt", "latest canceled")
C.endTurn(save)
check(save.enemies[1].hp == 372 and save.enemies[1].mem.cinders == 1, "interrupted brand preserved")
check(C.castCount(c) == 2 and e.mem.cinders == 2, "clone isolation")
c.player.res = 3
check(C.castSpell(c) and not C.canCastSpell(c) and c.player.res == 0 and not c.player.cast, "detonate")
check(c.player.block == 27, "two brands shield the caster")
check(e.hp == 303 and c.player.hp == 52 and c.enemies[2].hp == 367, "two spells, three boosts, two brands")
C.endTurn(c)
check(e.hp == 303, "no double resolution")
local one = fight(sun, { "shadow_bolt", "corruption", "summon_imp", "shadow_bolt" }, nil, true)
play(one, "shadow_bolt")
check(one.enemies[1].hp == 392 and C.castCount(one) == 0, "unmarked quick hit")
play(one, "corruption")
play(one, "summon_imp")
play(one, "shadow_bolt")
check(C.castCount(one) == 1 and one.enemies[1].hp == 378, "one brand reserves one cast")
one.player.res = 1
check(C.castSpell(one) and one.enemies[1].hp == 358, "one boost per shard")
do
  local t = fight(sun, { "corruption", "summon_imp" }, nil, true)
  play(t, "corruption")
  local unmarked = C.clone(t)
  unmarked.enemies[1].mem.cinders = nil
  local k = ns.ClassRules.warlock.botKey
  check(k(t) ~= k(unmarked) and ns.Bots.evaluate(t) > ns.Bots.evaluate(unmarked), "free brand helps next cast")
  play(t, "summon_imp")
  check(ns.Warlock.freeBrands(t, t.enemies[1]) == 0, "queued cast reserves brand")
  local foe = t.enemies[1]
  foe.block = 40
  local hp = foe.hp
  t.player.res = 1
  local weak = C.clone(t)
  check(C.castSpell(weak) and weak.enemies[1].block == 20 and weak.enemies[1].hp == hp, "1 Shard cannot pierce")
  local value = ns.Bots.evaluate(t)
  t.player.res = 2
  check(ns.Bots.evaluate(t) - value > ns.Bots.W.enemyHp * 4, "value Cataclysm healing without DoT")
  check(C.castSpell(t) and foe.hp == hp - 28 and foe.block == 40, "2 Shards pierce on all three hits")
  check(not t.cls.cinderPierce and not t.cls.cataclysm, "piercing ends with Cataclysm")
end
do
  local t = C.new({ class = "warlock", mode = "mythic", kind = "elite", zone = "blackrock",
    hp = 40, maxHp = 70, encounter = { "mirror" },
    deck = { { id = sun }, { id = "corruption" }, { id = "shadow_bolt" } } })
  C.endTurn(t)
  t.player.res = 1
  local bot = ns.Bots.new("human", ns.Rng.new(37))
  for _, id in ipairs({ "corruption", "shadow_bolt" }) do
    local action = bot:act(t)
    check(action[1] == "play" and action[2] == index(t, id), "human sets up Cataclysm with " .. id)
    play(t, id)
  end
  check(ns.Mythic.target(t) and bot:act(t)[1] == "spell", "human uses Cataclysm to pierce Dread Ward")
  check(C.castSpell(t) and not ns.Mythic.target(t) and t.enemies[1].block > 0, "piercing clears the ward")
end
local spread = fight(sun, { "hand_of_guldan", "soul_link", "summon_imp" })
play(spread, "hand_of_guldan")
play(spread, "soul_link")
play(spread, "summon_imp")
C.endTurn(spread)
check(spread.enemies[1].hp == 383 and spread.enemies[2].hp == 391, "one hit spreads")
local a = fight(aff, { "summon_imp", "shadow_bolt", "shadow_bolt", "summon_imp" })
local left, right = a.enemies[1], a.enemies[2]
play(a, "summon_imp")
check(a.cls.effigy == left.uid and left.st.pain == 4, "mark")
play(a, "shadow_bolt", 2)
check(left.st.pain == 6 and not right.st.pain and right.hp == 400, "two moved")
play(a, "summon_imp", 2)
check(left.st.pain == 6 and right.st.pain == 4 and a.cls.effigy == right.uid, "relocate")
play(a, "shadow_bolt", 1)
check(left.st.pain == 5 and right.st.pain == 7, "return transfer")
a.player.res = 3
check(C.castSpell(a) and a.cls.titheEcho, "tithe primes")
local lethal = C.clone(a)
lethal.enemies[2].hp = 1
C.tickDot(lethal, lethal.enemies[2])
check(lethal.enemies[1].hp == 392 and not lethal.cls.titheEcho, "lethal tick spreads once")
C.tickDot(a, right)
check(left.hp == 392 and right.hp == 392 and not a.cls.titheEcho, "copy tick")
C.tickDot(a, right)
check(left.hp == 392 and right.hp == 385, "no repeated spread")
local solo = fight(aff, { "summon_imp", "shadow_bolt" }, nil, true)
play(solo, "summon_imp")
play(solo, "shadow_bolt")
check(solo.enemies[1].hp == 397 and solo.enemies[1].st.pain == 3, "monotarget")
local small = fight(aff, { "summon_imp" })
play(small, "summon_imp")
small.player.res = 2
check(C.castSpell(small) and not small.cls.titheEcho, "two shard threshold")
print(checks, "ALL PASS")
