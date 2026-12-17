-- Ligne alliée et ciblage. Le scénario de Westfall utilise les chiffres de la maquette.
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local C, P, U = ns.Combat, ns.Party, ns.Util
local checks = 0
local function check(x, message)
  assert(x, message)
  checks = checks + 1
end
local function foe(name, amount, pref, times)
  ns.Enemies[name] = { name = name, hp = 100, pattern = { "hit" }, preference = pref,
    preferences = { aimed = "shooter" },
    moves = {
      hit = { name = "Hit", intent = "attack", actions = { { "attack", amount, times = times } } },
      aimed = { name = "Arrow", intent = "attack", actions = { { "attack", 9 } } },
      arc = { name = "Arc", intent = "attack", preference = "sweep", actions = { { "attack", 8 } } },
    } }
end
foe("front", 7)
foe("predator", 8, "predator")
foe("ranged", 9, "shooter")
foe("cleave", 8, "sweep")
foe("burst", 10, nil, 4)
local function battle(foes, opts, deck)
  return C.new({ class = "druid", hp = 39, maxHp = 59, deck = deck or {}, party = opts, tally = true, encounter = foes })
end
local function checkPreview(c)
  local p = P.preview(c)
  local x = C.clone(c)
  C.endPlayerTurn(x)
  if not x.result then C.enemyPhase(x) end
  for i = 1, 4 do
    check(P.unit(x, i).hp == p.hp[i], "preview " .. i)
  end
  return p
