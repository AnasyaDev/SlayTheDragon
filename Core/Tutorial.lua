-- L'état du guide appartient au compte. Aucun cadre, minuterie ou pointeur
-- vers un combat n'y entre. Seul le choix du combat d'essai va dans Record.
local _, ns = ...
local T, C = {}, ns.Combat
ns.Tutorial = T

local function fresh()
  return { enabled = true, phase = "welcome", classes = {}, seen = {} }
end

function T.init(db)
  if type(db.tutorial) ~= "table" then
    local m = db.meta
    local veteran = db.current or m.runs > 0 or next(m.zones) or next(m.quests) or #db.journal > 0 or #db.records > 0
    for _, cs in pairs(m.classes) do
      if (cs.xp or 0) > 0 or (cs.runs or 0) > 0 then veteran = true end
    end
    db.tutorial = fresh()
    if veteran then db.tutorial.enabled, db.tutorial.phase = false, nil end
  end
  local s = db.tutorial
  if type(s.classes) ~= "table" then s.classes = {} end
  if type(s.seen) ~= "table" then s.seen = {} end
  return s
end

function T.restart(db)
  db.tutorial = fresh()
  if db.current then db.tutorial.pending, db.tutorial.phase = true, nil end
end

function T.skip(db)
  if db.current and db.current.tutorialFight then ns.Save.act(db, { "skipTutorial" }) end
  db.tutorial = { enabled = false, classes = {}, seen = {} }
end

local function active(db)
  local s = db.tutorial
  if s and s.enabled and not s.pending then return s end
end

function T.selected(db, id)
  local s = active(db)
  if s and s.phase and not s.loss then s.phase, s.selected = "profile", id end
end

function T.training(db, class, mode, path)
  local s = active(db)
  if not s or s.loss or (mode and mode ~= "normal") or (path and path ~= "none") then return end
  if s.phase == "welcome" or s.phase == "classes" or s.phase == "profile" or s.phase == "go" then return "intro" end
  if not s.classes[class] then return "class" end
end

function T.started(db, e)
  local s = active(db)
  if not s then return end
  s.general = e.tutorialFight == "intro"
  s.phase = s.general and "map" or nil
  s.lesson = (s.general or not s.classes[e.class]) and e.class or nil
  s.selected, s.play, s.loss, s.tip, s.hit, s.dot = nil, nil, nil, nil, nil, nil
end

function T.finished(db, entry, summary)
  local s = db.tutorial
  if s and s.pending then db.tutorial = fresh() return end
  if not active(db) then return end
  s.phase, s.lesson, s.general, s.tip = nil, nil, nil, nil
  if entry.result == "lost" and not s.seen.death then
    s.loss = { class = entry.class, xp = summary.xp or 0, level = summary.levelAfter or 1,
      levelBefore = summary.levelBefore }
    s.phase = "death"
  end
end

local function completeClass(s)
  if s.lesson then s.classes[s.lesson] = true end
  s.lesson, s.play = nil, nil
  s.phase = (s.general and "turn") or (s.dot and "tick") or nil
end

local function plays(s, lesson)
  return not s.general and lesson.solo or lesson.plays
end

local function playedLesson(s, id)
  local lesson = T.classes[s.lesson]
  if not lesson then return end
  if s.phase == "attack" and id == lesson.hand[1] then s.phase = "guard"
  elseif s.phase == "guard" and id == lesson.hand[2] then s.phase = "class"
  elseif s.phase == "practice" then
    local sequence = plays(s, lesson)
    local p = sequence[s.play]
    if p and p[1] == id then
      if id == "corruption" then s.dot = true end
      s.play = s.play + 1
      if not sequence[s.play] then completeClass(s) end
    end
  end
end

function T.acted(db, a, id, before)
  local s, e = active(db), db.current
  if not s or not e then return end
  if e.combat and not before and s.lesson then
    if s.tip then s.seen[s.tip], s.tip = true, nil end
    s.phase = s.general and e.fight.pool == "tutorial" and "enemies" or "class"
  end
  if before then
    if id then playedLesson(s, id) end
    if before.result then
      if s.lesson then completeClass(s) end
      s.phase = s.general and before.result == "won" and "gold" or nil
      s.dot = nil
    elseif a[1] == "endTurn" and s.phase == "tick" then
      s.phase, s.dot = "ticked", nil
    elseif a[1] == "endTurn" and (s.general or s.lesson) then
      if s.lesson then completeClass(s) end
      if s.general and before.round == 2 then
        local hit = { absorbed = 0, lost = 0 }
        for _, v in ipairs(before.events or {}) do
          if v.t == "damage" and v.dst == "player" and v.src then
            hit.absorbed = hit.absorbed + (v.absorbed or 0)
            hit.lost = hit.lost + (v.loss or 0)
          end
        end
        s.hit, s.phase = hit, "observe"
      end
    end
  end
  if s.general and (a[1] == "pickCard" or a[1] == "skipCards" or
      (a[1] == "leave" and e.phase ~= "reward")) then
    s.phase, s.general = nil, nil
  end
end

-- Le guide ne remplace jamais un choix de jeu. Même une action manuelle
-- différente de la suggestion conserve l'état du moteur et son historique.
function T.advance(db)
  local s = active(db)
  if not s then return end
  if s.tip then s.seen[s.tip], s.tip = true, nil return end
  local key = s.phase
  if not T.steps[key] then return end
  if key == "class" then s.play = 1 end
  if key == "practice" then completeClass(s) return end
  if key == "point" then
    if s.loss and s.loss.hasPoint then s.seen.firstPoint = true end
    s.loss, s.seen.death = nil, true
  end
  if key == "skipCards" then s.general = nil end
  s.phase = T.steps[key][4]
