-- Le prêt des compagnons, la quête, la sauvegarde et le passage de zone.
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local X, M, S, Q, C = ns.Expedition, ns.Meta, ns.Save, ns.Quest, ns.Combat
local id, path = "druid_restoration", "druid_of_the_grove"
local checks = 0
local function check(ok, label)
  assert(ok, label)
  checks = checks + 1
end
ns.Enemies.bell_target = { name = "Dummy", hp = 100, pattern = { "hit" },
  moves = { hit = { name = "Hit", intent = "attack", actions = { { "attack", 6 } } } } }
local function begin(meta, current, spec)
  local e = X.new({ class = "druid", seed = 12, path = current,
    unlocks = { quests = meta.quests, talents = { specialization = 1 }, spec = spec or "restoration", level = 1 } })
  if e.phase == "start" then X.act(e, { "skipStartRelic" }) end
  if e.zone ~= e.quest.zone then X.enterZone(e, e.quest.zone); X.act(e, { "continue" }) end
  local node = assert(e.map.nodes[e.quest.node])
  e.phase, e.node, e.floor = "map", node.id, node.floor
  Q.enter(e, node)
  return e
end
local function battle(e)
  X.startFight(e, "combat", "quest", nil, { group = { "bell_target" } })
  return e.combat
end
local function win(e)
  for _, enemy in ipairs(e.combat.enemies) do if not enemy.dead then C.kill(e.combat, enemy) end end
  check(X.act(e, { "endTurn" }) and e.phase == "reward", "reward")
end
local function resume(e)
  local db = S.new()
  db.current = e
  check(S.isPlain(db), "serializable")
  return assert(S.migrate(ns.Util.copy(db)).current)
end
local function duel(meta, legend)
  local e = begin(meta, legend)
  check(X.act(e, { "choose", 1 }) and not e.party, "loan only at camp")
  e.phase = "campfire"
  local hp = e.hp
  e.hp = 4
  check(not X.act(e, { "campAction", "quest:" .. id }) and not e.party, "lethal")
  e.hp = hp
  check(X.act(e, { "campAction", "quest:" .. id }) and e.hp == hp - 4, "duel")
  check(e.combat.party and e.combat.enemies[1].id == "grove_poacher", "hunter")
  return e
end
local meta = M.new()
check(Q.pick("druid", {}, "restoration") == id and Q.pick("druid", {}) == "druid_feral", "priority")
local no = begin(meta)
check(X.act(no, { "choose", 2 }) and not no.party and not battle(no).party, "decline")
local a = begin(meta)
check(X.act(a, { "choose", 1 }) and a.party.trial, "collar")
local c = battle(a)
check(c.spell.id == "lifeline" and c.party[1].absent and c.party[3].absent, "cat only")
check(X.act(a, { "spell", 4 }) and not c.tally.partyHeal, "self heal")
win(a)
check(a.quest.status == "active" and a.party, "no early reward")
c = battle(a)
check(X.act(a, { "spell", 2 }), "heal cat")
a = resume(a)
win(a)
check(a.quest.status == "done" and not a.party and not battle(a).spell, "loan ends")
M.bank(meta, a)
check(meta.quests[id] == 1 and not Q.legendaryUnlocked(meta, path), "first chapter")
local b = begin(meta)
check(X.act(b, { "choose", 1 }), "bell")
for i = 1, 2 do
  c = battle(b)
  check(c.spell.id == "grove_intercept" and c.party[3].absent, "pair")
  check(X.act(b, { "spell" }) and not c.tally.partyGuard, "order is not enough")
  check(X.act(b, { "endTurn" }) and c.tally.partyGuard == 1, "intercept")
  win(b)
  check(b.quest.stage == i, "stages")
end
check(b.quest.status == "done" and not b.party, "second chapter")
M.bank(meta, b)
local fail = duel(meta)
for i = 1, 2 do C.kill(fail.combat, fail.combat.party[i]) end
win(fail)
M.bank(meta, fail)
check(fail.quest.status == "failed" and not fail.party and meta.quests[id] == 2, "retry next expedition")
local other = duel(meta, "druid_of_the_claw")
win(other)
check(other.quest.status == "done" and other.legend == "druid_of_the_claw" and not other.party, "no second legendary")
check(battle(other).spell.id == "pulverize", "spell restored")
local e = duel(meta)
C.kill(e.combat, e.combat.party[2])
e.combat.party[1].hp = 1
e = resume(e)
win(e)
check(e.quest.status == "done" and e.legend == path and e.party.dead[2] and not e.party.trial, "two survivors")
M.bank(meta, e)
check(M.heroicOpen(meta) and Q.legendaryUnlocked(meta, path), "unlock")
e = resume(e)
local nextFight = battle(e)
check(nextFight.party[2].dead and nextFight.party[1].hp == nextFight.party[1].maxHp, "only living recover")
check(not X.act(e, { "spell", 2 }) and nextFight.cls.permanentForm == "tree", "no revival")
for i = 1, 3 do if not nextFight.party[i].dead then C.kill(nextFight, nextFight.party[i]) end end
win(e)
e = resume(e)
check(ns.Record.mark(e).party == "xxx" and #C.legalSpells(battle(e)) == 1, "solo")
win(e)
X.enterZone(e, "stranglethorn")
check(ns.Record.mark(e).party == "ooo", "resummon at zone")
c = battle(e)
for _, u in ipairs(c.party) do check(not u.dead and u.hp == u.maxHp, "full party") end
local db = S.new()
db.meta = meta
check(S.start(db, { class = "druid", mode = "heroic", seed = 77, path = path }) and db.current.party, "new start")
-- L'histoire Farouche doit rester jouable si le Bosquet a été obtenu en premier.
local feral = begin(meta, path)
check(feral.quest.story == "druid_feral" and X.act(feral, { "choose", 1 }), "second story")
c = battle(feral)
for i = 1, 3 do ns.Party.heal(c, c.party[1], 2) end
win(feral)
check(feral.quest.status == "done" and feral.party, "alternate trial")
print(checks, "ALL PASS")
