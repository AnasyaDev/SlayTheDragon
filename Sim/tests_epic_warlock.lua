-- Tests des sept cartes épiques du Warlock (docs/classes/warlock.md, § 5) : chaque épique à chaque palier, les
-- précisions de la fiche (Leech avant le plafond des PV, Spread une fois par carte à cible unique et sans bonus,
-- Unleash seulement pour les Soul Shards perdus au plafond pendant un paiement, Harvest au premier lancer de Siphon
-- Life du tour et soin lu avant les tics, Soulburn par resCap), Malefic avec Harvest et Brimstone, et aucune
-- épique ne donne de Soul Shard.
-- Usage : lua5.1 Sim/tests_epic_warlock.lua   (ou luajit) — doit finir par ALL PASS.
local root = (arg and arg[0] or ""):match("^(.*)/Sim/[^/]*$") or "."
if jit and jit.opt then pcall(jit.opt.start, "maxtrace=65535", "maxmcode=262144") end
local ns = dofile(root .. "/Sim/load.lua")(root)
local X, Save, Combat, Card, WL, L = ns.Expedition, ns.Save, ns.Combat, ns.Card, ns.Warlock, ns.Language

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

-- Ennemis de test (retirés à la fin)
local E = ns.Enemies
E.we_dummy = { name = "Mannequin", hp = 200,
  moves = { idle = { name = "Rien", intent = "buff", actions = {} } }, pattern = { "idle" } }
E.we_small = { name = "Petit", hp = 8,
  moves = { idle = { name = "Rien", intent = "buff", actions = {} } }, pattern = { "idle" } }
E.we_hitter = { name = "Cogneur", hp = 200,
  moves = { hit = { name = "Coup", intent = "attack", actions = { { "attack", 20 } } } }, pattern = { "hit" } }

local EPICS = { "soul_leech", "pandemic", "demonic_empowerment", "fire_and_brimstone", "dark_harvest",
  "master_demonologist", "dark_soul" }
local ZONES = { "westfall", "duskwood", "wetlands", "stranglethorn", "swamp", "steppes", "blackrock" }
local PATHS = { "destruction", "affliction", "demonology", "destruction", "affliction", "demonology", "affliction" }
-- fiche § 5 : mot de règle, champ du nombre, N par palier (base / +1 / +2 / +3)
local RULES = {
  soul_leech = { "leech", "epicPct", { 50, 75, 100, 125 } },
  pandemic = { "spread", "epicN", { 1, 2, 3, 4 } },
  demonic_empowerment = { "unleash", "epicN", { 1, 2, 3, 4 } },
  fire_and_brimstone = { "brimstone", "epicN", { 1, 2, 3, 4 } },
  dark_harvest = { "harvest", "epicN", { 1, 2, 3, 4 } },
  master_demonologist = { "mastery", "epicN", { 3, 4, 5, 6 } },
  dark_soul = { "soulburn", "epicN", { 7, 8, 9, 10 } },
}
local function N(id, k) return Card.defById(id, Card.upValue(k or 0))[RULES[id][2]] end

