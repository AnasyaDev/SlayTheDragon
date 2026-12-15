-- Tests des quêtes de classe et des cartes légendaires (docs/quetes.md ; Core/Quests.lua, Data/Quests.lua) : socle
-- (histoire, choix de la quête, case de la carte, objet, conditions, compte, migration, rejeu) et histoire du
-- Warlock Affliction (Sealed Grimoire, Summon Doomguard, Hollow Soulstone, Major Soulstone, Ritual Candles,
-- Everlasting Affliction, voie de départ).
-- Usage : lua5.1 Sim/tests_quests.lua   (ou luajit) — doit finir par ALL PASS.
local root = (arg and arg[0] or ""):match("^(.*)/Sim/[^/]*$") or "."
if jit and jit.opt then pcall(jit.opt.start, "maxtrace=65535", "maxmcode=262144") end
local ns = dofile(root .. "/Sim/load.lua")(root)
local X, Q, Save, Meta, R, U = ns.Expedition, ns.Quest, ns.Save, ns.Meta, ns.Record, ns.Util
local Combat, Card, L = ns.Combat, ns.Card, ns.Language
local SE = ns.SimExpedition

local passed, failed = 0, 0
local function test(name, f)
  local ok, err = pcall(f)
  if ok then
    passed = passed + 1
  else
    failed = failed + 1
    print("ÉCHEC  " .. name .. "\n       " .. tostring(err))
  end
end
local function eq(a, b, msg)
  if a ~= b then error((msg or "") .. " attendu " .. tostring(b) .. ", obtenu " .. tostring(a), 2) end
end

local STORY = "warlock_affliction"

ns.Enemies.q_dummy = { name = "Mannequin", hp = 200,
  moves = { idle = { name = "Rien", intent = "buff", actions = {} } }, pattern = { "idle" } }
ns.Enemies.q_small = { name = "Petit", hp = 4,
  moves = { idle = { name = "Rien", intent = "buff", actions = {} } }, pattern = { "idle" } }

-- Expédition Warlock (compte neuf par défaut ; quests = chapitres acquis).
local function newExp(o)
  o = o or {}
  local unlocks = { level = o.level or 1, common = o.common or 0, quests = o.quests, spec = o.spec,
    talents = o.talents }
  local exp = X.new({ seed = o.seed or 3, class = o.class or "warlock", zone = o.zone, key = 0, unlocks = unlocks,
    quiet = true, quest = o.quest, path = o.path })
  if exp.phase == "start" then X.act(exp, { "skipStartRelic" }) end
  return exp
end

local function hasCard(exp, id)
  for i = 1, #exp.deck do if exp.deck[i].id == id then return i end end
  return nil
end
local function hasRelic(exp, id)
  for i = 1, #exp.relics do if exp.relics[i] == id then return true end end
  return false
end

