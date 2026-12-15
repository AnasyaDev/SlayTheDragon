-- lua5.1 Sim/tests_bosses.lua
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local C, X, H, S, B = ns.Combat, ns.Expedition, ns.Heroic, ns.Save, ns.Bosses
local n = 0
local function check(ok, msg)
  assert(ok, msg)
  n = n + 1
end
local function fight(zone, mode, pool)
  local exp = X.new({ seed = 193, zone = zone, mode = mode or "heroic", bosses = pool or "alternate",
    class = "priest", quest = false, stats = true })
  X.startFight(exp, "boss")
  local c = exp.combat
  c.player.hp, c.player.maxHp = 9999, 9999
  return c, c.enemies[1], exp
end
local function play(c, id, times)
  c.player.mana = 99
  for i = 1, (times or 1) do
    c.hand[#c.hand + 1] = ns.Card.new(id, false, 500 + c.turn.played)
    assert(C.play(c, #c.hand, 1))
  end
end
local function reactions(c) return (c.stats.zone or {}).heroicReactions or 0 end

for _, zone in ipairs(ns.Zone.ORDER) do
  local groups = ns.Encounters[zone].boss
  local id = groups[2][1]
  local rule = H.rule(zone, id)
  check(#groups == 2 and H.rules[zone].boss == groups[1][1] and rule.boss == id, zone)
  check(B.tips[id] and B.tips[groups[1][1]] and rule.text and rule.name, "tips")
  local seen = {}
  for seed = 1, 120 do
    local pick = B.pick({ seed = seed, zone = zone, bosses = "mixed" })
    seen[pick] = true
  end
  check(seen[groups[1][1]] and seen[id], "mixed " .. zone)
  local _, old, oldExp = fight(zone, "normal", "classic")
  local c, e, exp = fight(zone, "normal")
  check(e.id == id and id == exp.bossId and old.id == groups[1][1], "chosen " .. zone)
  check(oldExp.fight.seed == exp.fight.seed and oldExp.rng.combat.s == exp.rng.combat.s, "independent combat RNG")
  check(not (c.zs and c.zs.heroic), "normal " .. zone)
  for key in pairs(ns.Party.moves[id]) do check(ns.Enemies[id].moves[key], id .. "." .. key) end
  for phase = 0, #ns.Enemies[id].phases do
    if phase > 0 then
      local mark = C.phaseMarks(e)[phase]
      C.dealDamage(c, c.player, e, e.hp - mark.hp + 10, true)
      check(e.mem.phase == phase, "phase " .. id .. " " .. phase)
    end
    for _ = 1, 4 do
      check(C.intentInfo(c, e).name and C.endTurn(c), "intent " .. id)
    end
    check(S.isPlain(c) and reactions(c) == 0, "normal saved " .. zone)
  end
  for _, mode in ipairs({ "heroic", "mythic" }) do
    c, e = fight(zone, mode)
    check(c.zs.heroic.uid == e.uid, mode .. " " .. zone)
    check(C.clone(c).zs.heroic ~= c.zs.heroic, "clone " .. zone)
  end
end

do
  local c = fight("westfall")
  local copy = ns.Util.copy(c)
  play(c, "inner_fire", 3)
  check(reactions(c) == 0, "rivet prevented")
  play(copy, "inner_fire", 2)
  copy.player.block = 0
  play(copy, "inner_fire")
  check(reactions(copy) == 1 and copy.player.hp == 9993, "rivet")
end
do
  local c, e = fight("duskwood")
  C.enterPhase(c, e, 1)
  check(ns.Duskwood.inHand(c, "rabies") == 1, "rabies")
  local copy = ns.Util.copy(c)
  play(c, "inner_fire", 2)
  check(reactions(c) == 1 and e.block == 10, "feast")
  for i, card in ipairs(copy.hand) do if card.id == "rabies" then assert(C.play(copy, i)) break end end
  play(copy, "inner_fire")
  check(reactions(copy) == 0, "feast prevented")
end
do
  local c, e = fight("wetlands")
  e.hp = e.maxHp - 11
  local copy = ns.Util.copy(c)
  play(c, "inner_fire", 3)
  check(reactions(c) == 1 and e.hp == e.maxHp - 1, "scales")
  C.dealDamage(copy, copy.player, copy.enemies[1], 2)
  play(copy, "inner_fire", 3)
  check(reactions(copy) == 0, "scales broken")
end
do
  local c, e = fight("stranglethorn")
  C.enterPhase(c, e, 1)
  local copy = ns.Util.copy(c)
  play(c, "smite", 2)
  check(reactions(c) == 1, "totem")
  C.kill(copy, copy.enemies[2])
  play(copy, "smite", 2)
  check(reactions(copy) == 0, "totem dead")
end
do
  local c, e = fight("swamp")
  check(e.block == 8 and reactions(c) == 1, "roots")
  C.enemyAction(c, e, ns.Enemies[e.id].moves.scatter.actions[1])
  check(ns.Swamp.asleepAllies(c, e) == 2, "sleeping bud")
  C.kill(c, c.enemies[2])
  C.kill(c, c.enemies[3])
  C.endTurn(c)
  check(reactions(c) == 1, "buds dead")
end
do
  local c, e = fight("steppes")
  local copy = ns.Util.copy(c)
  C.enterPhase(c, e, 1)
  play(c, "inner_fire", 3)
  check(reactions(c) == 1 and e.st.force == 2, "lit")
  play(copy, "inner_fire", 3)
  check(reactions(copy) == 0, "unlit")
end
do
  local c, e = fight("blackrock")
  play(c, "inner_fire", 4)
  check(e.block == 12, "first tide")
  C.endTurn(c)
  C.dealDamage(c, c.player, e, 999)
  play(c, "inner_fire", 4)
  check(e.mem.phase == 1 and c.enemies[2].block == 8, "nest")
  C.endTurn(c)
  C.dealDamage(c, c.player, e, 999)
  play(c, "inner_fire", 3)
  c.player.block = 0
  local hp = c.player.hp
  play(c, "inner_fire")
  check(e.mem.phase == 2 and hp > c.player.hp and reactions(c) == 3, "last tide")
end

-- Un boss alternatif valide les objectifs initialement écrits pour un combat de boss.
do
  local exp = X.new({ seed = 193, class = "warlock", bosses = "alternate" })
  assert(ns.Quest.take(exp))
  local i = X.nextNodes(exp)[1]
  exp.map.nodes[i].kind = "boss"
  assert(X.act(exp, { "path", i }))
  C.kill(exp.combat, exp.combat.enemies[1])
  assert(X.act(exp, { "endTurn" }))
  check(exp.quest.story == "warlock_affliction" and exp.quest.status == "done", "sealed grimoire")
end

-- Le trophée et le titre sont attachés à la zone même avec le second dragon.
do
  local db = S.new()
  local exp = X.new({ seed = 43, mode = "heroic", bosses = "alternate", quest = false, stats = true })
  db.current = exp
  for rank, zone in ipairs(ns.Zone.ORDER) do
    if rank > 1 then assert(X.act(exp, { "continue" })) end
    local i = X.nextNodes(exp)[1]
    exp.map.nodes[i].kind = "boss"
    assert(X.act(exp, { "path", i }))
    local c = exp.combat
    local reload = S.migrate(ns.Util.copy(db))
    check(S.validate(reload) and reload.current.combat.enemies[1].id == exp.bossId, "reload " .. zone)
    C.kill(c, c.enemies[1])
    check(c.result == "won", "kill " .. zone)
    assert(X.act(exp, { "endTurn" }))
    S.settle(db)
    check(ns.Meta.zoneState(db.meta, exp.class, zone).heroicWins == 1 and exp.beaten[rank] == zone, "bank " .. zone)
    assert(X.act(exp, { "leave" }))
  end
  local _, entry = S.finish(db, "test")
  check(entry.result == "won" and B.victory(entry) == "Ashenwing" and #entry.beaten == 7, "victory")
  check(ns.Blackrock.title(db.meta, exp.class) == "Dragonslayer" and db.meta.flags.rallying_cry, "trophy")
end

do
  local db = S.new()
  local exp = assert(S.start(db, { seed = 1, class = "mage" }))
  local rec = ns.Record.live(db)
  check(rec.start.bosses == "mixed" and ns.Record.newExp(rec).bossId == exp.bossId, "replay")
  exp.bossId, exp.bosses, rec.start.bosses = nil, nil, nil
  local old = S.migrate(ns.Util.copy(db)).current
  check(B.id(old) == "vancleef" and ns.Record.newExp(rec).bossId == "vancleef", "old replay")
  X.startFight(old, "boss")
  check(old.combat.enemies[1].id == "vancleef", "old run")
end
print(n .. " checks · ALL PASS")
