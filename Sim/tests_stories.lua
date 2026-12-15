-- Histoires et légendaires du lot 1. Affliction est couverte par tests_quests.lua.
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local X, Q, C, M, S, Card = ns.Expedition, ns.Quest, ns.Combat, ns.Meta, ns.Save, ns.Card
local checks = 0
local function check(ok, label)
  assert(ok, label)
  checks = checks + 1
end
ns.Enemies.witness = { name = "Witness", hp = 400, pattern = { "wait" },
  moves = { wait = { name = "Wait", intent = "buff", actions = {} } } }
local function fight(class, ids, up)
  local deck = {}
  for _, id in ipairs(ids) do deck[#deck + 1] = { id = id, up = up or false } end
  local c = C.new({ class = class, deck = deck, seed = 12, hp = 40, maxHp = 70, encounter = { "witness", "witness" } })
  c.player.mana = 20
  return c
end
local function play(c, id)
  for i, t in ipairs(c.hand) do
    if t.id == id then
      local ok, why = C.play(c, i, 1)
      check(ok, id .. " " .. tostring(why))
      return
    end
  end
  error("missing " .. id)
end
local function start(st, meta)
  local e = X.new({ seed = 3, class = st.class, unlocks = { quests = meta.quests, talents = st.class == "warlock" and { specialization = 1 }, spec = st.spec, level = 1 } })
  if e.phase == "start" then X.act(e, { "skipStartRelic" }) end
  if e.zone ~= e.quest.zone then X.enterZone(e, e.quest.zone); X.act(e, { "continue" }) end
  local node = assert(e.map.nodes[e.quest.node])
  e.phase, e.node, e.floor = "map", node.id, node.floor
  Q.enter(e, node)
  return e
end
local function win(e)
  for _, enemy in ipairs(e.combat.enemies) do if not enemy.dead then C.kill(e.combat, enemy) end end
  assert(X.act(e, { "endTurn" }))
end
local function inDeck(e, id)
  for _, t in ipairs(e.deck) do if t.id == id then return true end end
end
local function addProgress(c, class, chapter)
  if chapter == 2 then
    if class == "druid" then C.fire(c, "onShift", "cat", "bear")
    elseif class == "mage" then C.applyStatus(c, c.enemies[1], "demoralized", 1)
    elseif class == "warrior" then C.fire(c, "afterHit", c.enemies[1], 0, 1)
    else C.gainRes(c, -1); C.gainRes(c, 1) end
  elseif class == "druid" then C.fire(c, "onShift", "bear", "cat")
  elseif class == "hunter" then ns.Hunter.petAttack(c, "auto")
  elseif class == "mage" then
    C.applyStatus(c, c.enemies[1], "demoralized", 1)
    C.fire(c, "beforeCard", {}, { def = ns.Cards.frostbolt, target = c.enemies[1] })
  elseif class == "priest" then
    c.turn.bySchool.holy, c.turn.bySchool.shadow = 1, 1
    C.fire(c, "onCardCommitted", {}, ns.Cards.sw_pain, c.enemies[1])
  elseif class == "rogue" then C.fire(c, "onParry", c.enemies[1], 4)
  elseif class == "warrior" then C.fire(c, "afterHit", c.enemies[1], 0, 5)
  elseif class == "warlock" then C.fire(c, "onPayHp", 1, { id = "corruption" }) end
end
local function testStory(st)
  local meta = M.new()
  local sid = st.id
  check(not M.heroicOpen(meta), sid)
  local refused = start(st, meta)
  check(X.act(refused, { "choose", 2 }) and refused.quest.status == "declined" and not Q.hasItem(refused), sid)
  M.bank(meta, refused)
  check(not meta.quests[sid], sid)
  for i, ch in ipairs(st.chapters) do
    local e = start(st, meta)
    check(e.quest.story == sid and e.quest.chapter == i and e.event.id == ch.event, sid)
    check(X.act(e, { "choose", 1 }) and Q.hasItem(e), sid)
    if i < 3 then
      local function engage()
        X.startFight(e, "combat", "quest", X.rollReward(e, "combat"), { group = { "witness" } })
        return e.combat
      end
      local c = engage()
      local n = i == 1 and ch.goal[3] or ch.goal.steps[1]
      for k = 1 + (c.tally.story or 0), n - 1 do addProgress(c, st.class, i) end
      if i == 2 then addProgress(c, st.class, i); check(Q.view(e).stage == 1, sid) end
      win(e)
      check(e.quest.status == "active", sid .. " early")
      c = engage()
      local last = i == 1 and n or ch.goal.steps[2] - n
      for k = 1 + (c.tally.story or 0), last do addProgress(c, st.class, i) end
      local db = S.new()
      db.current, db.meta = ns.Util.copy(e), ns.Util.copy(meta)
      e = assert(S.migrate(db).current)
      check(e.combat.tally.story == last, sid .. " saved tally")
      win(e)
      local reward = ch.reward[1][2]
      check(inDeck(e, reward) and ns.Cards[reward].questUnlock[1] == sid, reward)
      if i == 1 then check(not Q.hasItem(e) and ns.Cards[reward].temporary, reward) end
    else
      e.phase = "campfire"
      local hp = e.hp
      e.hp = ch.goal.cost
      check(not X.act(e, { "campAction", "quest:" .. sid }), sid .. " lethal cost")
      e.hp = hp
      check(X.act(e, { "campAction", "quest:" .. sid }) and e.quest.fight, sid)
      check(e.combat.enemies[1].id == ch.goal.fight[1] and e.hp == hp - ch.goal.cost, sid)
      local loss = ns.Util.copy(e)
      C.kill(loss.combat, loss.combat.player)
      assert(X.act(loss, { "endTurn" }))
      M.bank(meta, loss)
      check(not M.heroicOpen(meta) and meta.quests[sid] == 2, sid .. " loss")
      win(e)
      check(not Q.hasItem(e) and inDeck(e, st.legendary), sid)
    end
    check(e.quest.status == "done", sid .. " chapter " .. i)
    M.bank(meta, e)
    check(meta.quests[sid] == i and M.heroicOpen(meta) == (i == 3), sid)
  end
  local db = S.new()
  db.meta = meta
  check(S.start(db, { class = st.class, mode = "heroic", path = st.legendary, seed = 1 }), sid)
  check(db.current.legend == st.legendary, sid)
  local other = S.new()
  other.meta = meta
  check(S.start(other, { class = "priest", mode = "heroic", seed = 2 }) and not other.current.legend, sid)
  print("OK", sid)
end
for _, class in ipairs({ "druid", "hunter", "mage", "priest", "rogue", "warrior", "warlock" }) do
  for _, id in ipairs(Q.stories(class)) do
    if id ~= "warlock_affliction" and id ~= "druid_restoration" and not ns.Quests[id].specialized then testStory(ns.Quests[id]) end
  end
end

local c = fight("druid", { "the_wild_within", "wrath", "thick_hide", "wrath" })
play(c, "thick_hide")
local b = c.player.block
play(c, "wrath")
check(c.player.block == b + 4, "bear")
local w = fight("warrior", { "immovable_object" })
check(w.player.block == 8 and C.modify(w, "blockKeep", 0, 12) == 10, "block")
local m = fight("mage", { "eternal_winter", "frostbolt", "frostbolt" })
play(m, "frostbolt")
check(m.enemies[1].st.demoralized == 2, "frost")
play(m, "frostbolt")
check(m.enemies[1].hp == 386, "frozen hit")
local r = fight("rogue", { "last_whisper", "sinister_strike", "sinister_strike" })
play(r, "sinister_strike"); play(r, "sinister_strike")
check(r.enemies[1].st.pain == 3, "one poison")
C.kill(r, r.enemies[1])
check(r.enemies[2].st.pain == 3, "spread")
local p = fight("priest", { "surrender_to_madness", "sw_pain", "sw_pain" })
play(p, "sw_pain"); play(p, "sw_pain")
check(p.player.hp == 39 and p.player.mana == 19, "madness once")
local h = fight("hunter", { "pack_echo", "disengage", "arcane_shot" })
play(h, "beast_mastery_disengage"); play(h, "arcane_shot")
check(h.player.res >= 2, "echo")
local d = fight("warlock", { "legion_call", "corruption", "summon_imp", "soul_link" })
check(d.spell.id == "implosion" and ns.Warlock.imps(d) == 2, "spell")
play(d, "legion_corruption")
play(d, "summon_imp")
play(d, "legion_soul_link")
check(ns.Warlock.imps(d) == 4 and d.player.hp == 37 and d.player.res == 1, "brood")
local copy = C.clone(d)
C.endTurn(copy)
check(copy.enemies[1].hp + copy.enemies[2].hp < 792, "volley and major demon")
check(d.enemies[1].hp == 400 and d.enemies[2].hp == 400, "isolated")
check(C.castSpell(d) and not C.canCastSpell(d), "one detonation")
check(d.enemies[1].hp == 378 and d.enemies[2].hp == 378 and d.player.hp == 42, "blast and heal")
check(d.player.res == 0 and ns.Warlock.demon(d).id == "summon_imp", "major demon survives")
for id, alt in pairs(ns.Cards.legion_call.transforms) do
  check(Card.tiers(id) == Card.tiers(alt), alt)
  for level = 0, Card.tiers(id) do
    local battle = fight("warlock", { "soul_leech", "legion_call", id }, level)
    battle.player.res = 4
    play(battle, alt)
    C.endTurn(battle)
    check(ns.Warlock.imps(battle) <= ns.Warlock.IMP_CAP, alt)
  end
end
for shards = 0, 3 do
  local brood = fight("warlock", { "legion_call" })
  brood.player.res = shards
  ns.Warlock.impVolley(brood)
  check(brood.enemies[1].hp + brood.enemies[2].hp == (shards >= 2 and 794 or 796), "volley " .. shards)
  check(brood.player.res == shards and ns.Warlock.blast(brood) == 5, "shards preserved")
end
for n, dmg in ipairs({ 2, 5, 10, 18, 31, 52 }) do
  local x = fight("warlock", { "legion_call" })
  x.cls.imps = n
  check(ns.Warlock.blast(x) == dmg and C.castSpell(x), "blast " .. n)
  check(x.enemies[1].hp == 400 - dmg and x.enemies[2].hp == 400 - dmg, "blast hits all")
  check(x.player.mana == 19 and x.cls.imps == 0 and not C.canCastSpell(x), "sacrifice")
  local v = C.clone(copy)
  v.cls.imps = n
  check(ns.Warlock.blast(v) == dmg + n, "volatile bond " .. n)
end
-- Les sorts des sept autres histoires partagent le bouton du sort de classe.
-- Leur disponibilité et leurs réserves doivent survivre à la copie d'un combat.
local function tooltip(x)
  local def = Card.def(x.spell)
  return def.preview(x).value
end
check(c.spell.id == "primal_union" and tooltip(c) == "2/3", "two forms")
local x = C.clone(c)
check(C.castSpell(x) and x.player.block == c.player.block + 5 and x.enemies[1].hp == c.enemies[1].hp, "union early")
check(tooltip(c) == "2/3" and tooltip(x) == "0/3", "tracks isolated")
ns.Druid.shift(c, "cat")
local before = c.player.block
check(tooltip(c) == "3/3" and C.castSpell(c) and c.enemies[2].hp == 392 and c.player.block == before, "union full")
local tracker = fight("druid", { "the_wild_within", "maul" })
play(tracker, "feral_maul")
check(tooltip(tracker) == "2/3", "bear and cat")
check(not C.castSpell(w) and w.player.block == 8 and w.player.mana == 20, "target required")
w.player.block = 25
check(C.castSpell(w, 2) and w.player.block == 10 and w.enemies[2].hp == 385, "breaker cap")
check(not C.canCastSpell(w), "breaker lock")
C.endTurn(w)
check(C.canCastSpell(w), "breaker reset")
check(tooltip(m) == "15" and C.castSpell(m), "fracture")
check(m.enemies[1].hp == 371 and m.enemies[1].st.demoralized == 1 and m.enemies[2].hp == 400, "ice remainder")
local ice = fight("mage", { "eternal_winter", "arcane_blast" })
check(not C.canCastSpell(ice), "no ice")
play(ice, "frost_arcane_blast")
check(tooltip(ice) == "10", "lance")
local poison = fight("rogue", { "last_whisper" })
poison.enemies[1].hp, poison.enemies[1].st.pain, poison.enemies[2].st.pain = 10, 9, 2
check(tooltip(poison) == "42" and C.castSpell(poison), "venom")
check(poison.enemies[1].dead and poison.enemies[2].st.pain == 4 and poison.enemies[2].hp == 388,
  "spread only the remainder and never consume new poison")
check(C.castSpell(p) and p.player.hp == 43 and p.enemies[1].hp == 400, "early pulse")
local void = fight("priest", { "surrender_to_madness", "smite" })
play(void, "shadow_smite")
check(void.player.hp == 39 and void.player.mana == 20 and void.player.res == 1, "shadow smite")
void.player.res = 7
check(tooltip(void) == "5/5" and C.castSpell(void) and not C.canCastSpell(void), "pulse cap")
check(void.player.res == 2 and void.player.hp == 49 and void.enemies[2].hp == 390, "pulse full")
check(tooltip(h) == "1/3" and C.castSpell(h) and tooltip(h) == "0/3", "pack attack")
local lone = fight("hunter", { "pack_echo", "lone_wolf", "serpent_sting", "serpent_sting", "arcane_shot" })
play(lone, "beast_mastery_serpent_sting")
play(lone, "beast_mastery_serpent_sting")
play(lone, "chimaera_shot")
local hp = lone.enemies[1].hp
check(tooltip(lone) == "3/3" and C.castSpell(lone) and lone.enemies[1].hp == hp - 18, "lone pack")
for _, n in ipairs({ 2, 3 }) do
  local tax = fight("warlock", { "everlasting_affliction", "soul_leech" })
  tax.player.res, tax.enemies[1].st.pain = n, 20
  check(tax.spell.id == "soul_tithe" and C.castSpell(tax) and tax.player.hp == 40 + n * 5, "tithe heal")
  check(tax.player.block > 0 and tax.enemies[2].st.pain == (n == 3 and 1 or nil), "leech and threshold")
end
local bond = fight("warlock", { "everlasting_affliction", "soul_link" })
play(bond, "soul_link")
bond.player.res = 3
check(C.castSpell(bond) and bond.player.res == 1 and not bond.enemies[2].st.pain, "tithe keeps shard")
for _, leg in pairs(ns.Cards) do
  if Card.isLegendary(leg) and leg.id ~= "legion_call" then
    check(ns.Cards[leg.spellOverride].class == leg.class, leg.id)
    for id, alt in pairs(leg.transforms) do
      check(Card.tiers(id) == Card.tiers(alt), alt)
      for level = 0, Card.tiers(id) do
        local battle = fight(leg.class, { leg.id, id }, level)
        battle.player.res = 3
        play(battle, alt)
        C.endTurn(battle)
        check(battle.player.hp > 0 and battle.spell.id == leg.spellOverride, alt)
      end
    end
  end
end
local normal = fight("warlock", { "corruption" })
check(normal.spell.id == "siphon_life" and normal.hand[1].id == "corruption", "unchanged")
local unlocks = Q.chapterUnlocks("druid_feral", 3)
check(unlocks.legendary == "the_wild_within" and #unlocks.alternatives == 3, "four rewards")
for _, id in ipairs(unlocks.alternatives) do
  local db = S.new()
  db.meta.quests.druid_feral = 2
  check(not Q.legendaryUnlocked(db.meta, id) and not S.start(db, { class = "druid", path = id, seed = 1 }), id)
  db.meta.quests.druid_feral = 3
  db = S.migrate(db)
  check(Q.legendaryUnlocked(db.meta, id) and #Q.legendaries(db.meta, "druid") == 5, id)
  check(not S.start(db, { class = "mage", path = id, seed = 1 }), "class restriction")
  local e = assert(S.start(db, { class = "druid", path = id, seed = 1, mode = "heroic" }))
  check(inDeck(e, id) and not inDeck(e, "the_wild_within"), "single legendary")
  e.deck = { { id = id, up = false }, { id = "borrowed_hide", up = false } }
  X.startFight(e, "combat", "quest", X.rollReward(e, "combat"), { group = { "witness" } })
  local battle = e.combat
  play(battle, ns.Cards[id].transforms.borrowed_hide)
  check(battle.tally["used:borrowed_hide"] == 1, "single use")
  e = S.migrate(ns.Util.copy(db)).current
  check(e.combat.cls.form == ns.Cards[id].permanentForm, "resume")
  win(e)
  check(not inDeck(e, "borrowed_hide"), "remove original")
end
local function replayPath(class, path)
  local recorded = S.new()
  local _, final = ns.SimExpedition.play({ seed = 7, class = class, bot = "human", zones = 7,
    mode = "heroic", legendary = path, questDone = 3, maxZone = "westfall",
    onNew = function(e, opts) recorded.current = e; ns.Record.begin(recorded, e, opts, {}) end,
    act = function(_, a) return S.act(recorded, a) end })
  local replay = ns.Record.replay(recorded.records[1])
  check(not replay.diverged and replay.exp.hp == final.hp and replay.exp.legend == path, "replay " .. path)
end
replayPath("warlock", "legion_call")
replayPath("druid", "druid_of_the_grove")
for _, id in ipairs(unlocks.alternatives) do replayPath("druid", id) end
for _, class in ipairs({ "hunter", "mage", "priest", "rogue", "warrior", "warlock" }) do
  for _, sid in ipairs(Q.stories(class)) do
    local st = ns.Quests[sid]
    if st.specialized then replayPath(class, st.legendary) end
  end
end
print(checks, "ALL PASS")
