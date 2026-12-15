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

all({ "perfect_shot", "last_snare", "pack_echo" })
do
  local t = C.new({ class = "hunter", hp = 30, maxHp = 70, encounter = { "tester" }, kind = "elite",
    talents = ns.Talent.entries("hunter", { natural_mending = 1, unleashed_fury = 1 }),
    deck = { { id = "perfect_shot" } } })
  ns.Hunter.scout(t, 1)
  ns.Hunter.scout(t, 1)
  check(t.player.hp == 31, "Natural Mending once per turn")
  local damage = 16 + 2 * t.player.res + 2
  check(preview(t).lines[1]:find(damage .. " damage", 1, true), "Unleashed Fury preview")
  check(C.castSpell(t) and t.enemies[1].hp == 400 - damage, "Unleashed Fury scales with Aim")
end
local c = fight("perfect_shot", { "arcane_shot", "arcane_shot", "disengage", "kill_command" })
play(c, "marksmanship_arcane_shot")
check(c.cls.aim == 1 and c.enemies[1].hp == 397, "rangefinder")
C.endTurn(c)
check(c.cls.aim == 2 and c.enemies[1].hp == 397, "scout")
do
  local shot = C.clone(c)
  shot.enemies[1].hp = 1
  local res = shot.player.res
  check(C.castSpell(shot) and shot.enemies[1].dead and shot.cls.aim == 1
    and shot.cls.sight == shot.enemies[2].uid and shot.player.res == res, "piercing kill refunds one Aim")
  local quick = C.clone(c)
  quick.enemies[1].hp, quick.cls.aim = 1, 1
  check(C.castSpell(quick) and quick.cls.aim == 0, "quick kill has no refund")
  local death = C.clone(c)
  C.kill(death, death.enemies[1])
  check(death.cls.aim == 2 and death.cls.sight == death.enemies[2].uid, "forced switch keeps Aim")
end
local other = fight("perfect_shot", { "arcane_shot", "arcane_shot", "disengage", "kill_command" })
play(other, "marksmanship_arcane_shot")
local switched = C.clone(other)
play(switched, "marksmanship_arcane_shot", 2)
check(switched.cls.aim == 1, "aim lost")
play(other, "marksmanship_disengage")
play(other, "marksmanship_arcane_shot", 2)
check(other.cls.aim == 2, "steady")
play(other, "marksmanship_kill_command", 2)
local target = other.enemies[2]
target.intent, target.block = "chant", 100
local hp = target.hp
local before, frenzy = other.player.block, other.player.res
local bare = C.clone(other)
local hpBefore = other.player.hp
check(table.concat(preview(other).lines):find("heal up to 5 HP", 1, true) and other.player.hp == hpBefore,
  "charged shot previews recovery without healing")
local chipped = C.clone(other)
chipped.player.hp = chipped.player.maxHp - 2
check(C.castSpell(chipped) and chipped.player.hp == chipped.player.maxHp, "recovery respects maximum HP")
bare.enemies[2].block = 0
check(C.castSpell(bare) and bare.player.block == before + 6, "normal Deadeye cover")
check(bare.player.hp == hpBefore, "no recovery without Absorb")
check(C.castSpell(other) and other.player.block == before + 12 and target.interrupted and target.hp == hp - 29 - 3 * frenzy and other.player.res == frenzy and target.block == 100, "Deadeye doubles cover against Absorb")
check(other.player.hp == hpBefore + 5 and not C.canCastSpell(other), "full Aim against Absorb recovers HP")
do
  local t = fight("perfect_shot", {})
  ns.Hunter.scout(t, 1)
  local take = C.clone(t)
  check(C.castSpell(take), "take the quick shot")
  check(ns.Bots.humanLeaf(t, ns.Bots.humanParams(), false) > ns.Bots.humanLeaf(take, ns.Bots.humanParams(), false),
    "save one Aim for a piercing shot")
  local k = ns.ClassRules.hunter.botKey
  check(k(t) ~= k(take), "distinct Aim states")
  ns.Hunter.scout(t, 1)
  t.enemies[1].block = 100
  local start = t.player.hp
  check(C.castSpell(t) and t.player.hp == start and t.player.block == 3 and t.enemies[1].hp < 400, "2 Aim pierces with light cover")
