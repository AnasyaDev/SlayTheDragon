-- Bilan facultatif de la dernière défaite. Seul le contrôleur active la
-- collecte. Lecture des événements déjà résolus, sans simulation supplémentaire.
local _, ns = ...
local D = {}
ns.Defeat = D

function D.enable(exp)
  if type(exp.review) ~= "table" or type(exp.review.played) ~= "table" then
    exp.review = { played = {}, variants = 0, casts = 0, potions = 0, healing = 0,
      partial = (exp.stats and exp.stats.combats or 0) > 0 }
  end
end

local function push(rows, row, limit)
  if #rows == limit then table.remove(rows, 1) end
  rows[#rows + 1] = row
end

local function unitName(c, uid)
  if uid == "player" then return "You" end
  if type(uid) ~= "number" then return end
  if uid < 0 and c.party then return c.party[-uid].name end
  local e = ns.Combat.enemyByUid(c, uid)
  if e then return ns.Enemies[e.id].name end
end

local reasons = {
  pay = "Card cost", curse = "Curse", effect = "Card effect", black_veil = "Black Veil",
  burning_adrenaline = "Burning Adrenaline", wildfire = "Wildfire", nightmare = "Nightmare",
  mirror = "Legendary mirror", dread_ward = "Dread Ward",
}

local function source(c, ev, act, tick)
  if ev.why then
    local card = ns.Cards[ev.why]
    return card and card.name or reasons[ev.why] or "Health loss"
  end
  if tick and not ev.src then return "Damage over time" end
  local name = unitName(c, ev.src)
  if name and act and act.unit == ev.src then
    if act.reaction then return name .. "  ·  " .. act.reaction end
    local enemy = ns.Combat.enemyByUid(c, ev.src)
    local move = enemy and ns.Combat.moveOf(enemy.id, act.move)
    if move and move.name then return name .. "  ·  " .. move.name end
  end
  return name or "Damage"
end

-- Le lot courant est lu une seule fois, avant effacement des événements par
-- le contrôleur ou dans endFight pour le dernier lot (même en ouverture).
function D.capture(exp, c)
  local r = exp.review
  if not r or c.quiet then return end
  if r.fight ~= exp.stats.combats then
    r.fight, r.actions, r.hits, r.turn = exp.stats.combats, {}, {}, c.round
    r.lastAction, r.omitted = nil, nil
  end
  local leg = c.legendary and ns.Cards[c.legendary.id]
  local act, tick
  for _, ev in ipairs(c.events or {}) do
    local t, id = ev.t, ev.id
    if t == "turn" then
      r.turn, act = ev.round, nil
    elseif t == "act" then
      act = ev
    elseif t == "float" and c.zs and c.zs.heroic and ev.unit == c.zs.heroic.uid then
      local e = ns.Combat.enemyByUid(c, ev.unit)
      local rule = e and ns.Heroic.rule(c.zone, e.id)
      if rule and rule.name == ev.text then act = { unit = ev.unit, reaction = ev.text } end
    elseif t == "play" or t == "spell" or t == "potion" then
      if r.lastAction ~= r.turn then
        r.lastAction, r.actions, r.omitted = r.turn, {}, nil
      end
      if #r.actions == 32 then r.omitted = true end
      push(r.actions, { kind = t, id = id, target = unitName(c, ev.target), cost = ev.cost }, 32)
      if t == "play" then
        r.played[id] = (r.played[id] or 0) + 1
        local original = ns.Cards[id].original
        if original and leg and ((leg.transforms and leg.transforms[original] == id)
          or (leg.alternates and leg.alternates[original] == id)) then
          r.variants = r.variants + 1
        end
      elseif t == "spell" and leg and id == leg.spellOverride then
        r.casts = r.casts + 1
      elseif t == "potion" then
        r.potions = r.potions + 1
      end
    elseif t == "heal" and type(ev.unit) == "number" and ev.unit < 0 then
      r.healing = r.healing + ev.amount
    elseif t == "damage" and ev.dst == "player" and ev.amount > 0 then
      push(r.hits, { turn = r.turn, source = source(c, ev, act, tick),
        damage = ev.loss, absorbed = ev.absorbed, before = ev.before }, 4)
    end
    tick = t == "tick" and ev.unit == "player"
  end
  if c.result == "lost" then
    r.legend = c.legendary and c.legendary.id
    if c.party then
      r.fallen = {}
      for _, ally in ipairs(c.party) do
        if ally.dead and not ally.absent then r.fallen[#r.fallen + 1] = ally.name end
      end
    end
  end
end

-- Aucun ajout au journal permanent. Seul le bilan de fin conserve ces
-- quelques lignes après la clôture du fichier de reprise.
function D.summary(exp)
  local r = exp and exp.review
  if not r or exp.result ~= "lost" or not r.hits then return end
  local top, plays = {}, 0
  for id, count in pairs(r.played) do
    plays = plays + count
    if ns.Cards[id] then top[#top + 1] = { id = id, count = count } end
  end
  table.sort(top, function(a, b)
    if a.count == b.count then return a.id < b.id end
    return a.count > b.count
  end)
  while #top > 5 do top[#top] = nil end
  return { kind = "defeat", title = "Defeat review", turn = r.turn, hits = r.hits,
    lastAction = r.lastAction, actions = r.actions, omitted = r.omitted, top = top,
    partial = r.partial, plays = plays, potions = r.potions, healing = r.healing,
    legend = r.legend, casts = r.casts, variants = r.variants, fallen = r.fallen,
    options = { { id = "ui:back", label = "Back to results" } } }
end
