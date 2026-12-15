-- lua5.1 Sim/tests_defeat.lua
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local D, C = ns.Defeat, ns.Combat
local count = 0
local function check(x, message)
  assert(x, message)
  count = count + 1
end

local function expedition()
  local exp = { stats = { combats = 1 } }
  D.enable(exp)
  return exp
end

-- Le lot d'événements est invisible pour les moteurs de simulation et de rejeu.
local c = C.new({ hp = 8, class = "priest", deck = { { id = "smite", uid = 1 } }, encounter = { "gnoll" } })
assert(C.play(c, 1, 1))
C.forceIntent(c, c.enemies[1], "bite")
C.endTurn(c)
local silent = {}
D.capture(silent, c)
check(not silent.review, "activation explicite")
local exp = expedition()
D.capture(exp, C.clone(c))
check(not exp.review.fight, "prévision sans effets de bord")
C.applyStatus(c, c.player, "pain", 2)
C.tickDot(c, c.player)
exp.result = c.result
D.capture(exp, c)
local s = D.summary(exp)
check(s.turn == 2 and #s.actions == 1 and s.lastAction == 1, "mort sans avoir rejoué")
check(s.actions[1].target == "Riverpaw Gnoll", "cible de la carte")
check(s.hits[1].source:find("Bite") and s.hits[1].turn == 1 and s.hits[1].damage == 7, "intention résolue")
check(s.hits[2].source == "Damage over time" and s.hits[2].turn == 2, "DoT fatal")
check(s.hits[2].before == 1 and s.hits[2].damage == 2, "PV avant le coup fatal")
check(ns.Save.isPlain(s), "résumé indépendant")

-- La troisième carte déclenche Ambush avant de conférer son absorption.
local deck = {}
for i = 1, 6 do deck[i] = { id = "inner_fire", uid = i } end
c = C.new({ hp = 4, class = "priest", deck = deck, encounter = { "vancleef" },
  zone = "westfall", kind = "boss", mode = "heroic" })
assert(C.play(c, 1))
assert(C.play(c, 1))
c.player.block = 1
assert(C.play(c, 1))
exp.stats.combats = 2
exp.result = c.result
D.capture(exp, c)
s = D.summary(exp)
check(#s.hits == 1 and s.hits[1].source:find("Ambush") and s.hits[1].absorbed == 1, "réaction héroïque")
check(#s.actions == 3 and s.top[1].count == 3 and s.top[2].id == "smite", "cartes de toute l'expédition")
check(ns.Save.isPlain(exp.review), "aucune donnée référencée deux fois")

-- Une garde mythique non brisée punit avant l'attaque de l'élite.
c = C.new({ hp = 90, class = "priest", deck = {}, encounter = { "gnoll" },
  zone = "westfall", kind = "elite", mode = "mythic" })
for _ = 1, ns.Mythic.interval - 1 do assert(C.endTurn(c)) end
c.player.hp = 1
assert(C.endTurn(c))
exp = expedition()
exp.result = c.result
D.capture(exp, c)
s = D.summary(exp)
check(s.hits[#s.hits].source == "Dread Ward" and s.hits[#s.hits].damage == ns.Mythic.loss, "garde mythique")

-- Contrat de toutes les légendaires et des variantes alternées.
local paths = 0
for id, leg in pairs(ns.Cards) do
  if leg.rarity == "legendary" then
    paths = paths + 1
    exp = expedition()
    c = { legendary = { id = id }, round = 1, result = "lost",
      events = { { t = "spell", id = leg.spellOverride, cost = 1 }, { t = "replay", card = 1 } } }
    local total = 0
    for _, variants in ipairs({ leg.transforms, leg.alternates }) do
      for _, variant in pairs(variants) do
        c.events[#c.events + 1] = { t = "play", id = variant, cost = 1 }
        total = total + 1
      end
    end
    D.capture(exp, c)
    exp.result = c.result
    s = D.summary(exp)
    check(s.legend == id and s.casts == 1 and s.variants == total and total > 0, id)
    check(#s.top == math.min(5, total) and #s.actions == math.min(32, total + 1), id .. " bornes")
    check(ns.Save.isPlain(exp.review), id .. " sérialisation")
  end
end
check(paths == 23, "registre des voies")

-- Un prêt n'a que le Félin. Les places absentes ne sont pas des pertes.
c = C.new({ hp = 6, class = "druid", party = { members = { false, true, false } },
  deck = {}, encounter = { "gnoll" } })
exp = expedition()
for i = 1, 6 do C.loseHp(c, 1, "wildfire") end
exp.result = c.result
D.capture(exp, c)
s = D.summary(exp)
check(#s.hits == 4 and s.hits[4].source == "Wildfire", "quatre derniers coups")
check(#s.fallen == 0, "places absentes")
exp.result = "won"
check(not D.summary(exp), "aucun bilan de défaite après une victoire")
print("ALL PASS", count)