end
do
  local t = C.new({ class = "hunter", mode = "mythic", kind = "elite", zone = "blackrock",
    hp = 70, maxHp = 70, encounter = { "tester" }, deck = { { id = "perfect_shot" } } })
  C.endTurn(t)
  ns.Hunter.scout(t, 2)
  local bot = ns.Bots.new("human", ns.Rng.new(37))
  check(ns.Mythic.target(t) and bot:act(t)[1] == "spell", "human chooses charged Deadeye against Dread Ward")
  check(C.castSpell(t) and not ns.Mythic.target(t) and t.player.block == 12, "pierce the ward and defend")
end
local lone = fight("perfect_shot", { "arcane_shot", "lone_wolf" })
play(lone, "marksmanship_arcane_shot")
check(lone.cls.aim == 2, "lone wolf aim")
local trap = fight("last_snare", { "arcane_shot", "freezing_trap", "disengage", "kill_command" })
play(trap, "survival_arcane_shot")
play(trap, "freezing_trap")
check(#C.legalSpells(trap) == 2 and not C.castSpell(trap, 3), "valid slots")
local immune = C.clone(trap)
immune.enemies[1].st.stun_resist = 1
check(C.castSpell(immune, 2) and immune.player.block == 9 and not immune.enemies[1].st.stunned, "resisted control")
local wolf = fight("last_snare", { "arcane_shot", "kill_command", "lone_wolf" })
play(wolf, "survival_arcane_shot")
play(wolf, "survival_kill_command")
check(#wolf.traps == 1 and wolf.enemies[1].hp == 385, "solo copy")
local cast = C.clone(trap)
cast.enemies[1].intent = "chant"
C.endTurn(cast)
check(#cast.traps == 0 and cast.enemies[2].hp < 400, "cast uses second then hit uses first")
local buff = C.clone(trap)
buff.enemies[1].intent = "roar"
C.endTurn(buff)
check(#buff.traps == 0, "buff triggers")
local flush = C.clone(trap)
play(flush, "survival_kill_command")
check(#flush.traps == 2 and flush.enemies[1].hp == 385, "copy without consuming")
play(trap, "survival_disengage")
check(trap.traps[2].card.id == "snare_wire" and C.castSpell(trap, 2), "manual")
check(#trap.traps == 1 and trap.traps[1].card.id == "freezing_trap" and trap.enemies[1].hp == 386 and trap.enemies[2].hp == 396, "select second and hit all")
check(trap.player.block == 7, "trap guard and False Trail")
C.triggerTrap(trap, trap.enemies[1])
check(trap.player.block == 7, "once per turn")
local p = fight("pack_echo", { "growl", "counter_shot", "barbed_shot", "serpent_sting", "lone_wolf" })
play(p, "beast_mastery_growl")
play(p, "beast_mastery_counter_shot")
play(p, "beast_mastery_barbed_shot")
check(table.concat(p.cls.orders) == "BearHawkLynx", "order")
check(table.concat(preview(p).lines):find("replaces Bear"), "replace preview")
local shifted = C.clone(p)
play(shifted, "beast_mastery_serpent_sting")
check(table.concat(shifted.cls.orders) == "HawkLynxWolf", "replacement")
local repeated = C.clone(shifted)
ns.Effects.packEcho(repeated)
check(preview(repeated).lines[1] == "Hits: 3" and preview(p).lines[1] == "Hits: 4", "distinct order bonus")
local block, dot, hp0 = p.player.block, p.enemies[1].st.pain, p.enemies[1].hp
check(C.castSpell(p), "hunt")
check(p.player.block == block + 4 and p.enemies[1].st.demoralized and p.enemies[1].st.pain == dot + 3
  and p.enemies[1].hp == hp0 - 24, "orders resolved")
print(checks, "ALL PASS")
