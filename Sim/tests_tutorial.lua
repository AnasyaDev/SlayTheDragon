-- lua5.1 Sim/tests_tutorial.lua
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local T, S, R, U = ns.Tutorial, ns.Save, ns.Record, ns.Util
local total = 0
local function check(ok, label)
  assert(ok, label)
  total = total + 1
end

local function begin(class, seed, solo)
  local db = S.new()
  local s = T.init(db)
  check(T.view(db, {kind="start"}).key == "welcome", "accueil")
  if solo then
    s.phase = nil
  else
    T.advance(db)
    check(T.view(db, {kind="start"}).key == "classes", "portraits")
    T.selected(db, class)
    check(T.view(db, {kind="start"}).title == T.classes[class].title, "profil")
    T.advance(db)
    check(s.phase == "go", "départ")
  end
  local stage = T.training(db, class, "normal")
  check(stage == (solo and "class" or "intro"), "rencontre")
  local e = assert(S.start(db, {class=class, mode="normal", seed=seed, tutorialFight=stage}))
  T.started(db, e)
  return db, e, s
end

local function act(db, ...)
  local a, c = {...}, db.current.combat
  local card = c and a[1] == "play" and c.hand[a[2]]
  assert(S.act(db, a))
  T.acted(db, a, card and card.id, c)
end

local function page(db, kind, expected)
  local p = T.view(db, {kind=kind})
  check(p and p.key == expected, expected .. " attendu, obtenu " .. tostring(p and p.key))
  return p
end
local function resume(db, kind, expected)
  check(S.validate(db), "état non sérialisable")
  local saved = S.migrate(S.copy(db))
  T.init(saved)
  local p = page(saved, kind, expected)
  return saved, p
