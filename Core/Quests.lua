-- Quêtes de classe (docs/quetes.md) : chaque voie d'une classe a une histoire en trois chapitres. Un chapitre est
-- une rencontre réservée à la classe (case « quest » de la carte, posée dans la zone du chapitre) qui donne un
-- objet à porter (carte injouable ou bibelot) ; une condition suivie par le moteur résout le chapitre, acquis pour
-- le compte même si l'expédition échoue ensuite (Meta.bank). Fin du troisième chapitre : la légendaire de la
-- voie, débloquée pour le compte (voie de départ, option path).
--
-- Une quête au plus par expédition : le chapitre suivant de l'histoire de la voie des talents du compte (spec) si
-- elle existe et n'est pas finie, sinon la première histoire non finie de la classe (ordre fixe : champ order puis
-- id). Un objet de quête non résolu disparaît avec l'expédition : la rencontre revient à une expédition suivante
-- et le chapitre repart de zéro.
--
-- Histoire (Data/Quests.lua, Quest.define(id, t) ; fiche immuable après le chargement) :
--   class, spec (voie : id de classDef.paths), order, name, npc (nom affiché du personnage), legendary (id),
--   chapters = { { zone, event (id d'une rencontre node = true, quest = true), item = { card = id } | { relic = id },
--     goal = { genre, … } (Quest.GOALS), reward = { { effet, … } } (Quest.REWARDS) }, … }
-- Cartes débloquées par un chapitre : champ questUnlock = { histoire, chapitre } de la fiche (Expedition.unlocked).
--
-- État d'expédition (exp.quest, données simples ; absent sans quête) :
--   { story, chapter, zone, status = "pending" (personnage pas encore vu) | "active" (objet pris) |
--     "declined" (vendu ou refusé) | "done" (résolu), node = id de la case posée (dans la zone du chapitre),
--     met = true (rencontre ouverte), progress = compteur (goal count), stage = palier atteint (goal count),
--     fight = true (combat de quête en cours, goal campfire) }
-- Compteurs de combat lus ici : c.tally (Combat.new opts.tally, posé par Expedition.wantsTally).
local _, ns = ...

local U, Rng, Card = ns.Util, ns.Rng, ns.Card
local X = ns.Expedition

local Q = {}
ns.Quest = Q
ns.Quests = ns.Quests or {}

-- Étapes de la carte où la case de quête peut tomber (étape 1 = départ, Map.FLOORS = dernière avant le boss).
Q.MIN_FLOOR, Q.MAX_FLOOR = 2, 6
Q.NODE_NAME = "Class Quest"

---------------------------------------------------------------------------
-- Histoires
---------------------------------------------------------------------------

-- Déclare une histoire (Data/Quests.lua). Chaque chapitre reçoit n (rang) et story (id).
function Q.define(id, t)
  t.id = id
  -- La récompense principale entre au deck. Toutes les voies deviennent
  -- disponibles au prochain départ avec le même progrès de compte.
  t.legendaries = { t.legendary }
  for _, alt in ipairs(t.alternatives or {}) do t.legendaries[#t.legendaries + 1] = alt end
  for k, ch in ipairs(t.chapters) do
    ch.n, ch.story = k, id
  end
  ns.Quests[id] = t
  return t
end

-- Histoires d'une classe, dans l'ordre fixe (order, puis id).
function Q.stories(class)
  local list = {}
  for id, st in pairs(ns.Quests) do
    if st.class == class then list[#list + 1] = id end
  end
  table.sort(list, function(a, b)
    local oa, ob = ns.Quests[a].order or 99, ns.Quests[b].order or 99
    if oa ~= ob then return oa < ob end
    return a < b
  end)
  return list
end

-- Fiche du chapitre n d'une histoire (nil si absent).
function Q.chapterDef(story, n)
  local st = ns.Quests[story]
  return st and st.chapters[n] or nil
end

-- Chapitres acquis d'une histoire dans une table { [histoire] = n } (meta.quests, exp.unlock.quests).
local function doneIn(quests, story)
  local n = type(quests) == "table" and tonumber(quests[story]) or 0
  return n or 0
end
Q.doneIn = doneIn

-- Histoire finie (tous ses chapitres acquis) ?
function Q.finished(quests, story)
  local st = ns.Quests[story]
  return st ~= nil and doneIn(quests, story) >= #st.chapters
end

-- Quête offerte à une expédition : histoire, chapitre (nil, nil si toutes les histoires de la classe sont finies
-- ou s'il n'y en a pas). spec = voie des talents du compte.
function Q.pick(class, quests, spec)
  local list = Q.stories(class)
  if spec then
    for _, id in ipairs(list) do
      if ns.Quests[id].spec == spec and not Q.finished(quests, id) then return id, doneIn(quests, id) + 1 end
    end
  end
  for _, id in ipairs(list) do
    if not Q.finished(quests, id) then return id, doneIn(quests, id) + 1 end
  end
  return nil, nil
end

-- Pose la quête de l'expédition (Expedition.new, avant la première carte). Rien sans histoire à offrir.
function Q.begin(exp)
  local id, n = Q.pick(exp.class, exp.unlock.quests, exp.unlock.spec)
  if not id then return nil end
  local ch = Q.chapterDef(id, n)
  exp.quest = { story = id, chapter = n, zone = ch.zone, status = "pending", progress = 0, stage = 0 }
  return exp.quest
end

---------------------------------------------------------------------------
-- Case de la carte
---------------------------------------------------------------------------

-- Nœuds atteignables depuis le départ sans passer par un nœud bloqué (blocked(nœud) vrai) : { [id] = true }.
local function reachable(map, blocked)
  local seen, stack = {}, {}
  for _, id in ipairs(map.start) do
    if not blocked(map.nodes[id]) then seen[id] = true stack[#stack + 1] = id end
  end
  while #stack > 0 do
    local id = table.remove(stack)
    for _, nx in ipairs(map.nodes[id].next) do
      if not seen[nx] and not blocked(map.nodes[nx]) then
        seen[nx] = true
        stack[#stack + 1] = nx
      end
    end
  end
  return seen
end
Q.reachable = reachable

local function isElite(node) return node.kind == "elite" end

-- Pose la case de quête sur la carte de la zone en cours si c'est la zone du chapitre et que le personnage n'a
-- pas été vu : un nœud « Encounter » (à défaut « Combat ») des étapes Q.MIN_FLOOR à Q.MAX_FLOOR, atteignable
-- sans élite et évitable (le boss reste atteignable sans lui). Flux à part (« quest:<zone> ») : le reste de la
-- carte ne change pas.
function Q.placeNode(exp)
  local q = exp.quest
  if not q or q.status ~= "pending" or q.zone ~= exp.zone then return nil end
  local map = exp.map
  local boss
  for _, node in ipairs(map.nodes) do if node.kind == "boss" then boss = node.id end end
  local safe = reachable(map, isElite)
  local events, combats = {}, {}
  for _, node in ipairs(map.nodes) do
    if safe[node.id] and node.floor >= Q.MIN_FLOOR and node.floor <= Q.MAX_FLOOR
        and (node.kind == "event" or node.kind == "combat") then
      local around = reachable(map, function(n2) return n2.id == node.id end)
      if not boss or around[boss] then
        local list = node.kind == "event" and events or combats
        list[#list + 1] = node
      end
    end
  end
  local cands = #events > 0 and events or combats
  if #cands == 0 then return nil end
  local rng = Rng.stream(exp.seed, "quest:" .. tostring(exp.zone))
  local node = cands[Rng.int(rng, 1, #cands)]
  node.base = node.kind
  node.kind = "quest"
  q.node = node.id
  return node
end

-- Entrée dans la case : la rencontre du chapitre (Expedition.openEvent).
function Q.enter(exp, node)
  local q = exp.quest
  local ch = q and q.status == "pending" and Q.chapterDef(q.story, q.chapter)
  if not ch then
    exp.phase = "event"
    exp.event = { id = false, rolls = {}, chosen = false }
    return
  end
  q.met = true
  X.openEvent(exp, ch.event)
end

X.nodeKind("quest", { name = Q.NODE_NAME, manual = true, enter = function(exp, node) Q.enter(exp, node) end })

---------------------------------------------------------------------------
-- Objet, conditions, résolution
---------------------------------------------------------------------------

-- L'expédition porte-t-elle l'objet du chapitre en cours (carte au deck, bibelot) ?
function Q.hasItem(exp)
  local q = exp.quest
  local ch = q and Q.chapterDef(q.story, q.chapter)
  local item = ch and ch.item
  if not item then return false end
  if item.card then
    for i = 1, #exp.deck do if exp.deck[i].id == item.card then return true end end
    return false
  end
  if item.relic then
    for i = 1, #exp.relics do if exp.relics[i] == item.relic then return true end end
  end
  return false
end

-- Prend l'objet (réponse « questTake » de la rencontre).
function Q.take(exp)
  local q = exp.quest
  if not q or q.status ~= "pending" then return false end
  local ch = Q.chapterDef(q.story, q.chapter)
  q.status, q.progress, q.stage = "active", 0, 0
  if ch.party and not ch.party.duel then X.startParty(exp, ch.party) end
  if ch.item.card then X.addCard(exp, ch.item.card) end
  if ch.item.relic then X.gainRelic(exp, ch.item.relic) end
  return true
end

-- Refuse ou vend l'objet (réponse « questDecline ») : plus de quête dans cette expédition.
function Q.decline(exp)
  local q = exp.quest
  if not q or q.status ~= "pending" then return false end
  q.status = "declined"
  return true
end

-- { "questTake" } / { "questDecline" } : effets des rencontres de quête (Data/Quests.lua).
X.EFFECTS.questTake = {
  check = function(exp)
    local q = exp.quest
    if not q or q.status ~= "pending" then return false, "No class quest." end
    return true
  end,
  apply = function(exp) Q.take(exp) end,
}
X.EFFECTS.questDecline = { apply = function(exp) Q.decline(exp) end }

-- Gains d'un chapitre résolu : REWARDS[nom](exp, effet, chapitre).
local function itemIndex(exp, id)
  for i = 1, #exp.deck do if exp.deck[i].id == id then return i end end
  return nil
end
Q.REWARDS = {
  -- { "transform", to } : la carte objet devient la carte to, à la même place (épique : notée obtenue)
  transform = function(exp, e, ch)
    local i = itemIndex(exp, ch.item.card)
    local to = e[2]
    if i then exp.deck[i] = { id = to, up = false } else X.addCard(exp, to) end
    if Card.isEpic(ns.Cards[to]) then
      exp.epicTaken = exp.epicTaken or {}
      exp.epicTaken[to] = true
    end
  end,
  -- { "card", id } : la carte entre au deck
  card = function(exp, e) X.addCard(exp, e[2]) end,
  -- { "removeItem" } : la carte objet quitte le deck
  removeItem = function(exp, e, ch)
    local i = ch.item.card and itemIndex(exp, ch.item.card)
    if i then table.remove(exp.deck, i) end
  end,
  -- { "legendary", id } : la légendaire entre au deck, sauf s'il en a déjà une (une par deck)
  legendary = function(exp, e)
    for i = 1, #exp.deck do
      if Card.isLegendary(ns.Cards[exp.deck[i].id]) then return end
    end
    exp.deck[#exp.deck + 1] = { id = e[2], up = false }
    if ns.Cards[e[2]].party then
      -- Le groupe du duel continue dans la même zone, pertes comprises.
      local dead = exp.party and exp.party.dead
      X.startParty(exp)
      exp.party.dead = dead or {}
      exp.legend = e[2]
    end
  end,
}

-- Chapitre résolu : gains, statut « done » (acquis pour le compte au prochain Meta.bank).
function Q.complete(exp)
  local q = exp.quest
  if not q or q.status ~= "active" then return false end
  local ch = Q.chapterDef(q.story, q.chapter)
  q.status, q.fight = "done", nil
  q.doneAct, q.doneFloor = exp.act, exp.floor
  for _, e in ipairs(ch.reward or {}) do
    local f = Q.REWARDS[e[1]]
    if not f then error("unknown quest reward: " .. tostring(e[1])) end
    f(exp, e, ch)
  end
  if ch.party and exp.party and exp.party.trial then exp.party = nil end
  return true
end

-- Paliers atteints d'un compteur (goal count : steps = { 5, 15 }) pour la valeur n.
local function stageOf(steps, n)
  local k = 0
  for i = 1, #steps do if n >= steps[i] then k = i end end
  return k
end

-- Conditions (goal = { genre, … }) : afterFight(exp, q, ch, c, fight) après chaque combat de l'expédition
-- (Expedition.endFight, objet porté), campActions(exp, q, ch) -> réponses du feu de camp.
Q.GOALS = {
  -- { "winWithout", type } : gagner un combat sans jouer de carte de ce type (« attack »)
  winWithout = {
    afterFight = function(exp, q, ch, c, fight)
      if ch.goal.kinds and not ch.goal.kinds[fight.kind] then return end
      if c.result == "won" and (c.tally["type:" .. ch.goal[2]] or 0) == 0 then Q.complete(exp) end
    end,
  },
  -- Une épreuve à réussir en un seul combat. La carte portée alimente le compteur du combat.
  trial = {
    afterFight = function(exp, q, ch, c)
      if c.result == "won" and (c.tally[ch.goal[2]] or 0) >= ch.goal[3] then Q.complete(exp) end
    end,
  },
  -- { "count", compteur, steps = { … } } : compteur de combat (c.tally) cumulé sur l'expédition (combats gagnés) ;
  -- résolu au dernier palier
  count = {
    afterFight = function(exp, q, ch, c)
      local n = c.result == "won" and (c.tally[ch.goal[2]] or 0) or 0
      if n <= 0 then return end
      local steps = ch.goal.steps
      q.progress = (q.progress or 0) + n
      q.stage = stageOf(steps, q.progress)
      if q.progress >= steps[#steps] then Q.complete(exp) end
    end,
  },
  -- { "campfire", fight = { ennemis }, kind = "elite", cost = PV, label, text } : réponse du feu de camp à la
  -- place du repos et de l'amélioration ; coûte cost PV (absente si elle tuerait), lance le combat ; victoire =
  -- chapitre résolu
  campfire = {
    campActions = function(exp, q, ch)
      local g = ch.goal
      local cost = g.cost or 0
      return { {
        id = "quest:" .. q.story, label = g.label or "Draw the circle", text = g.text,
        can = function(e)
          if e.hp <= cost then return false, "hp" end
          return true
        end,
        apply = function(e)
          e.hp = e.hp - cost
          q.fight = true
          if ch.party and ch.party.duel then X.startParty(e, ch.party) end
          local kind = g.kind or "elite"
          X.startFight(e, kind, "quest", X.rollReward(e, kind), { group = U.copyArr(g.fight) })
          return "stay"
        end,
      } }
    end,
    afterFight = function(exp, q, ch, c)
      if not q.fight then return end
      q.fight = nil
      if c.result ~= "won" then return end
      if ch.goal.survivors then
        local alive = 0
        for _, u in ipairs(c.party or {}) do if not u.dead then alive = alive + 1 end end
        if alive < ch.goal.survivors then
          q.status, q.failedAt = "failed", exp.stats.combats
          Q.REWARDS.removeItem(exp, nil, ch)
          if exp.party and exp.party.trial then exp.party = nil end
          return
        end
      end
      Q.complete(exp)
    end,
  },
}

-- Après un combat (Expedition.endFight, c.tally posé) : condition du chapitre en cours si l'objet est porté.
function Q.afterFight(exp, c, fight)
  local q = exp.quest
  if not q or q.status ~= "active" or not c.tally then return end
  local ch = Q.chapterDef(q.story, q.chapter)
  local g = ch and Q.GOALS[ch.goal[1]]
  if g and g.afterFight and Q.hasItem(exp) then g.afterFight(exp, q, ch, c, fight) end
end

-- Réponses de feu de camp de la quête en cours (Expedition.campActions) : { { id, label, text, can, apply } }.
function Q.campActions(exp)
  local q = exp.quest
  if not q or q.status ~= "active" or not Q.hasItem(exp) then return {} end
  local ch = Q.chapterDef(q.story, q.chapter)
  local g = ch and Q.GOALS[ch.goal[1]]
  if not (g and g.campActions) then return {} end
  return g.campActions(exp, q, ch)
end

---------------------------------------------------------------------------
-- Lecture (interface)
---------------------------------------------------------------------------

-- Compteur en cours, combat en cours compris (goal count), et ses paliers.
function Q.progress(exp)
  local q = exp.quest
  local ch = q and Q.chapterDef(q.story, q.chapter)
  if not ch or ch.goal[1] ~= "count" then return nil end
  local n = q.progress or 0
  local c = exp.combat
  if q.status == "active" and c and c.tally and not c.result then n = n + (c.tally[ch.goal[2]] or 0) end
  return n, ch.goal.steps
end

-- Vue de la quête de l'expédition (nil sans quête) : { story, chapter, chapters (nombre), name, npc, zone,
-- status, item = { card | relic }, goal (genre), node (id de la case, nil si pas posée), here (case sur la carte
-- en cours), progress, steps, stage (goal count : palier atteint, 0..#steps, combat en cours compris) }.
function Q.view(exp)
  local q = exp.quest
  if not q then return nil end
  local st = ns.Quests[q.story]
  local ch = Q.chapterDef(q.story, q.chapter)
  local v = { story = q.story, chapter = q.chapter, chapters = #st.chapters, name = st.name, npc = st.npc,
    zone = q.zone, status = q.status, item = ch.item, goal = ch.goal[1], node = q.node,
    here = q.node ~= nil and exp.zone == q.zone, met = q.met == true }
  local n, steps = Q.progress(exp)
  if n then
    v.progress, v.steps = n, steps
    v.stage = q.status == "done" and #steps or stageOf(steps, n)
  end
  return v
end

-- La rencontre id est-elle une rencontre de quête (habillage propre) ?
function Q.isQuestEvent(id)
  local ev = ns.Events and ns.Events[id]
  return ev ~= nil and ev.quest ~= nil
end

-- Légendaires d'une classe pour l'écran de départ : { { id, story, unlocked } } dans l'ordre des histoires.
function Q.legendaries(meta, class)
  local list = {}
  local mq = meta and meta.quests
  for _, sid in ipairs(Q.stories(class)) do
    local st = ns.Quests[sid]
    for _, id in ipairs(st.legendaries) do
      list[#list + 1] = { id = id, story = sid, unlocked = Q.finished(mq, sid) }
    end
  end
  return list
end

-- La légendaire id est-elle débloquée pour ce compte (histoire qui la donne finie) ?
function Q.legendaryUnlocked(meta, id)
  local mq = meta and meta.quests
  for sid, st in pairs(ns.Quests) do
    for _, choice in ipairs(st.legendaries) do
      if choice == id then return Q.finished(mq, sid) end
    end
  end
  return false
end

-- Cartes débloquées par les quêtes pour ce compte et cette classe (questUnlock acquis), triées.
function Q.unlockedCards(meta, class)
  local list = {}
  local mq = meta and meta.quests
  for id, d in pairs(ns.Cards) do
    local qu = d.questUnlock
    if qu and d.class == class and doneIn(mq, qu[1]) >= (qu[2] or 1) then list[#list + 1] = id end
  end
  table.sort(list)
  return list
end

-- Ce que le chapitre n de l'histoire débloque : { cards = { ids questUnlock }, legendary = id (dernier chapitre) }.
function Q.chapterUnlocks(story, n)
  local out = { cards = {} }
  for id, d in pairs(ns.Cards) do
    local qu = d.questUnlock
    if qu and qu[1] == story and (qu[2] or 1) == n then out.cards[#out.cards + 1] = id end
  end
  table.sort(out.cards)
  local st = ns.Quests[story]
  if st and n == #st.chapters then
    out.legendary = st.legendary
    if st.alternatives then out.alternatives = U.copyArr(st.alternatives) end
  end
  return out
end