-- Ouvre la rencontre du chapitre en cours (comme l'entrée dans la case).
local function meet(exp)
  local node = exp.map.nodes[exp.quest.node]
  exp.node, exp.floor, exp.phase = node.id, node.floor, "map"
  Q.enter(exp, node)
  eq(exp.phase, "event")
end

-- Combat de l'expédition contre le mannequin, à la main : renvoie le combat.
local function fight(exp, group, kind)
  exp.phase = "map"
  exp.node = exp.node or exp.map.start[1]
  X.startFight(exp, kind or "combat", "quest", X.rollReward(exp, kind or "combat"), { group = group or { "q_dummy" } })
  eq(exp.phase, "combat")
  return exp.combat
end
-- Termine le combat en cours : tous les ennemis tués (genre du coup : kind, "dot" = tic de DoT), puis conclusion.
local function win(exp, kind)
  local c = exp.combat
  local k0 = c.hitKind
  c.hitKind = kind
  for _, e in ipairs(c.enemies) do if not e.dead then Combat.kill(c, e) end end
  c.hitKind = k0
  eq(c.result, "won")
  assert(X.act(exp, { "endTurn" }))
  eq(exp.phase, "reward")
end

local function idxInHand(c, id)
  for i, x in ipairs(c.hand) do if x.id == id then return i end end
  return nil
end
-- Carte id mise en main (sortie de la pioche ou de la défausse).
local function toHand(c, id)
  for _, pile in ipairs({ c.draw, c.discard }) do
    for i, x in ipairs(pile) do
      if x.id == id then
        c.hand[#c.hand + 1] = table.remove(pile, i)
        return #c.hand
      end
    end
  end
  return idxInHand(c, id)
end

---------------------------------------------------------------------------
-- Données
---------------------------------------------------------------------------

test("histoire Warlock Affliction : 3 chapitres, rencontres de case, objets, légendaire, Doomguard", function()
  local st = ns.Quests[STORY]
  assert(st, "histoire")
  eq(st.class, "warlock"); eq(st.spec, "affliction"); eq(#st.chapters, 3); eq(st.legendary, "everlasting_affliction")
  eq(st.chapters[1].zone, "westfall"); eq(st.chapters[2].zone, "duskwood"); eq(st.chapters[3].zone, "swamp")
  for n, ch in ipairs(st.chapters) do
    eq(ch.n, n); eq(ch.story, STORY)
    local ev = ns.Events[ch.event]
    assert(ev and ev.node and ev.quest, ch.event .. " : rencontre de case de quête")
    eq(ev.quest[1], STORY); eq(ev.quest[2], n)
    assert(Q.isQuestEvent(ch.event))
    assert(Q.GOALS[ch.goal[1]], "condition " .. ch.goal[1])
  end
  for _, id in ipairs({ "sealed_grimoire", "ritual_candles" }) do
    local d = ns.Cards[id]
    assert(d.questItem and d.unplayable and not d.curse and d.noUpgrade, id)
    eq(L.plateWord(L.plateByKey("questItem"), d), "Quest", id .. " : plaque")
  end
  local r = ns.Relics.hollow_soulstone
  assert(r.questItem and r.noPool, "pierre : objet de quête jamais tiré")
  local leg = ns.Cards.everlasting_affliction
  eq(leg.rarity, "legendary"); assert(Card.isLegendary(leg) and Card.locked(leg))
  eq(L.plateWord(L.plateByKey("legendary"), leg), "Legendary")
  eq(L.plateWord(L.plateByKey("power"), leg), nil, "une légendaire ne dit pas Power")
  local dg = ns.Cards.summon_doomguard
  assert(Card.isEpic(dg) and Card.isTemporary(dg) and not Card.isRuleEpic(dg))
  eq(L.plateWord(L.plateByKey("epic"), dg), nil, "épique temporaire : pas la plaque Epic")
  eq(L.plateWord(L.plateByKey("temporary"), dg), "Single use")
  eq(dg.questUnlock[1], STORY); eq(dg.questUnlock[2], 1)
  eq(ns.Cards.major_soulstone.questUnlock[2], 2)
  local e = ns.Enemies.doomguard
  assert(e and e.elite and e.hp >= 100 and e.hp <= 120, "Doomguard : élite du rang de la Swamp")
  -- hors de la grille des niveaux et de la réserve
  local cc = Meta.classContent("warlock")
  for _, id in ipairs(cc.cards) do assert(not ns.Cards[id].questItem and not ns.Cards[id].questUnlock and id ~= leg.id, id) end
  for _, id in ipairs(cc.relics) do assert(id ~= "hollow_soulstone") end
  for _, id in ipairs(Card.pool("warlock", true)) do
    local d = ns.Cards[id]
    assert(not Card.locked(d) and not d.questUnlock, id .. " : jamais dans la réserve statique")
  end
  for t = 0, ns.Zone.count() do
    for _, id in ipairs(Meta.commonContent(t).events) do assert(not ns.Events[id].quest, id) end
  end
end)

---------------------------------------------------------------------------
-- Choix de la quête, case de la carte
---------------------------------------------------------------------------

test("quête offerte : voie des talents si son histoire existe, sinon la première non finie ; une seule", function()
  local id, n = Q.pick("warlock", {}, "affliction")
  eq(id, STORY); eq(n, 1)
  id, n = Q.pick("warlock", {}, "demonology")
  eq(id, "warlock_demonology"); eq(n, 1)
  id, n = Q.pick("warlock", { [STORY] = 2 }, nil)
  eq(id, STORY); eq(n, 3)
  id, n = Q.pick("warlock", { [STORY] = 3 }, "affliction")
  eq(id, "warlock_demonology"); eq(n, 1)
  eq((Q.pick("priest", {}, nil)), "priest_shadow")
  local exp = newExp()
  eq(exp.quest.story, STORY); eq(exp.quest.chapter, 1); eq(exp.quest.status, "pending"); eq(exp.quest.zone, "westfall")
  eq(newExp({ quests = { [STORY] = 1 } }).quest.chapter, 2)
  eq(newExp({ quests = { [STORY] = 3, warlock_demonology = 3, warlock_destruction = 3 } }).quest, nil, "histoires finies")
  eq(newExp({ quest = false }).quest, nil, "quest = false")
  eq(newExp({ class = "priest" }).quest.story, "priest_shadow")
end)

test("case de quête : Westfall, étapes 2 à 6, atteignable sans élite, évitable ; le reste de la carte inchangé", function()
  for seed = 1, 40 do
    local exp = newExp({ seed = seed })
    local ref = newExp({ seed = seed, quest = false })
    local q = exp.quest
    assert(q.node, "graine " .. seed .. " : case posée")
    local node = exp.map.nodes[q.node]
    eq(node.kind, "quest"); assert(node.base == "event" or node.base == "combat")
    assert(node.floor >= Q.MIN_FLOOR and node.floor <= Q.MAX_FLOOR)
    local safe = Q.reachable(exp.map, function(n2) return n2.kind == "elite" end)
    assert(safe[node.id], "atteignable sans élite")
    local boss
    for _, n2 in ipairs(exp.map.nodes) do if n2.kind == "boss" then boss = n2.id end end
    assert(Q.reachable(exp.map, function(n2) return n2.id == node.id end)[boss], "évitable")
    for i, n2 in ipairs(exp.map.nodes) do
      if i ~= node.id then eq(n2.kind, ref.map.nodes[i].kind, "graine " .. seed .. " nœud " .. i) end
    end
    eq(ref.map.nodes[node.id].kind, node.base)
    eq(X.NODE_KINDS.quest.manual, true)
  end
  -- chapitre 2 : la case est à Duskwood, pas à Westfall
  local e2 = newExp({ quests = { [STORY] = 1 } })
  eq(e2.quest.node, nil)
  X.enterZone(e2, "duskwood")
  assert(e2.quest.node and e2.map.nodes[e2.quest.node].kind == "quest", "case posée à Duskwood")
  -- Prêtre après son histoire : carte sans case de quête
  local p = newExp({ class = "priest", seed = 9, quests = { priest_shadow = 3, priest_holy = 3, priest_discipline = 3 } })
  for _, n2 in ipairs(p.map.nodes) do assert(n2.kind ~= "quest") end
end)

test("rencontre : prendre le grimoire (carte de quête) ou le vendre (+40 po, plus de quête)", function()
  local exp = newExp({ seed = 5 })
  local deck0 = #exp.deck
  meet(exp)
  assert(exp.quest.met)
  eq(exp.event.id, "quest_sealed_grimoire")
  assert(X.act(exp, { "choose", 1 }))
  eq(exp.quest.status, "active")
  assert(hasCard(exp, "sealed_grimoire")); eq(#exp.deck, deck0 + 1)
  local v = Q.view(exp)
  eq(v.status, "active"); eq(v.chapter, 1); eq(v.goal, "winWithout"); eq(v.item.card, "sealed_grimoire")
  local s = newExp({ seed = 5 })
  local g0 = s.gold
  meet(s)
  assert(X.act(s, { "choose", 2 }))
  eq(s.quest.status, "declined")
  assert(X.act(s, { "leave" }) or s.phase == "reward")
  if s.phase == "reward" then assert(X.act(s, { "leave" })) end
  eq(s.gold, g0 + 40)
  assert(not hasCard(s, "sealed_grimoire"))
  -- la réponse « prendre » n'a de sens qu'avec la quête en attente
  local ok = X.eventChoiceOk(s, 1)
  eq(ok, false)
end)

---------------------------------------------------------------------------
-- Objet de quête : verrouillé
---------------------------------------------------------------------------

test("objet de quête : injouable, ni retiré, ni copié, ni amélioré, ni proposé, ni transformé", function()
  local exp = newExp()
  meet(exp)
  X.act(exp, { "choose", 1 })
  local i = hasCard(exp, "sealed_grimoire")
  assert(not X.canUpgrade(exp, i))
  -- marchand
  exp.phase, exp.shop, exp.gold = "merchant", { cards = {}, relics = {}, potions = {}, removed = 0 }, 999
  local ok, why = X.act(exp, { "remove", i })
  eq(ok, false); eq(why, "locked")
  for _, a in ipairs(X.choices(exp)) do assert(not (a[1] == "remove" and a[2] == i), "retrait proposé") end
  -- sélection (rencontre)
  for _, kind in ipairs({ "remove", "dupe" }) do
    exp.phase, exp.select = "select", { kind = kind }
    ok, why = X.act(exp, { "select", i })
    eq(ok, false, kind); eq(why, "locked")
    for _, a in ipairs(X.choices(exp)) do assert(not (a[1] == "select" and a[2] == i), kind .. " proposé") end
  end
  -- réserves
  for _, id in ipairs(X.cardPool(exp, true)) do assert(not Card.locked(ns.Cards[id]), id) end
  -- transformation d'une épique : la carte verrouillée ne change pas
  local deck = { { id = "sealed_grimoire", up = false } }
  eq(Card.applyTransforms(deck)[1].id, "sealed_grimoire")
  -- en combat : injouable
  local c = fight(exp)
  local h = toHand(c, "sealed_grimoire")
  local okp, whyp = Combat.canPlay(c, h)
  eq(okp, false); eq(whyp, "unplayable")
end)

---------------------------------------------------------------------------
-- Chapitre 1 : gagner sans Attack
---------------------------------------------------------------------------

test("chapitre 1 : victoire avec une Attack jouée = rien ; sans Attack = Summon Doomguard, chapitre acquis", function()
  local exp = newExp()
  meet(exp)
  X.act(exp, { "choose", 1 })
  local c = fight(exp)
  assert(c.tally, "compteurs posés (quête en cours)")
  local h = toHand(c, "shadow_bolt")
  c.player.mana = 9
  assert(Combat.play(c, h, 1))
  eq(c.tally["type:attack"], 1)
  win(exp)
  eq(exp.quest.status, "active", "une Attack jouée : pas résolu")
  X.act(exp, { "leave" })
  c = fight(exp)
  win(exp)
  eq(exp.quest.status, "active", "un combat ordinaire ne suffit pas")
  X.act(exp, { "leave" })
  -- Élite, Corruption seulement (Skill).
  c = fight(exp, nil, "elite")
  h = toHand(c, "corruption")
  c.player.mana = 9
  assert(Combat.play(c, h, 1))
  eq(c.tally["type:attack"], nil)
  win(exp)
  eq(exp.quest.status, "done")
  assert(not hasCard(exp, "sealed_grimoire"), "le grimoire s'est ouvert")
  assert(hasCard(exp, "summon_doomguard"), "Summon Doomguard au deck")
  assert(exp.epicTaken.summon_doomguard, "notée obtenue")
  -- acquis pour le compte tout de suite, même si l'expédition échoue ensuite
  local meta = Meta.new()
  Meta.bank(meta, exp)
  eq(meta.quests[STORY], 1)
  exp.result, exp.phase = "lost", "done"
  local sum = Meta.record(meta, exp)
  eq(meta.quests[STORY], 1)
  eq(sum.quest.status, "done"); eq(sum.quest.unlocks.cards[1], "summon_doomguard")
end)

test("objet non résolu : perdu avec l'expédition, rien pour le compte, la rencontre revient", function()
  local exp = newExp()
  meet(exp)
  X.act(exp, { "choose", 1 })
  local meta = Meta.new()
  exp.result, exp.phase = "lost", "done"
  Meta.record(meta, exp)
  eq(meta.quests[STORY], nil)
  local u = Meta.unlocks(meta, "warlock")
  local nx = X.new({ seed = 3, class = "warlock", unlocks = u, quiet = true })
  eq(nx.quest.chapter, 1, "chapitre 1 de nouveau")
  assert(not hasCard(nx, "sealed_grimoire"), "pas d'objet au départ")
end)

---------------------------------------------------------------------------
-- Épique temporaire
---------------------------------------------------------------------------

test("Summon Doomguard : piochée et jouée (pas une règle), 15 à tous en fin de tour, quitte le deck après le combat", function()
  local exp = newExp({ quests = { [STORY] = 1 }, quest = false })
  X.addCard(exp, "summon_doomguard")
  eq(X.epicIndex(exp), nil, "épique temporaire : pas une épique règle")
  eq(X.epicCount(exp), 0)
  assert(X.wantsTally(exp))
  local c = fight(exp, { "q_dummy", "q_dummy" })
  eq(c.epic, nil)
  local h = toHand(c, "summon_doomguard")
  assert(h, "dans les piles")
  c.player.mana = 9
  assert(Combat.play(c, h))
  eq(c.tally["used:summon_doomguard"], 1)
  c.enemies[1].st.pain, c.enemies[2].st.pain = nil, nil -- (DoT de l'Orb of Soran'ruk)
  local hp1, hp2 = c.enemies[1].hp, c.enemies[2].hp
  Combat.endTurn(c)
  eq(c.enemies[1].hp, hp1 - 15); eq(c.enemies[2].hp, hp2 - 15)
  win(exp)
  assert(not hasCard(exp, "summon_doomguard"), "usage unique")
  eq(exp.stats.temporaryUsed, 1)
  -- pas jouée : elle reste
  X.addCard(exp, "summon_doomguard")
  X.act(exp, { "leave" })
  fight(exp)
  win(exp)
  assert(hasCard(exp, "summon_doomguard"), "non jouée : gardée")
  -- jamais copiée, jamais améliorée
  assert(not X.canUpgrade(exp, hasCard(exp, "summon_doomguard")))
end)

test("Summon Doomguard proposable une fois le chapitre 1 acquis (épiques), jamais avant ; jamais deux fois", function()
  local a = newExp({ quest = false })
  for _, id in ipairs(X.epicPool(a)) do assert(id ~= "summon_doomguard") end
  local b = newExp({ quests = { [STORY] = 1 }, quest = false })
  local found = false
  for _, id in ipairs(X.epicPool(b)) do if id == "summon_doomguard" then found = true end end
  assert(found, "dans les épiques proposables")
  b.epicTaken = { summon_doomguard = true }
  for _, id in ipairs(X.epicPool(b)) do assert(id ~= "summon_doomguard", "déjà obtenue") end
  -- jamais dans les récompenses ordinaires
  for _, id in ipairs(X.cardPool(b, true)) do assert(id ~= "summon_doomguard") end
end)

---------------------------------------------------------------------------
-- Chapitre 2 : Hollow Soulstone
---------------------------------------------------------------------------

test("chapitre 2 : la pierre se remplit des ennemis tués par un tic de DoT (5 puis 15), Major Soulstone au deck", function()
  local exp = newExp({ quests = { [STORY] = 1 } })
  X.enterZone(exp, "duskwood")
  X.act(exp, { "continue" })
  meet(exp)
  eq(exp.event.id, "quest_hollow_soulstone")
  X.act(exp, { "choose", 1 })
  assert(hasRelic(exp, "hollow_soulstone"))
  eq(Q.view(exp).stage, 0)
  -- tués par une carte : ne comptent pas
  fight(exp, { "q_small", "q_small", "q_small" })
  win(exp, nil)
  eq(exp.quest.progress, 0)
  X.act(exp, { "leave" })
  -- tués par un tic de DoT : comptent (combat en cours compris dans la vue)
  local c = fight(exp, { "q_small", "q_small", "q_small" })
  Combat.applyStatus(c, c.enemies[1], "pain", 9)
  Combat.tickDot(c, c.enemies[1])
  assert(c.enemies[1].dead)
  eq(c.tally.dotKills, 1)
  eq((Q.progress(exp)), 1)
  win(exp, "dot")
  eq(exp.quest.progress, 3)
  X.act(exp, { "leave" })
  fight(exp, { "q_small", "q_small" })
  win(exp, "dot")
  eq(exp.quest.progress, 5); eq(exp.quest.stage, 1); eq(Q.view(exp).stage, 1, "à moitié pleine")
  for _ = 1, 3 do
    X.act(exp, { "leave" })
    fight(exp, { "q_small", "q_small", "q_small" })
    win(exp, "dot")
  end
  eq(exp.quest.progress, 14); eq(exp.quest.status, "active")
  X.act(exp, { "leave" })
  fight(exp, { "q_small" })
  win(exp, "dot")
  eq(exp.quest.status, "done"); eq(Q.view(exp).stage, 2, "pleine")
  assert(hasCard(exp, "major_soulstone"), "Major Soulstone ajoutée")
  local meta = Meta.new()
  meta.quests[STORY] = 1
  Meta.bank(meta, exp)
  eq(meta.quests[STORY], 2)
  eq(Q.unlockedCards(meta, "warlock")[1], "major_soulstone")
  -- proposable ensuite comme une carte du Warlock
  local nx = newExp({ quests = { [STORY] = 2 }, quest = false })
  local found = false
  for _, id in ipairs(X.cardPool(nx)) do if id == "major_soulstone" then found = true end end
  assert(found)
  local before = newExp({ quests = { [STORY] = 1 }, quest = false })
  for _, id in ipairs(X.cardPool(before)) do assert(id ~= "major_soulstone") end
end)

test("Major Soulstone : Last Breath à 30 % des PV max, +2 mana le tour suivant, une fois par combat ; paliers", function()
  eq(Card.tiers("major_soulstone"), 3)
  local c = Combat.new({ seed = 2, class = "warlock", hp = 10, maxHp = 70, deck = { { id = "shadow_bolt", up = false } },
    encounter = { "q_dummy" } })
  local inst = Card.new("major_soulstone", false, 99)
  c.player.powers[#c.player.powers + 1] = inst
  Combat.listenCard(c, "major_soulstone")
  Combat.loseHp(c, 50, "test")
  eq(c.player.hp, 21, "30 % de 70")
  assert(not c.result)
  Combat.endTurn(c)
  if not c.result and c.phase == "player" then eq(c.player.mana, Combat.BASE_MANA + 2) end
  Combat.loseHp(c, 500, "test")
  eq(c.result, "lost", "une fois par combat")
  local d2 = Card.defById("major_soulstone", 2)
  assert(d2.text:find("40%%"), d2.text)
end)

---------------------------------------------------------------------------
-- Chapitre 3 : Ritual Candles, cercle au feu de camp, légendaire
---------------------------------------------------------------------------

local function swampExp(quests)
  local exp = newExp({ quests = quests or { [STORY] = 2 } })
  X.enterZone(exp, "swamp")
  X.act(exp, { "continue" })
  return exp
end

test("chapitre 3 : « Draw the circle » au feu de camp (15 PV, Doomguard élite), victoire = légendaire", function()
  local exp = swampExp()
  eq(exp.quest.chapter, 3)
  meet(exp)
  eq(exp.event.id, "quest_ritual_candles")
  X.act(exp, { "choose", 1 })
  assert(hasCard(exp, "ritual_candles"))
  exp.phase = "campfire"
  local id = "quest:" .. STORY
  local found
  for _, a in ipairs(X.choices(exp)) do if a[1] == "campAction" and a[2] == id then found = true end end
  assert(found, "réponse proposée")
  -- absente si elle tuerait
  local hp0 = exp.hp
  exp.hp = 15
  for _, a in ipairs(X.choices(exp)) do assert(not (a[1] == "campAction" and a[2] == id), "mortelle : absente") end
  local ok = X.act(exp, { "campAction", id })
  eq(ok, false)
  exp.hp = hp0
  assert(X.act(exp, { "campAction", id }))
  eq(exp.hp, hp0 - 15)
  eq(exp.phase, "combat"); eq(exp.fight.kind, "elite"); eq(exp.combat.enemies[1].id, "doomguard")
  assert(exp.quest.fight)
  win(exp)
  eq(exp.quest.status, "done")
  assert(not hasCard(exp, "ritual_candles"), "bougies parties")
  assert(hasCard(exp, "everlasting_affliction"), "légendaire au deck")
  local meta = Meta.new()
  meta.quests[STORY] = 2
  eq(Q.legendaries(meta, "warlock")[1].unlocked, false)
  Meta.bank(meta, exp)
  eq(meta.quests[STORY], 3)
  local lg = Q.legendaries(meta, "warlock")
  eq(#lg, 3); eq(lg[3].id, "black_sun"); eq(lg[2].id, "legion_call"); eq(lg[2].unlocked, false); eq(lg[1].id, "everlasting_affliction"); eq(lg[1].unlocked, true)
  exp.result, exp.phase = "lost", "done"
  local sum = Meta.record(meta, exp)
  eq(sum.quest.unlocks.legendary, "everlasting_affliction")
end)

test("chapitre 3 : défaite contre le Doomguard = expédition perdue, rien d'acquis", function()
  local exp = swampExp()
  meet(exp)
  X.act(exp, { "choose", 1 })
  exp.phase = "campfire"
  assert(X.act(exp, { "campAction", "quest:" .. STORY }))
  local c = exp.combat
  Combat.loseHp(c, 999, "test")
  eq(c.result, "lost")
  X.act(exp, { "endTurn" })
  eq(exp.result, "lost")
  eq(exp.quest.status, "active")
  local meta = Meta.new()
  meta.quests[STORY] = 2
  Meta.record(meta, exp)
  eq(meta.quests[STORY], 2)
end)

---------------------------------------------------------------------------
-- Légendaire : Everlasting Affliction
---------------------------------------------------------------------------

local function legCombat(hand, opts)
  opts = opts or {}
  local deck = { { id = "everlasting_affliction", up = false } }
  for _, id in ipairs(hand) do deck[#deck + 1] = { id = id, up = false } end
  local c = Combat.new({ seed = 4, class = "warlock", hp = 60, maxHp = 70, deck = deck,
    encounter = opts.encounter or { "q_dummy", "q_dummy" }, potions = opts.potions })
  -- toute la pioche en main
  for i = #c.draw, 1, -1 do c.hand[#c.hand + 1] = table.remove(c.draw, i) end
  c.player.mana = 9
  return c
end

test("Everlasting Affliction : règle hors des piles ; les dégâts des cartes deviennent du DoT (cible, tous, Cast)", function()
  local c = legCombat({ "shadow_bolt", "rain_of_fire" })
  eq(c.legendary.id, "everlasting_affliction")
  for _, pile in ipairs({ c.hand, c.draw, c.discard }) do
    for _, x in ipairs(pile) do assert(x.id ~= "everlasting_affliction", "jamais piochée") end
  end
  local e1, e2 = c.enemies[1], c.enemies[2]
  local hp1 = e1.hp
  e1.block = 10
  assert(Combat.play(c, idxInHand(c, "shadow_bolt"), 1))
  eq(e1.hp, hp1, "le coup n'est pas porté")
  eq(e1.st.pain, 2, "6 × 35 % arrondi")
  eq(e1.block, 10, "l'Absorb de l'ennemi n'arrête rien")
  -- Cast « to all » : résolue au début du tour suivant, en DoT sur tous
  assert(Combat.play(c, idxInHand(c, "rain_of_fire")))
  Combat.endTurn(c)
  assert((e2.st.pain or 0) == 4, "Cast résolue en DoT sur tous")
end)

test("Everlasting Affliction : ni potions ni démons ; sans bonus de Soul Shard ; une par deck, verrouillée", function()
  local c = legCombat({ "summon_infernal" }, { potions = { "liquid_fire" } })
  local e1 = c.enemies[1]
  local hp1 = e1.hp
  assert(Combat.usePotion(c, 1, 1))
  eq(e1.hp, hp1 - 10, "potion : dégâts directs")
  eq(e1.st.pain, 3)
  -- démon : coups de fin de tour directs
  assert(Combat.play(c, idxInHand(c, "summon_infernal")))
  local hp2 = c.enemies[2].hp
  c.enemies[2].st.pain = nil
  Combat.endTurn(c)
  assert(c.enemies[2].hp < hp2, "Infernal : coup porté")
  -- Soul Shards : pas de bonus sur les dégâts convertis
  local d = legCombat({ "shadow_bolt" })
  d.player.res = 5
  assert(Combat.play(d, idxInHand(d, "shadow_bolt"), 1))
  eq(d.enemies[1].st.pain, 2, "sans bonus de Soul Shard")
  -- expédition : voie de départ, verrouillée
  local exp = newExp({ path = "everlasting_affliction", quest = false })
  local i = hasCard(exp, "everlasting_affliction")
  assert(i, "au deck dès le départ")
  exp.phase, exp.shop, exp.gold = "merchant", { cards = {}, relics = {}, potions = {}, removed = 0 }, 999
  local ok, why = X.act(exp, { "remove", i })
  eq(ok, false); eq(why, "locked")
  exp.phase, exp.select = "select", { kind = "dupe" }
  ok, why = X.act(exp, { "select", i })
  eq(ok, false)
  assert(not X.canUpgrade(exp, i))
  for _, id in ipairs(X.cardPool(exp, true)) do assert(id ~= "everlasting_affliction") end
  for _, id in ipairs(X.epicPool(exp)) do assert(id ~= "everlasting_affliction") end
  -- une par deck : la récompense du chapitre 3 ne l'ajoute pas une deuxième fois
  Q.REWARDS.legendary(exp, { "legendary", "everlasting_affliction" })
  local n = 0
  for _, card in ipairs(exp.deck) do if card.id == "everlasting_affliction" then n = n + 1 end end
  eq(n, 1)
  -- mauvaise voie refusée
  assert(not pcall(X.new, { seed = 1, class = "warlock", path = "shadow_bolt" }))
  assert(not pcall(X.new, { seed = 1, class = "priest", path = "everlasting_affliction" }))
end)

test("voie de départ validée contre le compte (Meta.expeditionOpts, Save.start)", function()
  local db = Save.new()
  local exp, why = Save.start(db, { seed = 1, class = "warlock", key = 0, path = "everlasting_affliction" })
  eq(exp, nil); eq(why, "path locked")
  db.meta.quests[STORY] = 3
  exp = Save.start(db, { seed = 1, class = "warlock", key = 0, path = "everlasting_affliction" })
  assert(exp and hasCard(exp, "everlasting_affliction"))
  eq(exp.quest.story, "warlock_demonology", "deuxième histoire")
  eq(db.records[1].start.path, "everlasting_affliction")
  db.current = nil
  local x2 = Save.start(db, { seed = 1, class = "warlock", key = 0, path = "none" })
  assert(x2 and not hasCard(x2, "everlasting_affliction"))
  db.current = nil
  local _, w3 = Save.start(db, { seed = 1, class = "priest", key = 0, path = "everlasting_affliction" })
  eq(w3, "path locked")
end)

---------------------------------------------------------------------------
-- Sauvegarde, rejeu
---------------------------------------------------------------------------

test("migration : une méta v9 (v0.3.0) sans quêtes se charge (meta.quests vide), entrées invalides retirées", function()
  local v9 = { version = 9, meta = { runs = 2, zones = {}, classes = { warlock = { xp = 10, runs = 2, wins = 0,
    zones = {}, talents = {} } }, flags = {} }, journal = {}, quarantine = {}, records = {} }
  local db, note = Save.migrate(v9)
  eq(note, "migrated"); eq(db.version, Save.VERSION)
  eq(type(db.meta.quests), "table"); eq(next(db.meta.quests), nil)
  assert(Save.validate(db))
  db.meta.quests = { [STORY] = "2", bad = 0, [3] = 1 }
  Save.normalize(db)
  eq(db.meta.quests[STORY], 2); eq(db.meta.quests.bad, nil); eq(db.meta.quests[3], nil)
  assert(Save.validate(db))
  eq(Meta.unlocks(db.meta, "warlock").quests[STORY], 2)
  -- expédition en cours d'avant les quêtes : se recharge, sans quête
  local exp = newExp({ class = "warlock", quest = false })
  local v9b = { version = 9, meta = Meta.new(), current = exp, journal = {}, quarantine = {}, records = {} }
  v9b.meta.quests = nil
  local db2 = Save.migrate(v9b)
  assert(db2.current, "expédition gardée")
  eq(db2.current.quest, nil)
end)

-- Expédition jouée par le bot à travers Save.act (même chemin que l'interface).
local function botRun(o)
  local db = Save.new()
  o.act = function(_, a) return Save.act(db, a) end
  o.onNew = function(exp, xopts)
    db.current = exp
    R.begin(db, exp, xopts, { date = "2026-12-15 12:00", addon = "test" })
  end
  local _, exp = SE.play(o)
  return db, exp
end

test("rejeu : expédition avec quête et voie de départ rejouée à l'identique", function()
  local found = 0
  for _, o in ipairs({
    { class = "warlock", seed = 2, bot = "human", zones = 0, level = 1, quest = true },
    { class = "warlock", seed = 4, bot = "human", zones = 0, level = 1, quest = true, questDone = 1 },
    { class = "warlock", seed = 6, bot = "human", zones = 2, level = 3, quest = true, questDone = 3,
      legendary = "everlasting_affliction" },
  }) do
    o.key = 0
    local db, exp = botRun(o)
    eq(exp.phase, "done")
    local rec = db.records[1]
    eq(rec.start.quest, true)
    if o.legendary then eq(rec.start.path, o.legendary) end
    if exp.quest and exp.quest.met then found = found + 1 end
    local res = R.replay(rec)
    assert(not res.diverged, res.diverged and res.diverged.why)
    eq(U.copy(res.exp.deck)[1].id, exp.deck[1].id)
    eq(#res.exp.deck, #exp.deck, "même deck")
    eq(res.exp.quest and res.exp.quest.status, exp.quest and exp.quest.status, "même quête")
  end
  assert(found >= 1, "au moins une rencontre de quête jouée")
end)

test("voie de départ : exp.legend garde l'id après les nœuds visités, la sauvegarde et le bilan de fin", function()
  local db = Save.new()
  db.meta.quests[STORY] = 3
  local snap, moves = nil, 0
  local o = { class = "warlock", seed = 6, bot = "human", key = 0, zones = 2, level = 3, quest = true, questDone = 3,
    legendary = "everlasting_affliction" }
  o.act = function(_, a)
    local ok, why = Save.act(db, a)
    if ok and a[1] == "path" then
      moves = moves + 1
      -- sauvegarde au milieu de la zone (3e nœud) : copie de données simples, rechargée comme les SavedVariables
      if moves == 3 then snap = U.copy(db) end
    end
    return ok, why
  end
  o.onNew = function(exp, xopts)
    db.current = exp
    R.begin(db, exp, xopts, { date = "2026-12-15 12:00", addon = "test" })
  end
  local _, exp = SE.play(o)
  assert(moves >= 3, "au moins trois nœuds visités")
  eq(exp.legend, "everlasting_affliction")
  eq(type(exp.path), "table", "exp.path : nœuds visités")
  assert(snap, "sauvegarde prise")
  local back = Save.migrate(snap)
  assert(back.current, "expédition rechargée")
  eq(back.current.legend, "everlasting_affliction")
  assert(#back.current.path >= 1, "nœuds visités gardés")
  eq(db.records[1].start.path, "everlasting_affliction")
  eq(exp.phase, "done")
  local summary, entry = Save.finish(db, "2026-12-15 13:00")
  eq(summary.legend, "everlasting_affliction", "bilan")
  eq(entry.legend, "everlasting_affliction", "journal")
end)

test("histoires terminées : aucune trace des quêtes (pas de compteurs, pas de case, même expédition)", function()
  for _, class in ipairs({ "priest", "rogue" }) do
    local all = {}
    for _, sid in ipairs(Q.stories(class)) do all[sid] = 3 end
    local a = newExp({ class = class, seed = 11, quests = all })
    local b = newExp({ class = class, seed = 11, quest = false })
    eq(a.quest, nil); eq(X.wantsTally(a), false)
    for i, n in ipairs(a.map.nodes) do eq(n.kind, b.map.nodes[i].kind) end
  end
end)

print(("%d réussis, %d échoués"):format(passed, failed))
if failed == 0 then print("ALL PASS") else os.exit(1) end