end

local function page(key, def)
  return { key = key, focus = def[1], title = def[2], text = def[3], action = def.action }
end

local function offer(s, key)
  if s.seen[key] then return end
  s.tip = key
  local p = page(key, T.tips[key])
  p.tip = true
  return p
end

local function notice(s, e, ctx)
  local k = ctx.kind
  if k == "end" and ctx.points and not s.seen.firstPoint then return offer(s, "firstPoint") end
  if (k == "start" or k == "end") and ctx.legend then return offer(s, "legendary") end
  if not e then return end
  if k == "map" then
    if not s.seen[e.mode] and (e.mode == "heroic" or e.mode == "mythic") then
      local p = offer(s, e.mode)
      if e.mode == "mythic" then p.text = p.text:format(ns.Mythic.penalty(not e.progression)) end
      return p
    end
    if ctx.secret and not s.seen.secret then return offer(s, "secret") end
    local weather = ns.Roads.phenomenon(e)
    if weather and not s.seen.weather then
      local p = offer(s, "weather")
      p.text = p.text:format(weather.name, weather.text)
      return p
    end
    if ctx.quest and not s.seen.quest then return offer(s, "quest") end
  elseif k == "combat" and e.fight then
    if e.fight.kind == "boss" and not s.seen.boss then
      local p = offer(s, "boss")
      local id = ns.Bosses.id(e)
      p.title = ns.Enemies[id] and ns.Enemies[id].name or p.title
      p.text = p.text:format(ns.Bosses.tips[id] or "Hover over the enemy for its traits.")
      return p
    end
    if e.fight.kind == "elite" and not s.seen.elite then return offer(s, "elite") end
  elseif k == "event" then
    if ctx.quest and not s.seen.quest then return offer(s, "quest") end
    if e.event and e.event.offer and not s.seen.secret then return offer(s, "secret") end
  elseif k == "campfire" and not s.seen.camp then return offer(s, "camp")
  elseif k == "merchant" and not s.seen.merchant then return offer(s, "merchant") end
  if not s.seen.legendary then
    local q = e.quest
    if e.legend or ctx.legend or (q and q.status == "done" and ns.Quest.chapterUnlocks(q.story, q.chapter).legendary) then
      return offer(s, "legendary")
    end
  end
  if ctx.potion and not s.seen.potion then return offer(s, "potion") end
end

local screens = {
  start = { welcome = true, classes = true, profile = true, go = true },
  map = { map = true, paths = true },
  reward = { gold = true, cards = true, skipCards = true },
  combat = { enemies = true, intent = true, health = true, mana = true, attack = true,
    guard = true, class = true, practice = true, turn = true, observe = true, free = true, tick = true, ticked = true },
}

function T.view(db, ctx)
  local s, e, k = active(db), db.current, ctx.kind
  if not s or ctx.over then return end
  local key, c = s.phase, e and e.combat
  if s.loss and (k == "end" or k == "start") then
    local p = page(key, T.steps[key])
    s.loss.hasPoint = ctx.points and true or nil
    if key == "xp" then p.text = p.text:format(s.loss.xp)
    elseif key == "level" then p.text = p.text:format(ns.Classes[s.loss.class].name, s.loss.level)
    elseif key == "point" and not ctx.points then
      p.text = "Your next level grants a talent point. Open Progress and choose Talents to plan your next expedition."
    end
    return p
  end
  if not (screens[k] and screens[k][key]) then
    if key or (s.general and k == "combat") then return end
    if s.tip and s.tipScreen ~= k then s.seen[s.tip], s.tip = true, nil end
    s.tipScreen = k
    return notice(s, e, ctx)
  end
  local p = page(key, T.steps[key])
  local lesson = T.classes[s.lesson or s.selected or ctx.class]
  if key == "profile" or key == "class" then
    if not lesson then return end
    p.title, p.text = lesson.title, lesson.text
  elseif key == "intent" then
    local info = C.intentInfo(c, c.enemies[1])
    p.text = p.text:format(info.damage or 0)
  elseif key == "guard" or key == "attack" or key == "practice" then
    local play = key == "practice" and plays(s, lesson)[s.play]
    local id = play and play[1] or lesson.hand[key == "attack" and 1 or 2]
    for i, card in ipairs(c.hand) do
      if card.id == id and C.canPlay(c, i) then p.index = i break end
    end
    if not p.index then
      T.advance(db)
      return T.view(db, ctx)
    end
    if play then
      p.title, p.text = lesson.title, play[2]
    else
      p.text = p.text:format(ns.Cards[id].name)
      if key == "guard" and lesson.loan then p.text = "Borrow my armor kit for this fight. " .. p.text end
    end
  elseif key == "observe" then
    local hit = s.hit
    p.text = ("Absorb stopped %d damage. You lost %d HP. "):format(hit.absorbed, hit.lost)
    local extra = T.classes[e.class].observe
    p.text = p.text .. (extra and (e.class ~= "warlock" or s.dot) and extra or "Your mana is full again. Check the next intent.")
  end
  return p
end

function T.helpPage(kind)
  local d = T.help[kind] or T.help.choice
  return page("help", d)
end
