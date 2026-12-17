-- lua5.1 Sim/tests_heroic.lua
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local C, M, S, X, R = ns.Combat, ns.Meta, ns.Save, ns.Expedition, ns.Record
local passed = 0
local function check(value, why)
  assert(value, why)
  passed = passed + 1
end
local function boss(zone, mode, kind)
  local deck = {}
  for i = 1, 10 do deck[i] = { id = "inner_fire", uid = i, up = false } end
  local c = C.new({ class = "priest", hp = 90, deck = deck, seed = 41, stats = true,
    encounter = ns.Encounters[zone].boss[1], kind = kind or "boss", zone = zone, mode = mode })
  c.player.mana = 10
  return c
end
local function play(c, n)
  for _ = 1, n do
    for i, card in ipairs(c.hand) do
      if card.id == "inner_fire" then assert(C.play(c, i)) break end
    end
  end
end
local function reactions(c) return (c.stats.zone or {}).heroicReactions or 0 end

-- Un combat réel par zone. Les cartes de défense rendent les réactions observables
-- sans faire passer le boss dans une autre phase.
for _, zone in ipairs(ns.Zone.ORDER) do
  local c = boss(zone, "heroic")
  local n = boss(zone, "normal")
  check(c.zs.heroic.uid == c.enemies[1].uid, zone)
  check(not (n.zs and n.zs.heroic), zone .. " normal")
  if ns.Zone.order(zone) <= 3 then
    check(n.enemies[1].hp == c.enemies[1].hp, zone .. " mêmes PV en début de campagne")
  else
    check(n.enemies[1].hp < c.enemies[1].hp, zone .. " boss renforcé")
    check(C.calcDamage(n, n.enemies[1], n.player, 20) < C.calcDamage(c, c.enemies[1], c.player, 20),
      zone .. " coups renforcés")
  end
  local elite = boss(zone, "heroic", "elite")
  check(not (elite.zs and elite.zs.heroic), zone .. " elite")
  check(#M.keyRelics("warlock", zone) == 3, zone .. " relics")
  play(n, 4)
  check(reactions(n) == 0, zone)
  if zone == "wetlands" then
    check(c.enemies[1].block == n.enemies[1].block + 10, "Blood Oath")
  elseif zone == "westfall" then
    play(c, 2)
    check(#c.enemies == 1 and reactions(c) == 0, "early ambush")
    local copy = C.clone(c)
    play(c, 1)
    check(c.enemies[2].id == "defias_sapper" and c.enemies[2].intent ~= nil, "sapper")
    check(not copy.zs.heroic.called and #copy.enemies == 1, "clone isolation")
    copy.enemies[1].st.stunned = 1
    play(copy, 1)
    check(#copy.enemies == 1, "stun")
    C.endTurn(c)
    play(c, 3)
    check(#c.enemies == 2 and reactions(c) == 2, "one sapper per encounter")
  elseif zone == "duskwood" then
    play(c, 2)
    local found = false
    for _, inst in ipairs(c.hand) do if inst.id == "fevered_plague" then found = true end end
    check(found, "Plague Script")
  elseif zone == "stranglethorn" then
    play(c, 3)
    check(ns.Stranglethorn.hexedCount(c) == 1, "Twisted Offering")
  elseif zone == "swamp" then
    local hp = c.player.hp
    play(c, 3)
    check(c.player.hp == hp - 5, "Nightmare")
  elseif zone == "steppes" then
    local left = c.zs.steppes.left
    play(c, 4)
    check(c.zs.steppes.left == left - 1, "Flashpoint")
  elseif zone == "blackrock" then
    play(c, 4)
    check(c.zs.heroic.echo == 1, "Shadow Echo")
  end
  check(reactions(c) == ((zone == "westfall" or zone == "duskwood") and 2 or 1), zone .. " reaction count")
  check(S.isPlain(c), zone .. " plain combat")
end

-- Vérifie le bandeau sur le même état que le moteur, sans dépendance au client.
ns.Art = {}
assert(loadfile(root .. "/UI/ZoneView.lua"))("SlayTheDragon", ns)
local function band(c, needle)
  local line = ns.ZoneView.heroicLine(c, ns.Heroic.rules[c.zone])
  check(line and line:find(needle, 1, true), (line or "nil") .. " sans " .. needle)
end
local function use(c, id, index)
  for i, t in ipairs(c.hand) do
    if t.id == id then check(C.play(c, i, index), id) return end
  end
  error("missing " .. id)
end
do
  local c = boss("westfall", "heroic")
  play(c, 3)
  C.kill(c, c.enemies[2])
  local resumed = ns.Util.copy(c)
  band(resumed, "Disarmed")
  C.endTurn(resumed)
  play(resumed, 3)
  check(resumed.turn.played == 3 and reactions(resumed) == 1, "sapper death persists")
end
do
  local c = boss("duskwood", "heroic")
  local e = c.enemies[1]
  check(e.block == 6 and e.st.unholy_shield, "plague ward")
  use(c, "morbents_bane", 1)
  check(not e.st.unholy_shield and e.block == 0, "bane removes both defenses")
  band(c, "Shield down")
  play(c, 1)
  check(reactions(c) == 1, "curse disabled")
  C.applyStatus(c, e, "unholy_shield", 1)
  C.endTurn(c)
  check(e.block >= 6 and reactions(c) == 2, "ward restored")
  play(c, 2)
  check(reactions(c) == 3, "plague enabled")
end
do
  local c = boss("wetlands", "heroic")
  band(c, "+10 Absorb")
  C.kill(c, c.enemies[2])
  check(not c.enemies[1].st.armor_broken, "ally remaining")
  C.kill(c, c.enemies[3])
  check(c.enemies[1].st.armor_broken == 1, "last ally falls")
  band(c, "Alone")
end
do
  for i = 1, 3 do
    local c = boss("stranglethorn", "heroic")
    ns.Stranglethorn.hexNow(c, c.enemies[1])
    play(c, i - 1)
    use(c, "hexed")
    play(c, 3 - i)
    check(ns.Stranglethorn.hexedCount(c) == 0 and reactions(c) == 0 and c.turn.played == 3, "offering " .. i)
    band(c, "Accepted")
  end
end
do
  local c = boss("swamp", "heroic")
  local e = c.enemies[1]
  C.asEffect(c, "card", false, C.enterPhase, c, e, 1)
  local hp = c.player.hp
  C.kill(c, c.enemies[2])
  band(c, "Safe")
  play(c, 3)
  check(c.player.hp == hp and ns.Swamp.asleep(e), "dream preserved")
end
do
  local c = boss("steppes", "heroic")
  local left = c.zs.steppes.left
  for i = 1, 2 do C.kill(c, C.spawn(c, "ember_worg", c.enemies[1])) end
  band(c, "Safe")
  C.drawCards(c, 3)
  play(c, 4)
  check(c.zs.steppes.left == left and not c.zs.heroic.doused, "one suppressed")
  play(c, 4)
  check(c.turn.played == 8 and c.zs.steppes.left == left - 1, "no stacking")
end

local function land(id)
  local deck = { { id = id, uid = 1 } }
  local class = ns.Cards[id].class
  for i, base in ipairs(ns.Classes[class].deck) do deck[i + 1] = { id = base, uid = i + 1 } end
  local c = C.new({ class = class, deck = deck, hp = 90, maxHp = 90, seed = 41, stats = true,
    encounter = ns.Encounters.blackrock.boss[1], kind = "boss", zone = "blackrock", mode = "heroic" })
  local e = c.enemies[1]
  C.enterPhase(c, e, 1)
  e.hp = math.floor(e.maxHp * 0.6)
  return c, e
end

-- Le miroir est visible pour chaque voie dès l'atterrissage.
for id, def in pairs(ns.Cards) do
  if def.rarity == "legendary" then
    local c, e = land(id)
    check(ns.Heroic.mirror(c, e) and ns.ZoneViews.heroic.enemyInfo(c, e)[1].lines[1], id)
    band(c, id == "druid_of_the_grove" and "First heal" or "Spell Mirror")
    C.enterPhase(c, e, 2)
    check(not ns.Heroic.mirror(c, e) and S.isPlain(c), id .. " last phase")
  end
end
do
  local c = boss("blackrock", "heroic")
  local e = c.enemies[1]
  C.enterPhase(c, e, 1)
  play(c, 2)
  check(reactions(c) == 1 and not ns.Heroic.mirror(c, e), "no legendary")
  C.enterPhase(c, e, 2)
  check(not c.zs.heroic.last, "phase clears remembered type")
  local bone = C.spawn(c, "bone_construct", e)
  check(ns.Heroic.shadowHit(c, e) == 8, "bone strengthens echo")
  C.kill(c, bone)
  check(ns.Heroic.shadowHit(c, e) == 6, "bone death weakens echo")
end
do
  local c, e = land("borrowed_hour")
  local hp = c.player.hp
  local stunned = C.clone(c)
  stunned.enemies[1].st.stunned = 1
  check(C.castSpell(stunned) and stunned.player.hp == hp, "stunned mirror")
  local strike = C.calcDamage(c, e, c.player, 4)
  band(c, "Strike " .. strike)
  check(C.castSpell(c) and c.player.hp == hp - strike, "borrowed echo")
  band(c, "Spent")
  check(C.castCount(c) == 0 and c.cls.debt == 2 and reactions(c) == 1, "no spell copy")
end
do
  local c, e = land("golden_thread")
  c.cls.penance = 3
  check(C.castSpell(c) and e.block == 8, "guard mirror")
end
do
  local c, e = land("everlasting_affliction")
  c.player.res = 2
  local hp = e.hp
  check(C.castSpell(c) and e.hp == hp + 5, "life mirror")
  c.player.res = 2
  check(C.castSpell(c) and e.hp == hp + 5 and reactions(c) == 1, "at most once")
end
do
  local c = land("legion_call")
  check(C.castSpell(c) and c.enemies[4].id == "bone_construct", "bone mirror")
  C.fire(c, "onClassSpell", c.spell)
  check(#c.enemies == 4, "one bone")
end
do
  local c, e = land("druid_of_the_grove")
  local hp, target = c.player.hp, e.hp
  C.heal(c, c.party[1], 3)
  c.cardCtx = { copy = true }
  C.heal(c, c.party[1], 3)
  c.cardCtx = { potion = true }
  C.heal(c, c.party[1], 3)
  c.cardCtx = nil
  check(c.player.hp == hp and not c.zs.heroic.echo, "passive healing and copies ignored")
  check(C.castSpell(c, 1) and c.player.hp == hp - 7 and e.hp == target + 7, "grove drain")
  c.cardCtx = {}
  C.heal(c, c.party[1], 3)
  c.cardCtx = nil
  check(c.player.hp == hp - 7 and reactions(c) == 1, "grove once")
end
do
  local c, e = land("phoenix_crown")
  e.mem.phase = nil
  e.hp = math.floor(e.maxHp * 0.75) + 1
  c.cls.heat = 3
  check(C.castSpell(c, 1) and e.mem.phase == 1, "spell causes landing")
  check(not c.zs.heroic.echo and reactions(c) == 0, "landing doesn't echo its cause")
end

local db = S.new()
local o = { mode = "heroic", class = "mage", seed = 7 }
check(not S.start(db, o), "locked")
db.meta.quests.warlock_affliction = 2
check(not S.start(db, o), "incomplete")
local unlock = assert(S.start(db, { class = "warlock", seed = 2 }))
unlock.quest.status = "done"
S.settle(db)
check(M.heroicOpen(db.meta), "immediate unlock")
local summary = S.abandon(db, 3)
check(summary.heroicUnlocked, "unlock survives abandonment")
local exp = assert(S.start(db, o))
check(not exp.legend and #exp.affixes == 0 and exp.mode == "heroic", "other class")
check(R.live(db).start.mode == "heroic", "record")
X.startFight(exp, "boss")
local c = exp.combat
c.turn.played = 2
local beforeHooks = ns.Util.copy(db)
beforeHooks.current.combat.hk = { onCardCommitted = true, onPlay = true }
local back = S.migrate(beforeHooks)
check(back.current.combat.hk.onPlay and back.current.combat.hk.onHeal
  and back.current.combat.hk.onEnemyDeath, "resume merges heroic hooks")
check(S.validate(back) and back.current.combat.zs.heroic and back.current.combat.turn.played == 2, "resume")
local restored = back.current.combat
restored.hand = { { id = "mana_shield", up = false, uid = 42 } }
check(C.play(restored, 1) and restored.enemies[2].id == "defias_sapper", "resume reaction")
for i = 1, 4 do
  if i > 1 then exp = assert(S.start(db, o)) end
  exp.beaten = { "westfall" }
  local a = S.settle(db)
  check(#a[1].keyRelics == (i <= 3 and 1 or 0) and #S.settle(db) == 0, "reward count")
  S.abandon(db, i)
  check(M.zoneInfo(db.meta, "mage", "westfall").heroicWins == i, "idempotent")
  check(M.unlocks(db.meta, "mage").won.westfall == math.min(2*i-1, 5), "earned tier")
end
local zs = M.zoneState(db.meta, "rogue", "duskwood")
zs.won, zs.bestKey = true, 3
local gain = M.recordBoss(db.meta, "rogue", "duskwood", 0, "heroic")
check(#gain.keyRelics == 1 and M.relicRank(zs) == 3 and zs.bestKey == 3, "legacy credit")
local old = S.new()
old.version = 10
old.current = X.new({ class = "mage", key = 3, seed = 44 })
local kept = S.migrate(old).current
check(old.version == S.VERSION and S.validate(old), "migration from v10")
check(kept and #kept.affixes == 3 and kept.mode == nil, "legacy run")
check(not S.start(S.new(), { mode = "unknown" }), "unknown mode")
-- Rejouer les décisions réelles du bot, sans substitutions manuelles.
local run = S.new()
local _, final = ns.SimExpedition.play({ seed = 8, class = "warlock", bot = "human", zones = 7,
  mode = "heroic", legendary = "everlasting_affliction", questDone = 3, maxZone = "westfall",
  onNew = function(e, opts) run.current = e R.begin(run, e, opts) end,
  act = function(_, a) return S.act(run, a) end })
local replay = R.replay(run.records[1])
check(not replay.diverged and replay.exp.mode == "heroic" and replay.exp.hp == final.hp
  and replay.exp.result == final.result and replay.exp.legend == final.legend, "replay")
print(passed .. " réussis, 0 échoués")
print("ALL PASS")