end
local solo = battle({ "front" })
check(not solo.party and not P.preview(solo), "ordinary fight")
C.endTurn(solo)
check(solo.player.hp == 32, "ordinary attack")
local c = battle({ "predator", "front" }, {})
check(P.unit(c, 4) == c.player and not P.unit(c, 0) and not P.unit(c, "mark"), "allied indices")
check(c.enemies[1].partyTarget == 1, "tie in line order")
c.party[1].hp, c.party[2].hp = 6, 4
-- L'Ours a perdu un plus grand pourcentage de vie. Le prédateur a annoncé
-- le Félin avant cette blessure, juste après avoir vu sa vie descendre à 4.
c.party[1].hp = c.party[1].maxHp
C.forceIntent(c, c.enemies[1], "hit")
c.party[1].hp = 6
P.block(c, c.party[1], 2) -- le tour de la maquette prévoit 3 Absorb au total
local events = #c.events
local p = checkPreview(c)
check(p.targets[1][1] == 2 and p.hp[2] == 0 and p.hp[1] == 2, "announced predator")
check(#c.events == events and c.party[2].hp == 4 and c.enemies[1].hp == 100, "preview isolated")
local guarded = C.clone(c)
P.guard(guarded)
P.block(guarded, guarded.party[1], 5)
p = checkPreview(guarded)
check(p.targets[1][1] == 1 and p.hp[1] == 0 and p.hp[2] == 4, "guard can be lethal")
check(not guarded.tally.partyGuard and guarded.party.guard and not c.party.guard, "guard preview isolated")
C.endTurn(guarded)
check(guarded.party[1].dead and not guarded.party.guard and guarded.tally.partyGuard == 1, "one interception")
check(not guarded.result and not guarded.tally.kills and not c.party[1].dead, "ally death separated")
P.heal(guarded, guarded.party[1], 50)
P.regen(guarded, guarded.party[1], 50)
P.block(guarded, guarded.party[1], 50)
P.guard(guarded)
check(guarded.party[1].hp == 0 and not guarded.party[1].st.regen and guarded.party[1].block == 0
  and not guarded.party.guard, "no revival")
P.heal(c, c.party[2], 5)
P.heal(c, c.party[1], 3)
P.block(c, c.party[1], 4)
p = checkPreview(c)
check(p.targets[1][1] == 2 and p.hp[2] == 1 and p.hp[1] == 9, "save both")
check(p.damage[1][2] == 8 and p.damage[2][1] == 7, "before absorb")
check(ns.Save.isPlain(c), "plain save")
local resumed = U.copy(c)
C.endTurn(resumed)
check(resumed.party[2].hp == 1 and resumed.party[2].block == 0 and resumed.party[1].hp == 9, "resume")
local x = battle({ "burst", "front" }, {})
p = checkPreview(x)
check(p.hp[1] == 0 and p.damage[1][1] == 20 and p.hp[2] == 3 and p.targets[2][1] == 2, "burst and fallback")
C.endTurn(x)
check(x.party[1].dead and x.party[2].hp == 3 and x.player.hp == 39, "overflow discarded")
local y = battle({ "cleave", "ranged", "ranged" }, {})
P.guard(y)
p = checkPreview(y)
check(#p.targets[1] == 3 and p.damage[1][3] == 3 and p.targets[2][1] == 1 and p.targets[3][1] == 4,
  "sweep ignores guard")
check(p.hp[1] == 5 and p.hp[2] == 7 and p.hp[3] == 9 and p.hp[4] == 30, "sweep split")
C.forceIntent(y, y.enemies[1], "aimed")
check(P.preference(y.enemies[1]) == "shooter" and y.enemies[1].partyTarget == 4, "per-move preference")
C.forceIntent(y, y.enemies[2], "arc")
check(P.preference(y.enemies[2]) == "sweep", "move before enemy")
local alone = battle({ "predator", "cleave", "front" }, { dead = { true, true, true } })
check(checkPreview(alone).hp[4] == 16, "no allies")
alone.player.hp = 1
C.endTurn(alone)
check(alone.result == "lost", "player lethal")
local trial = battle({ "front" }, { members = { false, true, false }, spell = "lifeline" })
check(trial.party[1].absent and trial.party[1].dead and not trial.party[2].dead and trial.party[3].absent, "loan")
check(trial.spell.id == "lifeline" and #C.legalSpells(trial) == 2, "loan spell")
check(not C.castSpell(trial, 1) and not C.castSpell(trial, 5) and trial.player.mana == 3, "invalid target")
check(C.castSpell(trial, 2) and trial.tally.partyHeal == 1 and not C.canCastSpell(trial), "overheal counts")
check(checkPreview(trial).hp[2] == 3, "front loan")
local forced = battle({ "front" }, { members = { true, true, false }, preference = "shooter" })
check(checkPreview(forced).targets[1][1] == 4, "trial override")
P.guard(forced)
check(checkPreview(forced).targets[1][1] == 1, "intercept trial")
local team = battle({ "front", "front" }, {})
local t = team.enemies[2]
P.mark(team, t)
C.applyStatus(team, t, "pain", 2)
P.hunt(team)
check(t.hp == 93 and team.enemies[1].hp == 99 and team.party[1].block == 1, "focus and bleed")
t.hp = 1
P.hunt(team)
check(t.dead and not team.party.mark and team.enemies[1].hp == 95, "retarget after death")
team.enemies[1].hp = 1
p = checkPreview(team)
check(#p.targets[1] == 0 and p.hp[1] == 16, "no phantom damage")
C.endTurn(team)
check(team.result == "won", "companions win")
local function grove(id, foes, dead)
  local opts = dead and { dead = dead }
  return battle(foes or { "front" }, opts, { { id = "druid_of_the_grove" }, { id = id } })
end
local cast = grove("healing_touch")
cast.party[2].hp = 1
check(C.needsTarget(cast.hand[1], cast) and #C.legalPlays(cast) == 4, "all legal targets")
check(C.play(cast, 1, 2) and cast.player.cast.ally == 2 and not cast.player.lastTarget, "store allied cast")
local copy = U.copy(cast)
C.endTurn(copy)
check(copy.party[2].hp == 7 and not copy.player.cast and cast.party[2].hp == 1, "cast restored")
cast.enemies[1].intent = "arc"
C.endTurn(cast)
check(cast.party[2].dead and cast.player.hp == 45, "cast redirected to player on death")
local hand = grove("thick_hide", nil, { true, false, true })
check(#C.legalPlays(hand) == 2 and not C.play(hand, 1, 1) and #hand.hand == 1, "fallen ally excluded")
check(C.play(hand, 1, 4) and hand.player.hp == 40 and hand.player.block == 2, "target player")
check(C.castSpell(hand, 4) and hand.player.hp == 41 and not hand.tally.partyHeal, "hero is not a companion")
local periodic = grove("rejuvenation")
periodic.party[2].hp = 4
check(C.play(periodic, 1, 2) and periodic.party[2].st.regen == 2, "ally regen")
C.endTurn(periodic)
check(periodic.party[2].hp == 6 and periodic.party[2].st.regen == 1 and periodic.party[1].block == 0, "regen tick")
local group = grove("tranquility")
check(C.play(group, 1) and group.player.res == 1, "one sap per group heal")
check(ns.Save.isPlain(group), "save after group heal")
-- Les trois zones de quête gardent les PV de départ. La prévision et la
-- reprise doivent retrouver la même limite que le moteur d'attaque.
foe("heavy", 8)
foe("smash", 13)
foe("rapid", 6, nil, 2)
local function lateBattle(enemy, zone)
  return C.new({ class = "druid", zone = zone, deck = {}, encounter = { enemy },
    stats = true, party = { dead = { true } } })
end
for j, zone in ipairs(ns.Zone.ORDER) do
  local c = lateBattle("heavy", zone)
  for i, hp in ipairs({ 16, 10, 12 }) do
    local maxHp = hp + ({ 0, 0, 0, 4, 8, 9, 10 })[j]
    check(c.party[i].maxHp == maxHp and c.party[i].hp == (i == 1 and 0 or maxHp), zone .. " HP")
  end
  check(C.clone(c).party[2].maxHp == c.party[2].maxHp, zone .. " clone")
end
local high = lateBattle("heavy", "blackrock")
check(P.preview(high).hp[2] == 2 and not (high.stats.zone or {}).party_full_blackrock, "no stats in preview")
C.endTurn(high)
check(high.party[2].hp == 2 and not high.party[2].dead and high.stats.zone.party_full_blackrock == 1, "survive hit")
P.heal(high, high.party[2], 30)
check(high.party[2].hp == 20, "late heal capped")
for j=4,7 do
  local zone = ns.Zone.ORDER[j]
  local strong = C.new({ class="druid", zone=zone, mode="heroic", deck={}, encounter={"heavy"},
    party={dead={true}} })
  C.endTurn(strong)
  check(strong.party[2].hp > 0 and not strong.party[2].dead, zone .. " heroic heavy")
end
local low = lateBattle("smash", "westfall")
C.endTurn(low)
check(low.stats.zone.party_oneshot_westfall == 1 and not low.stats.zone.party_burst_westfall, "single lethal hit")
local multi = lateBattle("rapid", "blackrock")
C.endTurn(multi)
check(multi.stats.zone.party_burst_blackrock == 1 and not multi.stats.zone.party_oneshot_blackrock, "lethal combo")
print(checks, "ALL PASS")