-- Combat du Warlock : main imposée (le reste en pioche), mana 9, sans bibelot sauf opts.relics ; opts.epic (id ou
-- liste d'ids), opts.up (palier 0..3).
local FILL = { "demon_skin", "demon_skin", "demon_skin", "demon_skin", "demon_skin", "demon_skin" }
local function setup(hand, opts)
  opts = opts or {}
  local deck = {}
  for _, id in ipairs(hand) do deck[#deck + 1] = { id = id, up = false } end
  for _, id in ipairs(opts.extra or FILL) do deck[#deck + 1] = { id = id, up = false } end
  local epics = opts.epic
  if type(epics) == "string" then epics = { epics } end
  for _, id in ipairs(epics or {}) do deck[#deck + 1] = { id = id, up = Card.upValue(opts.up or 0) } end
  local c = Combat.new({ seed = opts.seed or 7, class = "warlock", hp = opts.hp or 60, maxHp = 70, deck = deck,
    encounter = opts.encounter or { "we_dummy" }, relics = opts.relics, stats = true })
  local all = {}
  for _, x in ipairs(c.hand) do all[#all + 1] = x end
  for _, x in ipairs(c.draw) do all[#all + 1] = x end
  c.hand, c.draw = {}, {}
  local byId = {}
  for _, x in ipairs(all) do byId[x.id] = byId[x.id] or {}; table.insert(byId[x.id], x) end
  for _, id in ipairs(hand) do c.hand[#c.hand + 1] = assert(table.remove(byId[id] or {}), "carte absente : " .. id) end
  for _, l in pairs(byId) do for _, x in ipairs(l) do c.draw[#c.draw + 1] = x end end
  c.player.mana = opts.mana or 9
  return c
end

local function idx(c, id)
  for i, x in ipairs(c.hand) do if x.id == id then return i end end
  error("pas en main : " .. id)
end
local function play(c, id, t)
  local ok, why = Combat.play(c, idx(c, id), t)
  assert(ok, "jeu refusé : " .. id .. " (" .. tostring(why) .. ")")
end
local function power(c, id, up)
  local inst = Card.new(id, up or false, c.nextUid)
  c.nextUid = c.nextUid + 1
  c.player.powers[#c.player.powers + 1] = inst
  Combat.listenCard(c, id)
  return inst
end
local function cast(c)
  local ok, why = Combat.castSpell(c)
  assert(ok, "Siphon Life refusée (" .. tostring(why) .. ")")
end
local function z(c, key) return (c.stats.zone or {})[key] or 0 end
local function lost(c, i) return c.enemies[i].maxHp - c.enemies[i].hp end

---------------------------------------------------------------------------
-- Données communes
---------------------------------------------------------------------------
test("sept épiques : une par zone, voie de la fiche, epic, Power sans coût ni niveau, texte « Epic. » et N", function()
  for i, id in ipairs(EPICS) do
    local d = ns.Cards[id]
    assert(d, id)
    eq(d.class, "warlock", id); eq(d.zone, ZONES[i], id); eq(d.path, PATHS[i], id)
    eq(d.rarity, "epic", id); eq(d.type, "power", id)
    assert(d.epic and d.power and d.deckHooks, id .. " : épique, Power, crochets du deck")
    eq(d.cost, 0, id .. " coût (jamais payé)"); eq(d.level, nil, id .. " niveau")
    assert(Card.isEpic(d) and not d.variant)
    eq(Card.tiers(id), 3, id .. " : trois paliers")
    for k = 0, 3 do
      local u = Card.defById(id, Card.upValue(k))
      eq(u[RULES[id][2]], RULES[id][3][k + 1], id .. Card.suffix(k) .. " : N de la fiche")
      eq(u.text:match("^[^\n]+"), "Epic.", id)
      local body = u.text:match("^Epic%.\n(.+)$")
      assert(body and not body:find("\n"), id .. " : une clause après la plaque")
      assert(not (" " .. u.text:lower() .. " "):find("[^%a]your?[^%a]"), id .. " : ni you ni your")
      assert(u.text:find(tostring(u[RULES[id][2]]), 1, true), id .. Card.suffix(k) .. " : N dans le texte")
    end
    eq(ns.Meta.zoneCards("warlock", ZONES[i])[1], id, id .. " : carte de zone")
    eq(#ns.Meta.zoneCards("warlock", ZONES[i]), 1, id .. " : seule carte de sa zone")
  end
  for _, id in ipairs(Card.pool("warlock")) do assert(not ns.Cards[id].epic, "réserve : " .. id) end
  local paths = {}
  for _, p in ipairs(PATHS) do paths[p] = (paths[p] or 0) + 1 end
  eq(paths.affliction, 3); eq(paths.demonology, 2); eq(paths.destruction, 2)
end)

test("mots de règle : un par épique, N du palier, à-côté de 110 caractères au plus et deux phrases", function()
  local texts = {
    leech = "Siphon Life also gains Absorb equal to 50% of its heal, overheal included.",
    spread = "A card that applies DoT to one enemy also applies DoT 1 to each other enemy.",
    unleash = "Each Soul Shard lost to the cap makes the demon act, once per turn at most.",
    brimstone = "Each Attack that hits an enemy with DoT raises that DoT by 1.",
    harvest = "The first Siphon Life each turn then makes the highest enemy DoT tick.",
    mastery = "End of turn with a demon in play: gain 3 Absorb, +1 per Soul Shard.",
    soulburn = "Soul Shards go up to 7 instead of 5.",
  }
  for _, id in ipairs(EPICS) do
    for k = 0, 3 do
      local up = Card.upValue(k)
      local words = L.ruleWords(Card.defById(id, up))
      eq(#words, 1, id .. " : un mot de règle")
      local w = words[1]
      eq(w.key, RULES[id][1], id); eq(w.n, RULES[id][3][k + 1], id .. Card.suffix(k) .. " : N lu sur la carte")
      local line = w.kw.name .. ": " .. L.ruleText(w.kw, w.n, up)
      assert(#line <= 110, id .. " : " .. #line .. " caractères")
      assert(not line:find("%f[%w]N%f[%W]"), id .. " : N remplacé")
      local s = select(2, line:gsub("[.!?]$", "")) + select(2, line:gsub("[.!?] ", ""))
      assert(s <= 2, id .. " : deux phrases au plus")
      if k == 0 then eq(L.ruleText(w.kw, w.n, false), texts[w.key], id .. " : à-côté de base") end
    end
  end
  eq(L.ruleText(L.keywords.unleash, 3, true), "Each Soul Shard lost to the cap makes the demon act, 3 times per turn at most.")
  eq(L.ruleText(L.keywords.harvest, 2, true), "The first Siphon Life each turn then makes the 2 highest enemy DoTs tick.")
  for _, lab in ipairs({ "Siphon Life", "DoT applied", "Lost Soul Shards", "Attacks", "End of turn", "Soul Shards" }) do
    assert(L.knownLabel(lab), "déclencheur connu : " .. lab)
  end
end)

test("épique dans le deck : en jeu (c.epic), dans aucune pile, combat sauvegardable", function()
  for _, id in ipairs(EPICS) do
    for k = 0, 3 do
      local c = setup({ "shadow_bolt" }, { epic = id, up = k })
      eq(c.epic.id, id); eq(c.epic.up, Card.upValue(k))
      eq(WL.epic(c), id); eq(WL.epic(c, id), id)
      for _, pile in ipairs({ c.hand, c.draw, c.discard, c.exhaust }) do
        for _, x in ipairs(pile) do assert(x.id ~= id, id .. " : dans une pile") end
      end
      assert(Save.isPlain(c), id .. " : sauvegardable")
    end
  end
end)

---------------------------------------------------------------------------
-- Soul Leech (Westfall) : Leech
---------------------------------------------------------------------------
test("Leech : Siphon Life donne N % de son soin en Absorb, chaque palier, arrondi bas", function()
  for k = 0, 3 do
    local c = setup({}, { epic = "soul_leech", up = k, hp = 30 })
    c.enemies[1].st.pain = 20
    c.player.res = 3
    cast(c)
    eq(c.player.hp, 45, "soin 15")
    eq(c.player.block, math.floor(15 * N("soul_leech", k) / 100), "palier " .. k)
  end
  local c = setup({}, { epic = "soul_leech", hp = 30 })
  c.enemies[1].st.pain = 7
  c.player.res = 2
  cast(c)
  eq(c.player.block, 3, "7 × 50 % = 3,5 → 3")
end)

test("Leech : soin compté avant le plafond des PV (65/70, soin 25 : 5 rendus, 25 × N % en Absorb)", function()
  for k = 0, 3 do
    local c = setup({}, { epic = "soul_leech", up = k, hp = 65 })
    c.enemies[1].st.pain = 30
    c.player.res = 5
    cast(c)
    eq(c.player.hp, 70, "5 PV rendus")
    eq(c.player.block, math.floor(25 * N("soul_leech", k) / 100), "palier " .. k .. " : le soin perdu compte")
  end
  -- PV pleins : rien de rendu, tout en Absorb
  local f = setup({}, { epic = "soul_leech", hp = 70, up = 2 })
  f.enemies[1].st.pain = 10
  f.player.res = 2
  cast(f)
  eq(f.player.hp, 70); eq(f.player.block, 10, "100 % de 10")
end)

test("Leech : soin réduit (crochet heal) lu réduit ; DoT 0 : rien ; chaque Siphon Life dépense ses Soul Shards", function()
  ns.Cards.we_halfheal = { id = "we_halfheal", name = "Half", type = "power", power = true, cost = 0, effects = {},
    text = "Power.", hooks = { heal = function(c, src, v) return math.floor(v / 2) end } }
  local c = setup({}, { epic = "soul_leech", hp = 30, up = 2 })
  power(c, "we_halfheal")
  c.enemies[1].st.pain = 20
  c.player.res = 4
  cast(c)
  eq(c.player.hp, 40, "soin 20 divisé par deux")
  eq(c.player.block, 10, "Leech lit le soin réduit")
  ns.Cards.we_halfheal = nil
  local z0 = setup({}, { epic = "soul_leech", hp = 30 })
  z0.player.res = 3
  cast(z0)
  eq(z0.player.block, 0, "DoT 0 : soin 0, aucun Absorb"); eq(z0.player.res, 0, "Soul Shards dépensés quand même")
  -- relancée : chaque lancer donne son propre Absorb, sur ses propres Soul Shards
  local r = setup({ "corruption" }, { epic = "soul_leech", hp = 30 })
  r.enemies[1].st.pain = 20
  r.player.res = 1
  cast(r)
  eq(r.player.block, 2, "5 → 2")
  play(r, "corruption", 1)
  eq(r.player.res, 1)
  cast(r)
  eq(r.player.block, 4, "encore 5 → 2")
end)

---------------------------------------------------------------------------
-- Pandemic (Duskwood) : Spread
---------------------------------------------------------------------------
local THREE = { "we_dummy", "we_dummy", "we_dummy" }

test("Spread : carte à cible unique, DoT N sur chaque autre ennemi, sans bonus de Soul Shard, chaque palier", function()
  for k = 0, 3 do
    local c = setup({ "corruption" }, { epic = "pandemic", up = k, encounter = THREE })
    c.player.res = 3
    play(c, "corruption", 2)
    eq(c.enemies[2].st.pain, 3 + 4, "cible : DoT 3 + 4 Soul Shards")
    eq(c.enemies[1].st.pain, N("pandemic", k), "autre : N seul, palier " .. k)
    eq(c.enemies[3].st.pain, N("pandemic", k))
    eq(c.player.res, 4, "Spread ne donne ni ne prend de Soul Shard")
  end
  -- Unstable Affliction, Immolate, Curse of Exhaustion : une fois par carte
  local c = setup({ "unstable_affliction", "immolate", "curse_of_exhaustion" }, { epic = "pandemic", encounter = THREE })
  play(c, "unstable_affliction", 1)
  eq(c.enemies[2].st.pain, 1); eq(c.enemies[3].st.pain, 1)
  play(c, "immolate", 1)
  eq(c.enemies[2].st.pain, 2); eq(c.enemies[3].st.pain, 2)
  play(c, "curse_of_exhaustion", 1)
  eq(c.enemies[2].st.pain, 3, "une fois par carte"); eq(c.enemies[3].st.pain, 3)
  eq(z(c, "warlock_spread"), 6, "3 cartes × 2 ennemis × 1")
end)

test("Spread : rien pour une carte à tous, Soul Swap, Orb, démon, Siphon Life, Malefic Grasp, ennemi seul", function()
  local s = setup({ "seed_of_corruption", "soul_swap", "malefic_grasp" }, { epic = "pandemic", encounter = THREE })
  play(s, "seed_of_corruption")
  for i = 1, 3 do eq(s.enemies[i].st.pain, 3, "Seed : 2 + 1 à chacun, pas de Spread") end
  play(s, "soul_swap", 1)
  eq(s.enemies[2].st.pain, 3 + 3, "Soul Swap copie, sans Spread")
  s.player.res = 2
  play(s, "malefic_grasp", 1)
  eq(s.enemies[2].st.pain, 6, "Malefic n'est pas un DoT")
  eq(z(s, "warlock_spread"), 0)
  -- Orb of Soran'ruk : DoT 2 au début du combat, rien de plus
  local o = setup({}, { epic = "pandemic", encounter = THREE, relics = { "orb_of_soranruk" } })
  for i = 1, 3 do eq(o.enemies[i].st.pain, 2, "Orb seule") end
  -- Summon Darkglare : DoT de fin de tour, pas une carte jouée
  local d = setup({}, { epic = "pandemic", encounter = THREE })
  power(d, "summon_darkglare")
  WL.demonActs(d, 1)
  for i = 1, 3 do eq(d.enemies[i].st.pain, 3, "Darkglare seul") end
  -- Siphon Life
  local sl = setup({}, { epic = "pandemic", encounter = THREE, hp = 30 })
  sl.enemies[1].st.pain = 5
  sl.player.res = 1
  cast(sl)
  eq(sl.enemies[2].st.pain, nil, "Siphon Life ne pose rien")
  -- cible tuée par le coup d'Immolate avant le DoT : rien posé, rien répandu
  local k = setup({ "immolate" }, { epic = "pandemic", encounter = { "we_small", "we_dummy" } })
  k.enemies[1].hp = 3
  play(k, "immolate", 1)
  assert(k.enemies[1].dead); eq(k.enemies[2].st.pain, nil, "aucun DoT posé : pas de Spread")
  -- ennemi seul : rien à répandre ; mort : ignoré
  local m = setup({ "corruption" }, { epic = "pandemic", encounter = THREE })
  m.enemies[3].dead = true
  play(m, "corruption", 1)
  eq(m.enemies[2].st.pain, 1); eq(m.enemies[3].st.pain, nil, "mort : ignoré")
end)

---------------------------------------------------------------------------
-- Demonic Empowerment (Wetlands) : Unleash
---------------------------------------------------------------------------
test("Unleash : Soul Shard perdu au plafond pendant un paiement → le démon agit, N fois par tour au plus", function()
  for k = 0, 3 do
    local n = N("demonic_empowerment", k)
    local c = setup({ "dark_pact", "dark_pact", "dark_pact" }, { epic = "demonic_empowerment", up = k, hp = 69 })
    power(c, "summon_imp")
    c.player.res = 5
    play(c, "dark_pact") -- 6 PV : 2 Soul Shards perdus
    eq(c.player.res, 5, "rien gagné au-delà du plafond")
    eq(z(c, "warlock_demon_acts"), math.min(2, n), "palier " .. k .. " : premier paiement")
    play(c, "dark_pact")
    play(c, "dark_pact")
    eq(z(c, "warlock_demon_acts"), math.min(6, n), "palier " .. k .. " : N par tour au plus")
    eq(z(c, "warlock_shards_lost"), 6)
    eq(lost(c, 1), z(c, "warlock_demon_acts") * (2 + 5), "Imp : 2 + 5 Soul Shards par action")
  end
end)

test("Unleash : compte remis à chaque tour ; sans démon rien (compte intact) ; pas au plafond, Surge, fin de combat : rien", function()
  local c = setup({ "corruption", "corruption", "corruption" }, { epic = "demonic_empowerment", hp = 60 })
  c.player.res = 5
  play(c, "corruption", 1)
  eq(z(c, "warlock_demon_acts"), 0, "sans démon : rien")
  eq(c.cls.unleash, nil, "compte intact")
  power(c, "summon_imp")
  play(c, "corruption", 1)
  eq(z(c, "warlock_demon_acts"), 1, "démon posé : agit")
  play(c, "corruption", 1)
  eq(z(c, "warlock_demon_acts"), 1, "N = 1 par tour")
  Combat.endTurn(c)
  local acts = z(c, "warlock_demon_acts") -- l'Imp a agi en fin de tour
  c.hand = { Card.new("corruption", false, 990) }
  c.player.res = 5
  play(c, "corruption", 1)
  eq(z(c, "warlock_demon_acts"), acts + 1, "tour suivant : de nouveau")
  -- pas au plafond : Soul Shard gagné, rien ; Surge : dépense, rien
  local p = setup({ "corruption", "malefic_grasp" }, { epic = "demonic_empowerment" })
  power(p, "summon_imp")
  p.player.res = 3
  play(p, "corruption", 1)
  eq(p.player.res, 4); eq(z(p, "warlock_demon_acts"), 0, "pas au plafond")
  play(p, "malefic_grasp", 1)
  eq(p.player.res, 0); eq(z(p, "warlock_demon_acts"), 0, "Surge : rien")
  -- fin de combat : Soul Shards perdus sans action du démon
  local f = setup({ "shadow_bolt" }, { epic = "demonic_empowerment", encounter = { "we_small" } })
  power(f, "summon_imp")
  f.player.res = 5
  f.enemies[1].hp = 1
  play(f, "shadow_bolt", 1)
  assert(f.result, "combat gagné")
  eq(z(f, "warlock_demon_acts"), 0, "fin de combat : rien")
end)

---------------------------------------------------------------------------
-- Fire and Brimstone (Stranglethorn Vale) : Brimstone
---------------------------------------------------------------------------
test("Brimstone : une Attack qui touche un ennemi porteur de DoT monte ce DoT de N, chaque palier", function()
  for k = 0, 3 do
    local c = setup({ "shadow_bolt", "shadow_bolt" }, { epic = "fire_and_brimstone", up = k })
    c.enemies[1].st.pain = 5
    play(c, "shadow_bolt", 1)
    eq(c.enemies[1].st.pain, 5 + N("fire_and_brimstone", k), "palier " .. k)
    play(c, "shadow_bolt", 1)
    eq(c.enemies[1].st.pain, 5 + 2 * N("fire_and_brimstone", k), "à chaque coup")
    eq(c.player.res, 0, "aucun Soul Shard")
  end
end)

test("Brimstone : sans DoT, Skill, coup mortel : rien ; Rain of Fire : chaque ennemi porteur, une fois", function()
  local c = setup({ "shadow_bolt", "curse_of_exhaustion" }, { epic = "fire_and_brimstone" })
  play(c, "shadow_bolt", 1)
  eq(c.enemies[1].st.pain, nil, "sans DoT : rien")
  c.enemies[1].st.pain = 4
  play(c, "curse_of_exhaustion", 1)
  eq(c.enemies[1].st.pain, 4 + 3, "Skill : DoT 3 posé, pas de Brimstone")
  local r = setup({ "rain_of_fire" }, { epic = "fire_and_brimstone", up = 1, encounter = THREE })
  r.enemies[1].st.pain, r.enemies[3].st.pain = 3, 6
  r.player.st.instant = 1
  play(r, "rain_of_fire")
  eq(r.enemies[1].st.pain, 5); eq(r.enemies[2].st.pain, nil); eq(r.enemies[3].st.pain, 8)
  eq(z(r, "warlock_brimstone"), 4)
  local k = setup({ "shadow_bolt" }, { epic = "fire_and_brimstone", encounter = { "we_small", "we_dummy" } })
  k.enemies[1].st.pain, k.enemies[1].hp = 3, 4
  play(k, "shadow_bolt", 1)
  assert(k.enemies[1].dead); eq(z(k, "warlock_brimstone"), 0, "coup mortel : rien")
end)

test("Brimstone et Malefic : le DoT relevé tique doublé puis tombe de moitié ; Conflagrate tique le DoT relevé", function()
  local c = setup({ "shadow_bolt" }, { epic = "fire_and_brimstone" })
  c.enemies[1].st.pain, c.enemies[1].st.malefic = 10, 2
  play(c, "shadow_bolt", 1)
  eq(c.enemies[1].st.pain, 11)
  local before = lost(c, 1)
  Combat.endTurn(c)
  eq(lost(c, 1) - before, 22, "tic doublé du DoT relevé")
  eq(c.enemies[1].st.pain, 5, "moitié de 11")
  -- Conflagrate : coup (relève le DoT), puis le tic part tout de suite, doublé sous Malefic
  local f = setup({ "conflagrate" }, { epic = "fire_and_brimstone", up = 3 })
  f.enemies[1].st.pain, f.enemies[1].st.malefic = 6, 1
  play(f, "conflagrate", 1)
  eq(lost(f, 1), 4 + 2 * (6 + 4), "4, puis tic de 2 × 10")
  eq(f.enemies[1].st.pain, 5, "moitié de 10")
  eq(f.player.res, 1, "seul le paiement donne un Soul Shard")
end)

---------------------------------------------------------------------------
-- Dark Harvest (Swamp of Sorrows) : Harvest
---------------------------------------------------------------------------
test("Harvest : soin lu avant les tics, puis le DoT des N ennemis au DoT le plus haut tique, chaque palier", function()
  for k = 0, 3 do
    local n = N("dark_harvest", k)
    local c = setup({}, { epic = "dark_harvest", up = k, hp = 30, encounter = { "we_dummy", "we_dummy", "we_dummy", "we_dummy" } })
    local dots = { 4, 10, 6, 8 }
    for i = 1, 4 do c.enemies[i].st.pain = dots[i] end
    c.player.res = 5
    cast(c)
    eq(c.player.hp, 55, "soin 25 sur un DoT total de 28, lu avant les tics")
    local order = { 2, 4, 3, 1 } -- DoT le plus haut d'abord
    for j, i in ipairs(order) do
      if j <= n then
        eq(lost(c, i), dots[i], "palier " .. k .. " : ennemi " .. i .. " a tiqué")
        eq(c.enemies[i].st.pain, dots[i] - 1, "puis baisse de 1")
      else
        eq(lost(c, i), 0, "palier " .. k .. " : ennemi " .. i .. " intact")
      end
    end
    eq(z(c, "warlock_harvest_ticks"), math.min(n, 4))
    eq(c.player.res, 0, "aucun Soul Shard rendu")
  end
end)

test("Harvest : seulement la première Siphon Life du tour, même sans DoT ; de nouveau au tour suivant ; égalité à gauche", function()
  local c = setup({ "corruption" }, { epic = "dark_harvest", hp = 30, encounter = { "we_dummy", "we_dummy" } })
  c.enemies[1].st.pain, c.enemies[2].st.pain = 5, 5
  c.player.res = 1
  cast(c)
  eq(lost(c, 1), 5, "égalité : le plus à gauche"); eq(lost(c, 2), 0)
  play(c, "corruption", 2)
  cast(c)
  eq(lost(c, 1) + lost(c, 2), 5, "deuxième Siphon Life du tour : aucun tic")
  Combat.endTurn(c)
  local a, b = lost(c, 1), lost(c, 2)
  c.player.res = 1
  cast(c)
  assert(lost(c, 1) + lost(c, 2) > a + b, "tour suivant : un tic de plus")
  -- première Siphon Life sans DoT : la Harvest du tour est prise
  local e = setup({ "corruption" }, { epic = "dark_harvest", hp = 30 })
  e.player.res = 1
  cast(e)
  play(e, "corruption", 1)
  cast(e)
  eq(lost(e, 1), 0, "plus de Harvest ce tour")
end)

test("Harvest et Malefic : le tic part doublé puis le DoT tombe de moitié ; ennemi tué : rien d'autre", function()
  local c = setup({}, { epic = "dark_harvest", hp = 30 })
  c.enemies[1].st.pain, c.enemies[1].st.malefic = 12, 1
  c.player.res = 3
  cast(c)
  eq(c.player.hp, 42, "soin lu sur la valeur (12), pas le tic doublé")
  eq(lost(c, 1), 24, "tic doublé"); eq(c.enemies[1].st.pain, 6, "moitié")
  eq(c.enemies[1].st.malefic, 1, "le tic ne consomme pas de tour de Malefic")
  local k = setup({}, { epic = "dark_harvest", hp = 30, encounter = { "we_small", "we_dummy" } })
  k.enemies[1].st.pain = 9
  k.enemies[2].st.pain = 2
  k.player.res = 2
  cast(k)
  assert(k.enemies[1].dead, "tué par le tic"); eq(k.player.res, 0, "aucun Soul Shard"); eq(lost(k, 2), 0)
  eq(k.player.hp, 40, "soin 10 lu avant la mort (DoT 11, 2 Soul Shards)")
end)

---------------------------------------------------------------------------
-- Master Demonologist (Burning Steppes) : Mastery
---------------------------------------------------------------------------
test("Mastery : fin du tour avec un démon : N Absorb, +1 par Soul Shard, chaque palier ; sans démon : rien", function()
  for k = 0, 3 do
    local c = setup({}, { epic = "master_demonologist", up = k, encounter = { "we_hitter" } })
    power(c, "summon_felhunter")
    c.player.res = 2
    Combat.endTurn(c)
    eq(c.player.hp, 60 - (20 - (N("master_demonologist", k) + 2)), "palier " .. k)
    eq(z(c, "warlock_mastery_absorb"), N("master_demonologist", k) + 2)
  end
  local n = setup({}, { epic = "master_demonologist", encounter = { "we_hitter" } })
  n.player.res = 4
  Combat.endTurn(n)
  eq(n.player.hp, 40, "sans démon : aucun Absorb")
  -- Voidwalker : son Absorb et celui de Mastery s'ajoutent
  local v = setup({}, { epic = "master_demonologist", encounter = { "we_hitter" } })
  power(v, "summon_voidwalker")
  v.player.res = 1
  Combat.endTurn(v)
  eq(v.player.hp, 60 - (20 - (2 + 1) - (3 + 1)), "Voidwalker 3 + Mastery 4")
end)

---------------------------------------------------------------------------
-- Dark Soul (Blackrock Mountain) : Soulburn
---------------------------------------------------------------------------
test("Soulburn : plafond des Soul Shards à N (resCap), Siphon Life jusqu'à 5 × N, chaque palier", function()
  for k = 0, 3 do
    local n = N("dark_soul", k)
    local c = setup({}, { epic = "dark_soul", up = k, hp = 10 })
    eq(Combat.resCap(c), n, "palier " .. k)
    for _ = 1, n + 1 do WL.payShards(c, 3) end
    eq(c.player.res, n, "monte jusqu'à N"); eq(z(c, "warlock_shards_lost"), 1, "le suivant est perdu")
    c.enemies[1].st.pain = 100
    cast(c)
    eq(c.player.hp, math.min(70, 10 + 5 * n), "soin jusqu'à 5 × N")
  end
  local b = setup({}, { epic = "dark_soul", relics = { "felcloth_bag" } })
  eq(Combat.resCap(b), 8, "Felcloth Bag : +1 au-delà de N")
  eq(Combat.resCap(setup({})), 5, "sans épique : 5")
end)

---------------------------------------------------------------------------
-- Communs : aucune épique ne donne de Soul Shard ; plusieurs épiques ; bots et simulation
---------------------------------------------------------------------------
test("aucune épique ne donne de Soul Shard : seuls les PV payés en donnent", function()
  for _, id in ipairs(EPICS) do
    for k = 0, 3 do
      local c = setup({ "corruption", "immolate", "shadow_bolt", "dark_pact" },
        { epic = id, up = k, hp = 69, encounter = THREE })
      power(c, "summon_imp")
      play(c, "corruption", 1)
      play(c, "immolate", 1)
      play(c, "shadow_bolt", 1)
      cast(c)
      play(c, "dark_pact")
      Combat.endTurn(c)
      eq(z(c, "warlock_shards_gained") + z(c, "warlock_shards_lost"), 4, id .. Card.suffix(k) .. " : 12 PV payés")
    end
  end
end)

test("plusieurs épiques : Brimstone ne déclenche pas Spread ; Harvest et Leech sur le même lancer", function()
  local c = setup({ "shadow_bolt" }, { epic = { "pandemic", "fire_and_brimstone" }, encounter = THREE })
  c.enemies[1].st.pain = 4
  play(c, "shadow_bolt", 1)
  eq(c.enemies[1].st.pain, 5); eq(c.enemies[2].st.pain, nil, "pas de Spread")
  local h = setup({}, { epic = { "dark_harvest", "soul_leech" }, hp = 60 })
  h.enemies[1].st.pain = 20
  h.player.res = 2
  cast(h)
  eq(h.player.hp, 70); eq(h.player.block, 5, "Leech : 50 % de 10"); eq(lost(h, 1), 20, "Harvest")
end)

test("bots : note des épiques, l'épique du deck vaut plus ; conseils de construction ; expédition simulée", function()
  local b = ns.Classes.warlock.bot
  for _, id in ipairs(EPICS) do
    assert(b.epic({ deck = {} }, id), id .. " : note")
    assert(b.byEpic[id] and b.byEpic[id].rating and b.byEpic[id].upgrade and b.byEpic[id].remove, id .. " : conseils")
  end
  local exp = X.new({ seed = 2, class = "warlock", unlocks = ns.Meta.allUnlocked(7, 7), epic = "dark_harvest" })
  assert(b.epic(exp, "dark_harvest") > b.epic(exp, "soul_leech"), "l'épique du deck vaut plus")
  for i, id in ipairs({ "demonic_empowerment", "dark_soul" }) do
    local rec, e2 = ns.SimExpedition.play({ seed = 4 + i, class = "warlock", epic = id, zones = 7 })
    assert(rec and e2.phase == "done", id)
  end
end)

for _, id in ipairs({ "we_dummy", "we_small", "we_hitter" }) do E[id] = nil end

print(("%d réussis, %d échoués"):format(passed, failed))
if failed == 0 then print("ALL PASS") else os.exit(1) end
