-- lua5.1 Sim/tests_mythic.lua
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local C, M, S, X, R, D = ns.Combat, ns.Meta, ns.Save, ns.Expedition, ns.Record, ns.Mythic
local passed = 0
local function check(ok, label)
  assert(ok, label)
  passed = passed + 1
end

local db = S.new()
local start = { class = "priest", mode = "mythic", seed = 7 }
local exp, why = S.start(db, start)
check(not exp and why == "mythic locked", "compte neuf")
db.meta.quests.warlock_affliction = 3
local hero = assert(S.start(db, { class = "warlock", mode = "heroic", seed = 7 }))
hero.beaten = { "westfall" }
S.settle(db)
check(not M.mythicOpen(db.meta), "un boss ne suffit pas")
hero.beaten = ns.Util.copyArr(ns.Zone.ORDER)
hero.zone, hero.phase, hero.result = "blackrock", "done", "won"
local summary = assert(S.finish(db))
check(summary.mythicUnlocked and M.mythicOpen(db.meta), "déblocage")
db.version = 11
db = S.migrate(S.copy(db))
check(db.version == S.VERSION and M.mythicOpen(db.meta), "rétroactif")
exp = assert(S.start(db, start))
check(exp.mode == "mythic" and not exp.legend and #exp.affixes == 0, "choix libre")
check(R.live(db).start.mode == "mythic", "enregistrement")
X.startFight(exp, "boss")
for i = 1, D.interval - 1 do assert(C.endTurn(exp.combat)) end
local back = S.migrate(S.copy(db))
local c = back.current.combat
check(S.validate(back) and D.target(c) and c.zs.heroic, "combat repris")
local hp = c.player.hp
local copy = C.clone(c)
local pierced = C.clone(c)
local foe = D.target(pierced)
C.dealDamage(pierced, pierced.player, foe, 1, true)
check(foe.block > 0 and not D.target(pierced), "perforation")
C.endPlayerTurn(pierced)
check(pierced.player.hp == hp, "garde neutralisée malgré l'absorption")
local target = D.target(copy)
C.dealDamage(copy, copy.player, target, target.block)
C.endPlayerTurn(copy)
check(copy.player.hp == hp and not D.target(copy) and D.target(c), "garde brisée, original intact")
C.endPlayerTurn(c)
check(c.player.hp == hp - D.loss and not D.target(c), "perte fixe avant la riposte")
C.zfire(c, "onHandEnd")
check(c.player.hp == hp - D.loss, "garde consommée")
exp.beaten = ns.Util.copyArr(ns.Zone.ORDER)
exp.zone, exp.phase, exp.result = "blackrock", "done", "won"
local victory, entry = S.finish(db)
local zs = M.zoneInfo(db.meta, "priest", "westfall")
check(entry.mode == "mythic" and not victory.mythicUnlocked and db.meta.classes.priest.mythicWins == 1, "bilan")
check(zs.mythicWins == 1 and not zs.heroicWins and M.relicRank(zs) == 1, "crédit distinct")
check(#M.recordBoss(db.meta, "priest", "westfall", 0, "heroic").keyRelics == 1
  and M.relicRank(zs) == 2, "récompenses communes")
check(not pcall(X.new, { mode = "mythic", key = 1 }), "anciennes clés exclues")

local function fight(zone, group, kind, mode)
  return C.new({ seed = 7, class = "mage", hp = 900, deck = {}, mode = mode,
    encounter = group, kind = kind, zone = zone, stats = true })
end
-- Un coup représentatif par boss renforcé, y compris les coups multiples et
-- les dégâts variables du Drain avec le bourgeon endormi.
local attacks = { nekrosh = "cleave", mirejaw = "snap", gloomfang = "rend", hollowroot = "drain" }
for _,zone in ipairs(ns.Zone.ORDER) do
  for _,group in ipairs(ns.Encounters[zone].boss) do
    local h = fight(zone, group, "boss", "heroic")
    local m = fight(zone, group, "boss", "mythic")
    local e = m.enemies[1]
    check(m.zs.heroic.uid == e.uid and m.zs.mythic and not h.zs.mythic, e.id)
    check(e.maxHp == math.floor(h.enemies[1].maxHp * D.bossHealth(zone, e.id) / 100 + 0.5), e.id)
    for i = 2,#m.enemies do
      check(m.enemies[i].maxHp == h.enemies[i].maxHp, "PV des renforts")
      check(C.calcDamage(m, m.enemies[i], m.player, 10) == C.calcDamage(h, h.enemies[i], h.player, 10),
        "dégâts des renforts")
    end
    local move = attacks[e.id]
    if move then
      local n = fight(zone, group, "boss", "normal")
      e.intent, h.enemies[1].intent, n.enemies[1].intent = move, move, move
      local preview = C.intentInfo(m, e)
      local base = C.intentInfo(h, h.enemies[1]).damage
      local normal = C.intentInfo(n, n.enemies[1]).damage
      check(base >= normal and (ns.Zone.order(zone) >= 4 or base == normal), "dégâts normaux et héroïques " .. e.id)
      check(preview.damage > base and preview.damage == math.floor(base * D.damage[e.id] / 100 + 0.5),
        "intention mythique " .. e.id)
      local hpBefore = m.player.hp
      C.enemyAction(m, e, C.moveOf(e.id, move).actions[1])
      check(hpBefore - m.player.hp == preview.damage * preview.times, "coups annoncés " .. e.id)
    else
      check(C.calcDamage(m, e, m.player, 10) == C.calcDamage(h, h.enemies[1], h.player, 10), e.id)
    end
  end
  local elite = fight(zone, { "gnoll", "gnoll" }, "elite", "mythic")
  local plain = fight(zone, { "gnoll" }, "combat", "mythic")
  check(not (plain.zs and plain.zs.mythic) and elite.enemies[1].hp > plain.enemies[1].hp, zone)
  for i = 1,D.interval - 1 do assert(C.endTurn(elite)) end
  local foe = D.target(elite)
  check(foe and foe.block >= D.shield(zone), zone)
  C.kill(elite, foe)
  local before = elite.player.hp
  C.endPlayerTurn(elite)
  check(elite.player.hp == before and not D.target(elite), "mort sans transfert")
end
print(passed .. " contrôles mythiques réussis")
