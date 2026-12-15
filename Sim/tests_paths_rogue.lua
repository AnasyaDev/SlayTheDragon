-- Vérifications ciblées des trois légendaires du Voleur.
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
  local c = C.new({ class = "rogue", hp = 40, maxHp = 60, seed = 12, deck = deck, encounter = { "witness", "witness" } })
  c.player.mana = 20
  return c
end
local function play(c, id, index)
  for i, t in ipairs(c.hand) do
    if Card.def(t).original == id or t.id == id then
      local ok, why = C.play(c, i, index or 1)
      check(ok, id .. " " .. tostring(why))
      return
    end
  end
  error("missing " .. id)
end
local function preview(c) return Card.def(c.spell).preview(c).value end
for _, leg in ipairs({ "loaded_coin", "shadow_behind", "last_whisper" }) do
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
local c = fight("loaded_coin", { "sinister_strike", "sinister_strike", "feint", "backstab", "eviscerate" })
check(preview(c) == "Heads" and not C.canCastSpell(c), "heads")
play(c, "backstab")
check(c.player.st.parry == 1 and preview(c) == "Tails", "opposite face")
play(c, "feint")
play(c, "sinister_strike")
check(preview(c) == "Tails" and c.player.res == 3 and not c.cls.palm, "skip flip")
local test = C.clone(c)
play(test, "eviscerate")
check(test.player.st.parry == 3 and test.player.res == 0 and preview(test) == "Heads", "parry payout")
check(C.castSpell(c, 2) and c.player.res == 1 and c.enemies[2].hp == 394 and c.player.st.parry == 3, "double down")
play(c, "sinister_strike")
check(preview(c) == "Tails" and not C.canCastSpell(c), "locked")
local first = fight("loaded_coin", { "eviscerate" })
first.player.res = 3
play(first, "eviscerate")
check(first.enemies[1].hp == 378 and preview(first) == "Tails", "bonus hit")

local s = fight("shadow_behind", { "eviscerate", "feint", "backstab" })
s.player.res = 3
play(s, "eviscerate", 2)
check(preview(s) == "16" and s.player.res == 0, "actual spent")
local recall = C.clone(s)
check(C.castSpell(recall, 1) and recall.enemies[1].hp == 384 and recall.player.st.parry == 1 and not C.canCastSpell(recall), "recall retargets")
C.endTurn(recall)
check(not recall.player.st.stealth and recall.player.res == 0, "recall costs opener")
play(s, "feint")
check(s.player.st.stealth, "fade")
play(s, "backstab")
check(preview(s) == "16", "one shadow per turn")
C.kill(s, s.enemies[2])
local hp, combo = s.enemies[1].hp, s.player.res
C.endTurn(s)
check(s.enemies[1].hp == hp - 16 and s.player.res == combo and s.player.st.stealth, "repeat on living enemy")
check(not s.cls.echoDamage and not C.canCastSpell(s), "repeat cannot repeat")
local opener = fight("shadow_behind", { "backstab", "sinister_strike" })
play(opener, "backstab")
play(opener, "sinister_strike", 2)
check(preview(opener) == "10" and opener.cls.echoTarget == opener.enemies[2].uid, "stealth bonus and mark")

local a = fight("last_whisper", { "blade_flurry", "ambush", "pistol_shot" })
play(a, "blade_flurry")
play(a, "ambush")
check(a.enemies[1].st.pain == 3 and a.enemies[2].st.pain == 3 and not a.cls.contagion, "contagion once")
check(preview(a) == "18", "protected points")
local ven = C.clone(a)
check(C.castSpell(ven) and ven.enemies[1].st.pain == 3 and not ven.enemies[2].st.pain, "protected burst")
play(a, "pistol_shot")
check(a.enemies[1].st.pain == 6 and not a.enemies[2].st.pain and preview(a) == "18", "move without duplicate")
C.endTurn(a)
check(preview(a) == "30", "seal expires")
print(checks, "ALL PASS")
