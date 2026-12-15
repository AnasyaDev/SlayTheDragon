-- Vérifie le contrat des cartes du Bosquet, avec une ligne complète ou entièrement perdue.
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local C, Card, Cards, P = ns.Combat, ns.Card, ns.Cards, ns.Party
local legend = Cards.druid_of_the_grove
local checks = 0
local function check(x, label)
  assert(x, label)
  checks = checks + 1
end
ns.Enemies.grove_training = { name = "Dummy", hp = 400, pattern = { "wait" },
  moves = { wait = { name = "Wait", intent = "buff", actions = {} } } }
local function fight(ids, opts)
  opts = opts or {}
  local deck = {}
  if not opts.borrow then deck[1] = { id = legend.id } end
  for _, id in ipairs(ids) do deck[#deck + 1] = { id = id, up = opts.up } end
  local c = C.new({ class = "druid", hp = 40, maxHp = 60, seed = 12, deck = deck, tally = true,
    relics = opts.relics, talents = opts.talents, encounter = { "grove_training", "grove_training" },
    party = opts.party, mode = opts.mode, zone = opts.zone, kind = opts.kind })
  c.player.mana = 20
  return c, deck
end
local function play(c, id, index)
  for i, t in ipairs(c.hand) do
    if Cards[t.id].original == id or t.id == id then
      local ok, why = C.play(c, i, index or 1)
      check(ok, id .. " " .. tostring(why))
      return
    end
  end
  error("missing " .. id)
end
local lost = { dead = { true, true, true } }
local n = 0
for id, d in pairs(Cards) do
  if d.class == "druid" and not d.variant and not d.classSpell and not Card.locked(d) and not Card.isRuleEpic(d) then
    local alt = legend.transforms[id]
    check(alt and Card.tiers(id) == Card.tiers(alt), "missing variant or tier " .. id)
    n = n + 1
    for level = 0, Card.tiers(id) do
      for _, solo in ipairs({ false, true }) do
        local c, deck = fight({ id }, { up = level, party = solo and lost or nil })
        local inst = c.hand[1]
        local t = Card.def(inst)
        check(deck[2].id == id and inst.id == alt and t.variant and t.noReward and t.original == id
          and Card.level(inst) == level, "transform " .. id)
        check(t.form == "tree" and ns.Language.cardResource(t) == "sap"
          and ns.Language.combatResource(c) == "sap", "resource " .. id)
        c.player.res = 4
        play(c, id, solo and t.target == "ally" and 4 or 1)
        C.endTurn(c)
        check(not c.result and c.cls.form == "tree" and c.cls.shifts == 0 and c.cls.tax == 0, "tree " .. id)
        if t.temporary then
          check(ns.Expedition.dropUsedTemporary({ deck = deck, stats = {} }, c.tally) == 1 and #deck == 1, "single use")
        end
        if solo then
          check(c.party[1].dead and c.party[2].dead and c.party[3].dead, "no revival " .. id)
        end
      end
    end
  end
end
check(n == 38, "complete catalog")

local start = fight({ "wrath", "thick_hide", "maul", "ferocious_bite" })
local bear, cat = start.party[1], start.party[2]
cat.hp = 4
play(start, "thick_hide", 2)
check(cat.block == 2 and cat.hp == 5 and start.player.hp == 40 and start.player.res == 1, "Living Bark")
play(start, "maul")
check(bear.block == 5 and start.party.guard, "Stand Guard")
play(start, "wrath", 2)
local prey = start.enemies[2]
check(start.party.mark == prey.uid and prey.st.pain == 1 and prey.hp == 396, "Briar Mark")
local early = C.clone(start)
play(early, "ferocious_bite", 2)
check(early.enemies[2].hp == 392 and early.enemies[1].hp == 400, "no pack attack below 2 Sap")
start.player.res = 2
play(start, "ferocious_bite", 2)
check(prey.hp == 384 and start.enemies[1].hp == 399 and bear.block == 6 and start.player.res == 0, "Wild Hunt")

local solo = fight({ "ferocious_bite", "maul" }, { party = lost })
check(not C.castSpell(solo, 1) and solo.player.mana == 20, "cannot heal fallen bear")
play(solo, "maul", 4)
check(solo.player.block == 5 and not solo.party.guard, "solo defense")
play(solo, "ferocious_bite")
check(solo.enemies[1].hp == 397 and solo.player.res == 0, "solo attack at zero")
check(C.castSpell(solo, 4) and solo.player.hp == 41 and solo.player.res == 1 and solo.player.mana == 17, "solo Lifeline")
check(not C.castSpell(solo, 4), "once per turn")
C.endTurn(solo)
check(C.castSpell(solo, 4), "Lifeline next turn")

local borrowed = fight({}, { borrow = true, party = { members = { false, true, false }, spell = "lifeline" } })
borrowed.party[2].hp = 3
check(C.castSpell(borrowed, 2) and borrowed.party[2].hp == 8 and borrowed.player.res == 0
  and not borrowed.cls.form, "borrowed spell")

local healer = fight({ "regrowth", "swiftmend", "healing_touch" }, {
  talents = ns.Talent.entries("druid", { specialization = 1 }, "restoration") })
healer.party[1].hp = 3
play(healer, "regrowth")
check(healer.party[1].hp == 5 and healer.party[1].st.regen == 2, "restoration bonus on companion")
play(healer, "swiftmend")
check(healer.party[1].hp == 7 and healer.party[1].st.regen == 2 and healer.player.res == 2, "target Regen")
healer.party[3].hp = 2
play(healer, "healing_touch", 3)
check(healer.party[3].hp == 2 and healer.player.cast, "delayed heal")
local copy = C.clone(healer)
C.endTurn(copy)
check(copy.party[3].hp == 8 and copy.player.hp == 40 and copy.player.res == 3 and healer.party[3].hp == 2, "delayed target on clone")
C.kill(healer, healer.party[3])
C.endTurn(healer)
check(healer.party[3].dead and healer.player.hp == 46, "fallback if target lost")

local team = fight({ "tranquility" }, { talents = ns.Talent.entries("druid", { living_seed = 1 }) })
for i = 1, 3 do team.party[i].hp = 2 end
C.kill(team, team.party[1])
play(team, "tranquility")
check(team.player.res == 1 and team.player.block == 1 and team.player.hp == 41, "group heal triggers once")
check(team.party[1].dead and team.party[1].hp == 0 and not team.party[1].st.regen, "no healing dead allies")
for i = 2, 4 do
  local u = P.unit(team, i)
  check(u.st.regen == 1 and (i == 4 or u.hp == 3), "group healing")
end

local kin = fight({ "heart_of_the_wild", "grove_shelter" }, { relics = { "idol_of_rejuvenation" } })
check(kin.player.res == 3, "Heart of the Wild")
play(kin, "grove_shelter", 2)
check(kin.player.block == 3 and kin.party[2].block == 5 and kin.party[2].st.regen == 1, "Grove Shelter")
-- Les trois cartes de renfort sont autonomes. Vérifier les paliers, le
-- cumul, la consommation lors d'un ordre et la reprise avant le tour suivant.
local bond, bark = legend.alternates.thick_hide, legend.alternates.maul
local basics = { { id = legend.id } }
for _, id in ipairs(ns.Classes.druid.deck) do basics[#basics + 1] = { id = id } end
local converted, counts = Card.applyTransforms(basics), {}
for _, t in ipairs(converted) do counts[t.id] = (counts[t.id] or 0) + 1 end
check(counts[bond] == 2 and counts[bark] == 1 and counts[legend.transforms.thick_hide] == 2
  and counts[legend.transforms.maul] == 1, "starter support cards")
check(Card.nextVariant(basics, "maul") == legend.transforms.maul and basics[9].id == "maul", "stable deck")
for k = 1, 4 do
  local shield = fight({ "maul", "maul" }, { up = k - 1 })
  local block = ({ 2, 3, 4, 5 })[k]
  play(shield, bark, 2)
  check(shield.party[2].block == block and shield.party[2].oakWard == block and shield.player.res == 0,
    "Oak Ward on full health")
  local saved = ns.Util.copy(shield)
  C.endTurn(saved)
  check(saved.party[2].block == block and not saved.party[2].oakWard and shield.party[2].oakWard == block,
    "Oak Ward after save")
  C.endTurn(saved)
  check(saved.party[2].block == 0, "Oak Ward lasts two turns")
  local buff = fight({ "thick_hide", "thick_hide", "mark_of_the_wild" }, { up = k - 1 })
  local boost, roar = ({ 7, 8, 9, 9 })[k], ({ 4, 5, 6, 6 })[k]
  local splash = k >= 3 and 3 or 2
  buff.party[2].hp = 3
  play(buff, bond, 2)
  play(buff, "mark_of_the_wild")
  check(buff.party[2].hp == 3 and buff.player.res == 0 and buff.party[2].bond == boost + roar
    and buff.party[1].bond == roar and buff.party[3].bond == splash, "stack bonds without healing")
  P.preview(buff)
  check(buff.party[1].bond == roar and buff.party[2].bond and buff.party[3].bond, "isolated forecast")
  P.hunt(buff)
  check(buff.enemies[1].hp == 395 - boost - roar - splash and buff.enemies[2].hp == 399 - splash
    and buff.party[1].block == 1 + roar, "three different buffs")
  P.hunt(buff)
  check(buff.enemies[1].hp == 390 - boost - roar - splash and buff.party[1].block == 2 + roar
    and not buff.party[2].bond, "no second use")
end
local late = fight({}, { zone = "blackrock", talents = ns.Talent.entries("druid", { specialization = 1 }, "restoration") })
check(C.castSpell(late, 2) and late.party[2].bond == 15, "healing grants Bond with zone growth")
P.bond(late, late.party[2], 3, 2)
check(late.party[2].bond == 18, "no double growth on stacked Bonds")
P.hunt(late)
P.bond(late, late.party[2], 3, 2)
check(late.party[2].bond == 15, "new action restores zone bonus")
local alone = fight({ "thick_hide", "thick_hide", "maul", "maul" }, { party = lost })
play(alone, bond, 4)
play(alone, bark, 4)
check(alone.player.res == 1 and alone.player.hp == 40 and alone.player.block == 2, "solo buffs")
C.endTurn(alone)
check(alone.player.block == 2 and not alone.player.oakWard, "solo next turn")
local snap = fight({ "thick_hide", "thick_hide", "ferocious_bite" })
play(snap, bond, 3)
snap.player.res = 2
play(snap, "ferocious_bite")
check(snap.enemies[2].hp == 396 and not snap.party[3].bond, "Wild Hunt spends bond")
C.endTurn(snap)
check(snap.enemies[2].hp == 395, "end turn without extra bond")
-- Trois à six Sèves. Chaque point au-delà du seuil améliore une seule action
-- par compagnon. Un lien déjà posé s'ajoute au bonus de la chasse.
for sap = 3, 6 do
  local hunt = fight({ "ferocious_bite" }, { talents = ns.Talent.entries("druid", { wild_reserve = 1 }) })
  hunt.player.res = sap
  P.bond(hunt, hunt.party[2], 3, 1)
  if sap == 5 then C.kill(hunt, hunt.party[3]) end
  play(hunt, "ferocious_bite", 2)
  local extra = sap - 2
  local splash = sap == 5 and 0 or 1 + extra
  local total = (3 + sap) + 1 + (3 + 3 + extra) + splash
  check(hunt.player.res == 0 and hunt.enemies[2].hp == 400 - total and hunt.enemies[1].hp == 400 - splash,
    "wild hunt damage at " .. sap)
  check(hunt.party[1].block == 1 + extra and not hunt.party[1].bond and not hunt.party[2].bond
    and not hunt.party[3].bond, "one action per living ally at " .. sap)
end
-- La meute peut briser la garde juste avant sa résolution. À 5 Sèves,
-- la chasse fait 19 puis les compagnons agissent de nouveau pour 5.
local ward = fight({ "ferocious_bite" }, { mode = "mythic", kind = "elite", zone = "westfall" })
for turn = 1, ns.Mythic.interval - 1 do C.endTurn(ward) end
local guarded = assert(ns.Mythic.target(ward))
guarded.block, ward.player.res = 24, 5
local short = C.clone(ward)
ns.Mythic.target(short).block = 25
play(ward, "ferocious_bite", 1)
play(short, "ferocious_bite", 1)
check(guarded.block == 5 and ns.Mythic.target(ward), "pack still has one action")
C.endPlayerTurn(ward)
C.endPlayerTurn(short)
check(ward.player.hp == 40 and short.player.hp == 40 - ns.Mythic.loss, "break ward before penalty")
local fallen = fight({ "maul", "maul", "mark_of_the_wild" })
play(fallen, bark, 1)
C.kill(fallen, fallen.party[1])
play(fallen, "mark_of_the_wild")
C.endTurn(fallen)
check(fallen.party[1].dead and not fallen.party[1].bond and not fallen.party[1].oakWard, "ignore fallen")
check(Card.defById("healing_touch", 0).effects[1][2] == 12 and Card.defById("regrowth", 0).effects[1][2] == 4,
  "original heals unchanged")
print(checks, "ALL PASS")