end
local function replay(db)
  local rec = assert(R.live(db))
  local out = R.replay(rec)
  check(not out.diverged and out.n == #rec.a, "historique du guide")
  local c, r = db.current.combat, out.exp.combat
  check(c.enemies[1].id == r.enemies[1].id and c.enemies[1].hp == r.enemies[1].hp
    and c.player.hp == r.player.hp and c.round == r.round and #c.hand == #r.hand, "rejeu du tour")
  for i, card in ipairs(c.hand) do check(card.id == r.hand[i].id, "ordre de pioche") end
end

local count = 0
for class, lesson in pairs(T.classes) do
  count = count+1
  for seed = 1, 24 do
    local db, e, s = begin(class, seed)
    page(db, "map", "map")
    T.advance(db)
    page(db, "map", "paths")
    local deck = #e.deck
    act(db, "path", e.map.start[1+(seed % #e.map.start)])
    local c = e.combat
    check(c.enemies[1].id == "time_echo" and not e.tutorialFight, class .. " premier combat")
    for i, id in ipairs(lesson.hand) do check(c.hand[i].id == id, class .. " carte " .. i) end
    for _, key in ipairs({"enemies","intent","health","mana","attack","guard","class","practice"}) do
      local p = page(db, "combat", key)
      if seed == 1 then resume(db, "combat", key) end
      if p.index then act(db, "play", p.index, 1) else T.advance(db) end
    end
    if #lesson.plays == 2 then act(db, "play", page(db, "combat", "practice").index, 1) end
    page(db, "combat", "turn")
    local hp, playerHp = c.enemies[1].hp, c.player.hp
    act(db, "endTurn")
    local p = page(db, "combat", "observe")
    check(s.hit.absorbed > 0 and s.hit.lost == playerHp - c.player.hp and c.round == 2, "riposte " .. class)
    if class == "warlock" then check(s.dot and c.enemies[1].hp < hp and p.text:find("Corruption"), "DoT") end
    if seed == 1 then replay(db) end
    T.advance(db)
    page(db, "combat", "free")
    T.advance(db)
    check(s.classes[class] and not T.view(db, {kind="combat"}), "jeu libre")
    ns.Combat.kill(c, c.enemies[1])
    act(db,"endTurn")
    check(#e.deck == deck and e.phase == "reward", "aucune carte prêtée au deck")
    for _, key in ipairs({"gold","cards","skipCards"}) do
      page(db, "reward", key)
      T.advance(db)
    end
    act(db, "leave")
    check(not s.general and not s.phase and not T.training(db, class), "fin du guide")
    check(not T.training(db, "mage", "heroic") and not T.training(db, "mage", "mythic"), "difficulté intacte")
  end

  -- Première visite après le parcours général. Même ennemi qu'une partie sans guide.
  local db, e, s = begin(class, 17, true)
  local original = ns.Expedition.new({class=class, mode="normal", seed=17})
  local node = e.map.start[1]
  assert(ns.Expedition.act(original, {"path", node}))
  act(db, "path", node)
  check(e.combat.enemies[1].id == original.combat.enemies[1].id, "ennemi ordinaire")
  page(db, "combat", "class")
  T.advance(db)
  for _, play in ipairs(lesson.solo or lesson.plays) do
    local p = page(db, "combat", "practice")
    check(e.combat.hand[p.index].id == play[1], class .. " exercice")
    act(db, "play", p.index, 1)
  end
  if class == "warlock" then
    page(db, "combat", "tick")
    act(db, "endTurn")
    page(db, "combat", "ticked")
    T.advance(db)
  end
  check(not s.phase and s.classes[class], "exercice terminé")
  replay(db)
end
check(count == 7, "sept classes")

local db, e, s = begin("mage", 8)
T.skip(db)
act(db, "path", e.map.start[1])
check(e.fight.pool ~= "tutorial" and not T.view(db, {kind="combat"}), "passer avant la bataille")
replay(db)
T.restart(db)
check(db.current == e and db.tutorial.pending, "rejeu différé")
local summary, entry = S.abandon(db)
T.finished(db, entry, summary)
page(db, "start", "welcome")

db, e, s = begin("rogue", 31)
act(db, "path", e.map.start[1])
s.phase = "attack"
e.combat.player.mana, e.combat.hand = 0, {}
page(db, "combat", "class")
T.advance(db)
page(db, "combat", "turn")
act(db, "endTurn")
page(db,"combat","observe")
T.skip(db)
check(not db.tutorial.enabled and e.combat.round == 2, "passer en cours de jeu")
local function veteran(disabled)
  local account = S.new()
  account.meta.runs = 42
  if disabled then account.tutorial = { enabled = false, classes = {}, seen = {} } end
  return account
end

for _, disabled in ipairs({false, true}) do
  local old = veteran(disabled)
  check(T.init(old).enabled and old.meta.runs == 42, "accueil du compte expérimenté")
  page(old, "start", "welcome")
  T.advance(old)
  check(T.init(S.copy(old)).phase == "classes", "pas de retour à l'accueil en cours de leçon")
  T.skip(old)
  local saved = S.copy(old)
  check(not T.init(saved).enabled and not T.view(saved, {kind="start"}), "refus mémorisé")
  T.restart(saved)
  check(T.init(S.copy(saved)).phase == "welcome", "rejeu volontaire après refus")

  local inFlight = veteran(disabled)
  local run = assert(S.start(inFlight, {class="druid", seed=7}))
  check(T.init(inFlight).pending and inFlight.current == run and not run.tutorialFight,
    "conservation d'une partie existante")
  check(not T.view(inFlight, {kind="map", quest=true}), "aucune découverte en attente")
  local resumed = S.copy(inFlight)
  check(T.init(resumed).pending, "report après reconnexion")
  local result, record = S.abandon(resumed)
  T.finished(resumed, record, result)
  page(resumed, "start", "welcome")
  T.skip(inFlight)
  check(not T.init(S.copy(inFlight)).enabled, "annulation du guide différé")
end

local done = S.new()
done.tutorial = { enabled = true, classes = { mage = true }, seen = { boss = true } }
local kept = T.init(done)
check(kept.classes.mage and kept.seen.boss and not T.view(done, {kind="start"}), "guide terminé conservé")

for _, row in ipairs({
  {"camp","campfire"}, {"merchant","merchant"}, {"elite","combat"}, {"boss","combat"},
  {"potion","reward"}, {"quest","event"}, {"weather","map"}, {"secret","map"},
  {"legendary","start"}, {"heroic","map"}, {"mythic","map"}, {"firstPoint","end"},
}) do
  local key, kind = unpack(row)
  db = S.new()
  s = T.init(db)
  s.phase = nil
  local ctx = {kind=kind, points=key=="firstPoint", quest=key=="quest", potion=key=="potion",
    secret=key=="secret", legend=key=="legendary"}
  if kind ~= "start" and kind ~= "end" then
    e = assert(S.start(db, {class="druid", seed=7}))
    e.weatherZone = key=="weather" and e.zone or nil
    if kind=="combat" then e.fight = {kind=key} end
    if key=="heroic" or key=="mythic" then e.mode = key end
  end
  local p = T.view(db, ctx)
  check(p and p.key == key and not p.text:find("%%s"), "découverte " .. key)
  local saved = U.copy(db)
  T.init(saved)
  check(T.view(saved, ctx).key == key, "reprise " .. key)
  T.advance(saved)
  check(not T.view(saved, ctx), "une fois par compte " .. key)
end
db = S.new()
s = T.init(db)
local loss = {result="lost",class="hunter"}
T.finished(db, loss, {xp=25,levelAfter=1})
for _, key in ipairs({"death","xp","level","point"}) do
  local p = page(db,"end",key)
  if key == "point" then check(p.text:find("next level"), "aucun point fictif") end
  T.advance(db)
end
T.finished(db, loss, {xp=85,levelAfter=2})
check(not s.phase and T.view(db,{kind="end",points=true}).key == "firstPoint", "premier point ultérieur")
for k in pairs(T.help) do check(T.helpPage(k).key == "help", k) end
print(total, "ALL PASS")
