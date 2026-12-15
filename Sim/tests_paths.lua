-- Onze histoires spécialisées. Sélection par les talents, déclenchement des
-- objectifs par le moteur de combat, persistance et déblocage individuel.
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local X, Q, C, S, M, U = ns.Expedition, ns.Quest, ns.Combat, ns.Save, ns.Meta, ns.Util
local checks, stories = 0, 0
local function check(ok, label)
  assert(ok, label)
  checks = checks + 1
end
ns.Enemies.path_witness = {
  name = "Witness", hp = 500, pattern = { "wait" },
  moves = { wait = { name = "Wait", intent = "buff", actions = {} },
    hit = { name = "Hit", intent = "attack", actions = { { "attack", 9 } } } },
}
local function open(st, meta, chapter)
  local e = X.new({ class = st.class, seed = 3, unlocks = { quests = meta.quests,
    spec = st.spec, talents = { specialization = 1 }, level = 1 } })
  check(e.unlock.spec == st.spec and e.quest.story == st.id and e.quest.chapter == chapter, st.id .. " priority")
  if e.phase == "start" then assert(X.act(e, { "skipStartRelic" })) end
  if e.zone ~= e.quest.zone then X.enterZone(e, e.quest.zone) assert(X.act(e, { "continue" })) end
  local node = assert(e.map.nodes[e.quest.node])
  e.phase, e.node, e.floor = "map", node.id, node.floor
  Q.enter(e, node)
  check(e.event.id == st.chapters[chapter].event, st.id .. " event")
  return e
end
local function engage(e)
  X.startFight(e, "combat", "quest", X.rollReward(e, "combat"), { group = { "path_witness" } })
  return assert(e.combat)
end
local function resume(e, meta)
  local db = S.new()
  db.current, db.meta = U.copy(e), U.copy(meta)
  check(S.isPlain(db), e.quest.story .. " save")
  local loaded = assert(S.migrate(db).current)
  check(loaded.quest.story == e.quest.story and loaded.combat.round == e.combat.round, e.quest.story .. " load")
  return loaded
end
local function finish(e, lost)
  -- Seul le résultat est forcé. Aucun compteur, crochet ou état de quête n'est injecté.
  local c = e.combat
  if lost then C.kill(c, c.player) else C.kill(c, c.enemies[1]) end
  assert(X.act(e, { "endTurn" }))
end
local function inDeck(e, id)
  for _, t in ipairs(e.deck) do if t.id == id then return true end end
end
local function play(e, id)
  local c = e.combat
  local idx
  for i, t in ipairs(c.hand) do if t.id == id then idx = i break end end
  if not idx then C.addCard(c, id, "hand") idx = #c.hand end
  check(c.hand[idx].id == id, id .. " drawn")
  local ok, why = X.act(e, { "play", idx, 1 })
  check(ok, e.quest.story .. " " .. id .. " " .. tostring(why))
end
local function nextTurn(e, hit)
  local c = e.combat
  if hit then C.forceIntent(c, c.enemies[1], "hit") end
  check(X.act(e, { "endTurn" }) and e.combat == c, e.quest.story .. " next turn")
