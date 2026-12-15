-- Vérifications ciblées des trois légendaires du Prêtre.
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local C, Card = ns.Combat, ns.Card
local checks = 0
local function check(x, message)
  assert(x, message)
  checks = checks + 1
end
ns.Enemies.witness = { name = "Witness", hp = 400, pattern = { "wait" },
  moves = { wait = { name = "Wait", intent = "buff", actions = {} } } }
local function fight(leg, ids, level)
  local deck = { { id = leg } }
  for _, id in ipairs(ids) do deck[#deck + 1] = { id = id, up = level } end
  local c = C.new({ class = "priest", hp = 40, maxHp = 60, seed = 12, deck = deck, encounter = { "witness", "witness" } })
  c.player.mana = 20
  return c
end
local function play(c, id, index)
  for i, t in ipairs(c.hand) do
    if Card.def(t).original == id or t.id == id or Card.def(t).id == id then
      local ok, why = C.play(c, i, index or 1)
      check(ok, id .. " " .. tostring(why))
      return
    end
  end
  error("missing " .. id)
end
local function preview(c) return Card.def(c.spell).preview(c).value end
for _, leg in ipairs({ "golden_thread", "unanswered_prayer", "surrender_to_madness" }) do
  for id, alt in pairs(ns.Cards[leg].transforms) do
    for level = 0, Card.tiers(id) do
      local c = fight(leg, { id }, level)
      c.player.res = 3
      check(c.hand[1].id == alt and Card.level(c.hand[1]) == level, "variant")
      play(c, id)
      C.endTurn(c)
      check(preview(c), "spell preview")
    end
  end
end
local f = fight("golden_thread", { "smite", "sw_pain", "pw_shield", "inner_fire" })
play(f, "smite", 2)
check(not C.canCastSpell(f) and f.cls.thread == f.enemies[2].uid, "link")
play(f, "inner_fire")
play(f, "pw_shield")
C.fire(f, "afterHit", f.enemies[1], 0, 9)
C.fire(f, "afterHit", f.enemies[1], 0, 8)
check(preview(f) == "12/12", "Penance cap")
local partial = C.clone(f)
partial.cls.penance = 4
check(C.castSpell(partial) and partial.enemies[1].hp == 400 and partial.enemies[2].hp == 384, "one target below five")
local alt = C.clone(f)
check(C.castSpell(f) and f.enemies[2].hp == 368 and f.enemies[1].hp == 376 and f.player.hp == 52 and f.cls.penance == 0, "linked damage and heal")
C.kill(alt, alt.enemies[2])
local b = alt.player.block
check(C.castSpell(alt) and alt.player.block == b + 12, "refund")
C.fire(alt, "afterHit", alt.enemies[1], 0, 10)
check(alt.cls.penance == 0, "no refund loop")
C.fire(alt, "afterHit", alt.enemies[1], 0, 5)
check(alt.cls.penance == 5, "new damage")
play(f, "sw_pain", 1)
check(f.cls.thread == f.enemies[1].uid, "move link")
C.endTurn(f)
check(f.player.block == 3, "keep absorb")
local book = fight("unanswered_prayer", { "inner_fire", "pw_shield", "smite", "smite" })
book.player.hp = 60
play(book, "pw_shield")
check(book.cls.verses == "H", "full HP direct heal")
local protect = C.clone(book)
local single = C.clone(book)
local before = single.player.mana
check(C.castSpell(single) and single.player.mana == before, "one verse does not restore mana")
play(book, "inner_fire")
play(book, "smite")
play(book, "smite")
check(book.cls.verses == "HRA" and preview(book) == "3/3", "no duplicates")
local mana = book.player.mana
check(C.castSpell(book) and book.player.mana == mana + 1 and book.enemies[2].hp == 376 and book.cls.verses == "", "damage")
play(protect, "smite")
play(protect, "inner_fire")
check(C.castSpell(protect) and protect.cls.prayerBlock == 21, "wait to shield")
C.endTurn(protect)
check(protect.player.block == 21 and not protect.cls.prayerBlock, "shield next turn")
local heal = fight("unanswered_prayer", { "smite", "inner_fire", "pw_shield" })
play(heal, "smite")
play(heal, "inner_fire")
play(heal, "pw_shield")
check(C.castSpell(heal) and heal.player.hp == 55 and heal.cls.verses == "", "heal does not write verse")

for id, altId in pairs(ns.Cards.surrender_to_madness.faces) do
  for level = 0, Card.tiers(id) do
    local c = fight("surrender_to_madness", { id }, level)
    local inst = c.hand[1]
    C.gainRes(c, 5)
    check(c.hand[1].id == altId and Card.level(c.hand[1]) == level and c.hand[1].uid == inst.uid and inst.id == id, "face " .. id)
    local copy = C.clone(c)
    play(copy, id)
    C.endTurn(copy)
    check(not copy.result and copy.player.res >= 7, "play " .. altId)
    check(C.castSpell(c) and c.hand[1].id == id and not c.cls.inVoid, "exit " .. id)
    C.gainRes(c, 5)
    check(c.hand[1].id == id and not c.cls.inVoid, "one entry")
    C.endTurn(c)
    check(c.cls.inVoid, "reentry")
  end
end
local void = fight("surrender_to_madness", { "pw_shield", "flash_heal", "holy_nova" })
C.gainRes(void, 5)
play(void, "pw_shield")
check(void.player.hp == 38 and void.player.block == 4 and void.cls.veil == 8, "Veil")
check(C.modify(void, "beforeHit", 16, void.enemies[1]) == 8 and void.cls.voidDebt == 8, "defer")
check(C.castSpell(void) and not void.cls.inVoid and void.cls.voidDebt == 8, "debt persists")
local hp = void.player.hp
C.endTurn(void)
check(void.player.hp == hp - 8 and not void.cls.voidDebt, "repay")
local v = fight("surrender_to_madness", { "flash_heal", "holy_nova" })
C.gainRes(v, 5)
play(v, "flash_heal")
v.enemies[1].st.pain = 3
play(v, "holy_nova")
check(v.player.hp == 46 and v.cls.leech == 0 and v.enemies[1].hp == 390 and v.enemies[2].hp == 400, "costs, leech and DoT")
C.addCard(v, "pw_shield", "hand")
check(v.hand[#v.hand].id == "void_pw_shield", "added while in Void")
print(checks, "ALL PASS")
