-- lua5.1 Sim/tests_druid_forms.lua (ou luajit). Combats ciblés, sans campagne.
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local C, D, Cards, Card = ns.Combat, ns.Druid, ns.Cards, ns.Card
local checks = 0
local function check(x, message)
  assert(x, message)
  checks = checks + 1
end
ns.Enemies.form_dummy = { name = "Dummy", hp = 400, pattern = { "idle" },
  moves = { idle = { name = "Wait", intent = "buff", actions = {} } } }
ns.Enemies.form_hitter = { name = "Hitter", hp = 400, pattern = { "hit" },
  moves = { hit = { name = "Attack", intent = "attack", actions = { { "attack", 4, times = 2 } } } } }
local function fight(path, ids, opts)
  opts = opts or {}
  local deck = {}
  if path then deck[1] = { id = "druid_of_the_" .. path } end
  for _, id in ipairs(ids or {}) do deck[#deck + 1] = { id = id, up = opts.up } end
  local c = C.new({ class = "druid", hp = 50, maxHp = 60, seed = 12, deck = deck, tally = true,
    kind = opts.kind, relics = opts.relics, talents = opts.talents, encounter = { opts.enemy or "form_dummy", "form_dummy" } })
  c.player.mana = 20
  return c, deck
end
local function play(c, id)
  for i, inst in ipairs(c.hand) do
    if inst.id == id or Cards[inst.id].original == id then
      local ok, why = C.play(c, i, 1)
      check(ok, id .. " " .. tostring(why))
      return
    end
  end
  error("missing " .. id)
end

-- Le contenu de chaque voie doit suivre l'arrivée de nouvelles cartes de classe.
local schools = { claw = "bear", fang = "cat", moon = "moonkin" }
for path, form in pairs(schools) do
  local leg = Cards["druid_of_the_" .. path]
  local transformed, heals = 0, 0
  for id, d in pairs(Cards) do
    if d.class == "druid" and not d.variant and not d.classSpell and not Card.locked(d) and not Card.isRuleEpic(d) then
      local alt = leg.transforms[id]
      if d.form == "tree" then
        check(not alt, id)
        heals = heals + 1
      else
        local v = Cards[alt]
        check(v and v.form == form and v.variant and v.original == id and v.noReward
          and not v.questUnlock and Cards[v.artSource], id)
        check(Card.tiers(alt) == Card.tiers(id), "tiers " .. id)
        if path == "moon" then
          check(v.astral == "lunar" or v.astral == "solar", id)
          check(ns.Language.cardResource(v) == "astral", id)
        end
        transformed = transformed + 1
      end
      for level = 0, Card.tiers(id) do
        local c, deck = fight(path, { id }, { up = level })
        local hand = c.hand[1]
        check(deck[2].id == id and hand.id == (alt or id) and Card.level(hand) == level, "deck " .. id)
        check(c.cls.form == form and not D.wouldShift(c, Card.def(hand)) and not D.shift(c, "tree"), "form " .. id)
        c.player.res = 4
        play(c, id)
        C.endTurn(c)
        check(c.cls.form == form and c.cls.shifts == 0 and D.pendingTax(c) == 0, "locked " .. id)
        check(c.spell.id == leg.spellOverride and Card.def(c.spell).preview(c).value, "spell " .. id)
        if d.temporary then
          check(c.tally["used:" .. id] == 1, "temporary tally")
          check(ns.Expedition.dropUsedTemporary({ deck = deck, stats = {} }, c.tally) == 1 and #deck == 1, "single use")
        end
      end
    end
  end
  check(transformed == 30 and heals == 8, path)
  local c = fight(path, { "regrowth", "heart_of_the_wild" }, { relics = { "idol_of_rejuvenation" } })
  check(c.player.res == 3 and c.cls.kin.cur == form, "opening pool")
  play(c, "regrowth")
  check(c.player.hp == 54 and c.player.block == 3 and c.cls.kin.cur == form and c.cls.form == form, "Tree pool")
  check(c.player.res == (path == "claw" and 3 or 4), "healing resource")
  local save = ns.Util.copy(c)
  C.endTurn(save)
  check(save.cls.form == form and save.player.hp == 57 and c.player.hp == 54, "regen restored")
  local power = fight(path, { "leader_of_the_pack", "rough_dynamite", "wrath" }, { up = 1 })
  play(power, "leader_of_the_pack")
  play(power, "rough_dynamite")
  check(power.player.res == 0 and power.enemies[1].hp == 391, "neutral attack")
  play(power, "wrath")
  check(power.player.res == 2, "form attack")
  local death = fight(path, {}, { talents = ns.Talent.entries("druid", { survival_instincts = 2 }) })
  C.dealDamage(death, death.enemies[1], death.player, 100)
  check(death.cls.form == form and death.player.hp == 1 and death.player.block == 10, "survival")
end

-- Formes ordinaires et Primal Union inchangées.
local normal = fight(nil, { "maul", "regrowth" })
check(not normal.spell and not normal.cls.form, "ordinary")
play(normal, "maul")
play(normal, "regrowth")
check(normal.cls.form == "tree", "ordinary tree")

-- Ours. Les deux coups sont bloqués, le surplus de soin tient jusqu'au tour suivant.
local bear = fight("claw", {}, { enemy = "form_hitter" })
C.heal(bear, bear.player, 25)
check(bear.player.block == 3 and bear.player.res == 0, "overheal")
C.gainBlock(bear, bear.player, 8)
C.endTurn(bear)
check(bear.player.res == 0 and bear.player.block == 1 and bear.player.hp == 60, "full guard")
bear.player.res = 4
C.endTurn(bear)
check(bear.player.res == 1 and bear.player.hp == 53, "one Frenzy from two hits after the reset")
for n = 1, 6 do
  local x = C.clone(bear)
  x.player.res = n
  local hp = x.enemies[2].hp
  check(C.castSpell(x) and not C.canCastSpell(x), "pulverize")
  check(x.enemies[2].hp == hp - n * (n + 1) / 2 and x.player.block == n, "pulverize amount")
  check(x.player.res == 0 and bear.player.res == 1, "frenzy spent")
end

-- Pulverize rend le tour de soin indisponible, sans bloquer le soin
-- direct, la baisse normale de Regen ou le tic de Lifebloom.
do
  local t = fight("claw", { "lifebloom" })
  t.player.hp, t.player.res = 24, 4
  C.applyStatus(t, t.player, "regen", 6)
  local idle = C.clone(t)
  check(C.castSpell(t) and t.player.block == 4, "pulverize retains group cover")
  C.heal(t, t.player, 3)
  check(t.player.hp == 27, "direct healing after Pulverize")
  local copy = C.clone(t)
  C.endTurn(t)
  C.endTurn(copy)
  C.endTurn(idle)
  check(t.player.hp == 27 and t.player.st.regen == 5 and t.player.res > 0, "skip healing only, still tick")
  check(copy.player.hp == 27 and idle.player.hp == 30, "clone preserves the choice")
  C.endTurn(t)
  check(t.player.hp == 32 and t.player.st.regen == 4, "Regen resumes")
  local late = fight("claw", {})
  late.player.res = 2
  check(C.castSpell(late), "cast without Regen")
  C.endTurn(late)
  C.applyStatus(late, late.player, "regen", 3)
  C.endTurn(late)
  check(late.player.hp == 53, "missed turn does not consume future healing")
end

-- Félin. Une mise à mort en phase ennemie réserve le mana pour le joueur.
local cat = fight("fang", { "wrath", "maul" })
local target = cat.enemies[1]
cat.player.res = 4
check(C.castSpell(cat) and cat.player.res == 0, "roar")
play(cat, "wrath")
check(target.hp == 389 and cat.player.res == 1, "attack modifier")
target.hp, target.st.pain = 190, 10
check(C.tickDot(cat, target) == 24, "bleed and roar")
target.hp = 1
C.endTurn(cat)
check(target.dead and cat.player.mana == 4 and cat.player.st.clearcasting, "blood mana")
check(C.castSpell(cat) and not C.canCastSpell(cat), "roar reset")
local kill = fight("fang", { "wrath" })
kill.enemies[1].hp, kill.enemies[1].st.pain = 3, 1
play(kill, "wrath")
check(kill.player.mana == 20, "blood mana immediately")

-- Lune. Les deux compteurs persistent et une incantation ne compte qu'à la résolution.
local owl = fight("moon", { "wrath", "wrath", "thick_hide", "maul", "starfire" })
check(ns.Language.combatResource(owl) == "astral" and not C.canCastSpell(owl), "astral power")
play(owl, "wrath")
play(owl, "wrath")
check(owl.cls.solar == 2 and not owl.cls.eclipseSchool, "two solar")
play(owl, "thick_hide")
check(owl.cls.eclipseSchool == "lunar" and owl.cls.solar == 0, "lunar eclipse")
local hp = owl.enemies[1].hp
play(owl, "maul")
check(owl.enemies[1].hp == hp - 7 and owl.cls.lunar == 1 and owl.player.res == 3, "empowered moonfire")
local clone = C.clone(owl)
play(clone, "starfire")
check(clone.player.cast and clone.cls.lunar == 1, "cast scheduled")
C.endTurn(clone)
check(clone.cls.lunar == 2 and not clone.player.cast, "delayed resolution")
check(C.castSpell(owl) and owl.player.res == 0, "alignment")
hp = owl.enemies[1].hp
play(owl, "starfire")
check(not owl.player.cast and owl.enemies[1].hp == hp - 28 and owl.cls.lunar == 2, "instant starfire")
C.endTurn(owl)
check(D.eclipseBonus(owl, Cards[Cards.druid_of_the_moon.transforms.wrath]) == 0, "alignment ends")
play(owl, "maul")
check(owl.cls.eclipseSchool == "solar" and owl.cls.lunar == 0, "solar eclipse")

-- Adaptations des cycles, du matériel, des talents et de Surge.
local cycle = fight("moon", { "wrath", "wrath", "thick_hide", "furor", "wrath" },
  { relics = { "idol_of_the_wild", "wolfshead_helm" },
    talents = ns.Talent.entries("druid", { shapeshifters_ward = 1, natural_shapeshifter = 1 }) })
check(cycle.player.res == 0, "no upfront reserve")
play(cycle, "wrath")
check(cycle.player.res == 2 and cycle.player.block == 1 and cycle.player.mana == 20, "opening attack")
play(cycle, "wrath")
check(cycle.player.res == 3 and cycle.cls.cycles == 1 and cycle.player.mana == 19, "repeated attack")
play(cycle, "thick_hide")
check(cycle.player.res == 4 and cycle.cls.cycles == 2 and cycle.cls.shifts == 0, "alternate skill")
play(cycle, "wrath")
check(cycle.player.res == 5 and cycle.cls.shapeshifterUsed, "second type change grants the reserve")
C.endTurn(cycle)
check(cycle.player.res == 0, "pulse consumes remaining Astral Power")
local refunds = fight("fang", { "mark_of_ursol", "king_of_the_jungle" })
refunds.player.res = 4
check(C.castSpell(refunds) and refunds.player.res == 1 and refunds.player.block == 2, "surge synergies")
check(not C.canCastSpell(refunds), "once per turn")

-- La Griffe récompense la première alternance, une fois par tour.
do
  local t = fight("claw", { "wrath", "wrath", "thick_hide", "wrath" },
    { talents = ns.Talent.entries("druid", { specialization = 1, shapeshifters_ward = 1 }, "feral") })
  play(t, "wrath")
  play(t, "wrath")
  check(t.player.res == 2 and t.player.block == 0, "two attacks do not alternate")
  play(t, "thick_hide")
  check(t.player.res == 3 and t.player.block == 6, "first switch grants Frenzy and Ward")
  play(t, "wrath")
  check(t.player.res == 4 and t.player.block == 6, "no repeat on second switch")
  C.endTurn(t)
  play(t, "thick_hide")
  play(t, "wrath")
  check(t.player.res == 2 and t.player.block == 7, "new turn, fresh bonuses and one saved block")
  local seed = fight("claw", {}, { talents = ns.Talent.entries("druid", { living_seed = 3 }) })
  C.heal(seed, seed.player, 1)
  C.heal(seed, seed.player, 1)
  check(seed.player.block == 3 and seed.player.hp == 52, "only the first effective heal grants Living Seed")
  C.endTurn(seed)
  C.heal(seed, seed.player, 1)
  check(seed.player.block == 4, "Living Seed refreshes")
end

-- Ouverture d'élite à 24 points. La carte de départ ne bénéficie ni des frappes
-- multiples de Mangle, ni du multiplicateur de Starsurge. Les récompenses les gardent.
for _, path in ipairs({ "claw", "moon" }) do
  local bearForm = path == "claw"
  local ranks = ns.Talent.fromShare("druid", 100)
  local opts = { kind = "elite", talents = ns.Talent.entries("druid", ranks, bearForm and "feral" or "balance") }
  local opening = fight(path, { "ferocious_bite", "mangle" }, opts)
  check(opening.player.res == 3, "opening reserve before first card")
  local rare = C.clone(opening)
  play(opening, "ferocious_bite")
  check(opening.enemies[1].hp == 400 - (bearForm and 16 or 17) and opening.player.res == 0,
    "basic finisher " .. path)
  play(rare, "mangle")
  check(rare.enemies[1].hp == 400 - (bearForm and 15 or 22) and rare.player.res == (bearForm and 2 or 0),
    "rare finisher " .. path)
end
print(checks, "ALL PASS")