end
local function turn(e, spec, first)
  local c = e.combat
  if spec == "fire" then
    play(e, "fireball")
  elseif spec == "arcane" then
    check(c.round == 1 and c.player.mana >= 4, "borrowed mana")
    nextTurn(e)
    check(c.player.mana == 2, "repayment")
  elseif spec == "destruction" then
    play(e, "shadow_bolt")
    local hp = c.enemies[1].hp
    play(e, "shadow_bolt")
    check(hp - c.enemies[1].hp == c.enemies[1].maxHp - hp + 2, "pair bonus")
  elseif spec == "arms" and first or spec == "holy" and first then
    local ids = spec == "arms" and { "strike", "defend", "heroic_strike" } or { "smite", "inner_fire", "sw_pain" }
    play(e, ids[1])
    local clone = C.clone(c)
    C.addCard(clone, ids[2], "hand")
    check(C.play(clone, #clone.hand, 1), "clone second distinct card")
    play(e, ids[2])
    check(c.tally.story == 2, "clone did not consume distinct card")
    play(e, ids[3])
  elseif spec == "arms" or spec == "marksmanship" then
    local id = spec == "arms" and "strike" or "arcane_shot"
    play(e, id)
    play(e, id)
  elseif spec == "fury" and first then
    play(e, "strike")
    play(e, "strike")
    nextTurn(e)
    play(e, "strike")
    play(e, "strike")
  elseif spec == "fury" or spec == "combat" then
    local hit, guard = "strike", "defend"
    if spec == "combat" then hit, guard = "sinister_strike", "feint" end
    play(e, hit)
    play(e, guard)
    play(e, hit)
  elseif spec == "discipline" then
    play(e, "pw_shield")
    play(e, "inner_fire")
    nextTurn(e, true)
    check(c.tally.story >= 6, "absorbed direct hit")
  elseif spec == "holy" then
    play(e, "inner_fire")
    local n = c.tally.story
    play(e, "inner_fire")
    check(n == 1 and n == c.tally.story, "one heal per turn")
  elseif spec == "subtlety" then
    play(e, "sinister_strike")
    if first then nextTurn(e) play(e, "sinister_strike") end
  elseif spec == "survival" then
    play(e, "freezing_trap")
    if not first then
      check(not c.tally.story, "trap armed")
      nextTurn(e, true)
      check(#c.traps == 0 and c.tally.story == 1, "trap triggered")
    end
  else error(spec) end
end
local function trial(e, st, meta)
  local early = U.copy(e)
  engage(early)
  finish(early)
  check(early.quest.status == "active" and Q.hasItem(early), st.id .. " incomplete")
  local c = engage(e)
  turn(e, st.spec, true)
  check((c.tally.story or 0) >= st.chapters[1].goal[3], st.id .. " trial")
  local failed = U.copy(e)
  finish(failed, true)
  M.bank(meta, failed)
  check(not meta.quests[st.id], st.id .. " defeat")
  e = resume(e, meta)
  finish(e)
  return e
end
local function relic(e, st, meta)
  local steps = st.chapters[2].goal.steps
  local stageOne, total = false, 0
  for _ = 1, steps[2] do
    local c = engage(e)
    turn(e, st.spec, false)
    local n = c.tally.story or 0
    check(n > 0, st.id .. " relic")
    if total == 0 then
      local lost = U.copy(e)
      finish(lost, true)
      check(lost.quest.progress == 0 and lost.quest.status ~= "done", st.id .. " loss not counted")
    end
    total = total + n
    check(Q.view(e).stage == (total >= steps[2] and 2 or total >= steps[1] and 1 or 0), st.id .. " active stage")
    e = resume(e, meta)
    finish(e)
    if e.quest.status == "done" then break end
    check(e.quest.progress == total and Q.hasItem(e), st.id .. " cumulative")
    if Q.view(e).stage == 1 then stageOne = true end
  end
  check(stageOne and total >= steps[2] and Q.view(e).stage == 2, st.id .. " stages")
  return e
end
local function duel(e, st, meta)
  local action = { "campAction", "quest:" .. st.id }
  local hp, goal = e.hp, st.chapters[3].goal
  e.phase, e.hp = "campfire", goal.cost
  check(not X.act(e, action) and not e.combat, st.id .. " lethal price")
  e.hp = hp
  check(X.act(e, action) and e.quest.fight and e.hp == hp - goal.cost, st.id .. " pay once")
  check(e.combat.enemies[1].id == goal.fight[1], st.id .. " keeper")
  e = resume(e, meta)
  local failed = U.copy(e)
  finish(failed, true)
  M.bank(meta, failed)
  check(meta.quests[st.id] == 2 and not M.heroicOpen(meta), st.id .. " defeat")
  -- Vérifier les trois mouvements de la vraie rencontre avant la victoire.
  for _, move in ipairs({ "first", "second", "third" }) do
    C.forceIntent(e.combat, e.combat.enemies[1], move)
    C.gainBlock(e.combat, e.combat.player, 50)
    nextTurn(e)
  end
  finish(e)
  return e
end
local function run(st)
  local meta = M.new()
  local declined = open(st, meta, 1)
  check(X.act(declined, { "choose", 2 }) and not Q.hasItem(declined) and declined.quest.status == "declined", st.id)
  M.bank(meta, declined)
  check(not meta.quests[st.id], st.id .. " declined")
  for i, test in ipairs({ trial, relic, duel }) do
    local db = S.new()
    db.meta = meta
    check(not S.start(db, { class = st.class, mode = "heroic", path = st.legendary, seed = 1 }), st.id .. " locked")
    local e = open(st, meta, i)
    check(X.act(e, { "choose", 1 }) and Q.hasItem(e), st.id .. " accepted")
    e = test(e, st, meta)
    local id = i == 3 and st.legendary or st.chapters[i].reward[1][2]
    check(e.quest.status == "done" and inDeck(e, id) and (i == 2 or not Q.hasItem(e)), st.id .. " reward " .. i)
    M.bank(meta, e)
    check(meta.quests[st.id] == i and M.heroicOpen(meta) == (i == 3), st.id .. " unlock " .. i)
    check(Q.legendaryUnlocked(meta, st.legendary) == (i == 3), st.id .. " path " .. i)
  end
  local db = S.new()
  db.meta = meta
  local e = assert(S.start(db, { class = st.class, mode = "heroic", path = st.legendary, seed = 3 }))
  check(e.mode == "heroic" and e.legend == st.legendary and inDeck(e, st.legendary), st.id .. " heroic")
  local c = engage(e)
  check(c.spell and c.spell.id == ns.Cards[st.legendary].spellOverride, st.id .. " spell")
  stories = stories + 1
  print("OK", st.id)
end
for _, class in ipairs({ "mage", "warlock", "warrior", "priest", "rogue", "hunter" }) do
  for _, id in ipairs(Q.stories(class)) do
    if ns.Quests[id].specialized then run(ns.Quests[id]) end
  end
end
check(stories == 11, "eleven specialized stories")
print(checks, "ALL PASS")
