-- Tests des sept cartes épiques du Prêtre (docs/zones/cartes-de-zone.md, « Priest ») : cas nominaux et cas
-- limites de la fiche. L'épique est posée en jeu (c.epic) comme le fait Combat.new, et un test vérifie qu'une
-- épique placée dans le deck de départ est active et dans aucune pile.
-- Usage : lua5.1 Sim/tests_epic_priest.lua   (ou luajit) — doit finir par ALL PASS.
local root = (arg and arg[0] or ""):match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local Combat, Card, Save, P = ns.Combat, ns.Card, ns.Save, ns.Priest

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

---------------------------------------------------------------------------
-- Ennemis de test (retirés à la fin)
---------------------------------------------------------------------------
local E = ns.Enemies
E.tp_dummy = { name = "Dummy", hp = 100, moves = { idle = { name = "Idle", intent = "buff", actions = {} } },
  pattern = { "idle" } }
E.tp_hitter = { name = "Hitter", hp = 100,
  moves = { hit = { name = "Hit", intent = "attack", actions = { { "attack", 10 } } } }, pattern = { "hit" } }
E.tp_twice = { name = "Twice", hp = 100,
  moves = { hit = { name = "Hits", intent = "attack", actions = { { "attack", 5, times = 2 } } } }, pattern = { "hit" } }
E.tp_kicker = { name = "Kicker", hp = 100,
  moves = { kick = { name = "Kick", intent = "attack", actions = { { "attack", 6, interrupts = true } } } },
  pattern = { "kick" } }

local function deckOf(list)
  local d = {}
  for i, id in ipairs(list) do d[i] = { id = id, up = false } end
  return d
end

-- Combat du Prêtre à main imposée (le reste en pioche) ; opts : hp, maxHp, encounter, extra (pioche).
local function setup(hand, opts)
  opts = opts or {}
  local list = {}
  for _, id in ipairs(hand) do list[#list + 1] = id end
  for _, id in ipairs(opts.extra or { "smite", "smite", "smite", "smite", "smite", "smite" }) do list[#list + 1] = id end
  local c = Combat.new({ seed = opts.seed or 7, class = "priest", hp = opts.hp or 60, maxHp = opts.maxHp or 60,
    deck = deckOf(list), encounter = opts.encounter or { "tp_dummy" } })
  local all = {}
  for _, x in ipairs(c.hand) do all[#all + 1] = x end
  for _, x in ipairs(c.draw) do all[#all + 1] = x end
  c.hand, c.draw = {}, {}
  local byId = {}
  for _, x in ipairs(all) do byId[x.id] = byId[x.id] or {}; table.insert(byId[x.id], x) end
  for _, id in ipairs(hand) do c.hand[#c.hand + 1] = table.remove(byId[id]) end
  for _, l in pairs(byId) do for _, x in ipairs(l) do c.draw[#c.draw + 1] = x end end
  return c
end

-- Pose l'épique en jeu comme Combat.new le fait pour l'épique du deck (c.epic, hors de toute pile).
local function epic(c, id, up)
  c.epic = { id = id, up = up or false, uid = 900 }
  local d = Card.defById(id, up)
  if d.whileInDeck then d.whileInDeck(c, c.epic) end
end

local function hi(c, id)
  for i, x in ipairs(c.hand) do if x.id == id then return i end end
  error("carte absente de la main : " .. id, 2)
end

local function play(c, id, t)
  local ok, why = Combat.play(c, hi(c, id), t)
  assert(ok, "jouée : " .. id .. " (" .. tostring(why) .. ")")
end

local function power(c, id, up)
  c.player.powers[#c.player.powers + 1] = Card.new(id, up or false, 800 + #c.player.powers)
end

local function hp(c) local t = {} for i, e in ipairs(c.enemies) do t[i] = e.hp end return t end

---------------------------------------------------------------------------
-- Données et socle
---------------------------------------------------------------------------
test("données : sept épiques, une par zone, coût 0 jamais payé, sans niveau, plaque Epic, améliorables", function()
  local zones = {}
  for _, id in ipairs(P.EPICS) do
    local d = ns.Cards[id]
    assert(d, id)
    eq(d.rarity, "epic", id); eq(d.class, "priest", id); eq(d.type, "power", id); eq(d.epic, true, id)
    eq(d.cost, 0, id .. " : coût (jamais payé)"); eq(d.level, nil, id .. " : niveau")
    assert(d.deckHooks, id .. " : crochets")
    assert(d.text:find("^Epic%.\n"), id .. " : « Epic. » en tête")
    assert(d.up and d.up.text, id .. " : amélioration")
    assert(not zones[d.zone], "une par zone"); zones[d.zone] = true
    eq(ns.Meta.zoneCards("priest", d.zone)[1], id)
  end
  for _, z in ipairs({ "westfall", "duskwood", "wetlands", "stranglethorn", "swamp", "steppes", "blackrock" }) do
    assert(zones[z], z)
  end
  eq(ns.Language.plateWord(ns.Language.plateByKey("epic"), ns.Cards.misery), "Epic")
end)

test("textes : les nombres affichés (carte et à-côté de ses mots de règle) sont ceux des réglages (ns.Priest)", function()
  local Lg = ns.Language
  local function has(id, up, s)
    local d = Card.defById(id, up)
    local out = { d.text }
    for _, r in ipairs(Lg.ruleWords(d)) do out[#out + 1] = r.kw.name .. ": " .. Lg.ruleText(r.kw, r.n, up) end
    local t = table.concat(out, "\n")
    assert(t:find(s, 1, true), id .. Card.suffix(up) .. " : « " .. s .. " » absent de « " .. t .. " »")
  end
  has("echo_of_light", false, "Each Regen heal: Sanctify.")
  has("echo_of_light", false, "starts with Regen " .. P.ECHO_START)
  eq(P.ECHO_PLUS[1], 0, "Echo of Light de base : la valeur seule")
  has("shadow_covenant", false, "Shadow: 1st free, then Masochism " .. P.COVENANT_HP[1] .. ".")
  has("shadow_covenant", false, ("costs HP: %d HP per mana, +%d per Shadow card played this turn"):format(P.COVENANT_HP[1], P.COVENANT_STEP))
  has("prayer_of_mending", false, "Divine Star +" .. P.MENDING_UP[1] .. ".")
  has("prayer_of_mending", false, "restored, +" .. P.MENDING_UP[1] .. ", to a random awake enemy")
  has("misery", false, "Contagion +" .. P.MISERY_UP[1] .. ".")
  has("misery", false, "every other awake enemy, +" .. P.MISERY_UP[1] .. ".")
  has("echo_of_light", false, "Deal the Regen heal to all awake enemies")
  eq(P.REFLECT_PCT[1], 1 / 3); has("reflective_shield", false, "Reflect a third.")
  has("inner_focus", false, ("Empower %d%%"):format(math.floor((P.FOCUS_SCALE[1] - 1) * 100 + 0.5)))
  has("inner_focus", false, ("its values +%d%%"):format(math.floor((P.FOCUS_SCALE[1] - 1) * 100 + 0.5)))
  has("voidform", false, "Madness " .. P.VOID_BONUS[1])
  -- paliers 1 à 3 : chaque nombre de la carte et de l'à-côté est celui de la table du palier
  local REFLECT = { "half", "three fifths", "two thirds" }
  for n = 1, 3 do
    local i = n + 1
    has("echo_of_light", n, "Sanctify +" .. P.ECHO_PLUS[i])
    has("echo_of_light", n, "Deal the Regen heal +" .. P.ECHO_PLUS[i] .. " to all awake enemies")
    has("shadow_covenant", n, "Shadow: " .. (P.COVENANT_FREE[i] == 1 and "1st" or P.COVENANT_FREE[i]) .. " free, then Masochism " .. P.COVENANT_HP[i] .. ".")
    has("shadow_covenant", n, ("costs HP: %d HP per mana, +%d per Shadow card played this turn"):format(P.COVENANT_HP[i], P.COVENANT_STEP))
    has("reflective_shield", n, "Reflect " .. REFLECT[n] .. ".")
    has("inner_focus", n, ("Empower %d%%"):format(math.floor((P.FOCUS_SCALE[i] - 1) * 100 + 0.5)))
    has("inner_focus", n, ("its values +%d%%"):format(math.floor((P.FOCUS_SCALE[i] - 1) * 100 + 0.5)))
    has("voidform", n, (P.VOID_FLAT[i] > 0 and ("+" .. P.VOID_FLAT[i] .. ", ") or "") .. "Madness " .. P.VOID_BONUS[i] .. ".")
    has("voidform", n, "+" .. P.VOID_BONUS[i] .. " damage per Insanity. Surge cards can't be played.")
    has("prayer_of_mending", n, "Divine Star +" .. P.MENDING_UP[i])
    has("prayer_of_mending", n, "restored, +" .. P.MENDING_UP[i] .. ", to a random awake enemy")
    has("misery", n, "Contagion +" .. P.MISERY_UP[i])
    has("misery", n, "every other awake enemy, +" .. P.MISERY_UP[i] .. ".")
  end
  eq(P.REFLECT_PCT[2], 1 / 2); eq(P.REFLECT_PCT[3], 3 / 5); eq(P.REFLECT_PCT[4], 2 / 3)
end)

test("socle : une épique posée dans le deck de départ est en jeu (c.epic), dans aucune pile", function()
  for _, id in ipairs(P.EPICS) do
    local deck = deckOf({ "smite", "smite", "smite", "inner_fire", "inner_fire", "pw_shield", "sw_pain" })
    deck[#deck + 1] = { id = id, up = true }
    local c = Combat.new({ seed = 3, class = "priest", hp = 40, deck = deck, encounter = { "tp_dummy" } })
    local got, up = P.epicOf(c)
    eq(got, id); eq(up, 1)
    for _, pile in ipairs({ c.hand, c.draw, c.discard, c.exhaust }) do
      for _, inst in ipairs(pile) do assert(inst.id ~= id, id .. " : dans aucune pile") end
    end
    assert(Save.isPlain(c), id .. " : combat sauvegardable")
  end
  local c = Combat.new({ seed = 3, class = "priest", hp = 40, deck = deckOf({ "smite", "smite" }), encounter = { "tp_dummy" } })
  eq(P.epicOf(c), nil, "sans épique")
end)

---------------------------------------------------------------------------
-- Prayer of Mending
---------------------------------------------------------------------------
local M = P.MENDING_UP
test("Prayer of Mending : chaque soin inflige les PV rendus + N à un ennemi vivant au hasard", function()
  local c = setup({ "flash_heal", "flash_heal" }, { hp = 50 })
  epic(c, "prayer_of_mending")
  play(c, "flash_heal")
  eq(c.player.hp, 57); eq(c.enemies[1].hp, 100 - 7 - M[1], "7 rendus + N")
  play(c, "flash_heal")
  eq(c.player.hp, 60); eq(c.enemies[1].hp, 100 - 7 - 3 - 2 * M[1], "3 rendus seulement (plein)")
  Combat.heal(c, c.player, 5)
  eq(c.enemies[1].hp, 100 - 7 - 3 - 2 * M[1], "à pleine vie : rien")
end)

test("Prayer of Mending : un dormeur (Asleep) n'est jamais tiré ; tous endormis : rien", function()
  local c = setup({ "flash_heal", "flash_heal" }, { hp = 40, encounter = { "tp_dummy", "tp_dummy" } })
  epic(c, "prayer_of_mending")
  c.enemies[1].st.asleep = 2
  play(c, "flash_heal")
  eq(c.enemies[1].hp, 100, "le dormeur n'est pas touché"); eq(c.enemies[1].st.asleep, 2)
  eq(c.enemies[2].hp, 100 - 7 - M[1])
  c.enemies[2].st.asleep = 2
  play(c, "flash_heal")
  eq(c.enemies[1].hp, 100); eq(c.enemies[2].hp, 100 - 7 - M[1], "tous endormis : aucun coup")
end)

test("Prayer of Mending amélioré : + N du palier, seulement si un PV est rendu", function()
  local c = setup({ "flash_heal" }, { hp = 50 })
  epic(c, "prayer_of_mending", true)
  play(c, "flash_heal")
  eq(c.enemies[1].hp, 100 - 7 - M[2], "7 + N")
  c.player.hp = c.player.maxHp
  Combat.heal(c, c.player, 4)
  eq(c.enemies[1].hp, 100 - 7 - M[2], "amélioré à pleine vie : rien")
end)

test("Prayer of Mending : toutes sources (tic de Regen, Atonement), coup sans carte (Sundered, pas Shadowform)", function()
  local c = setup({ "solace" }, { hp = 40 })
  epic(c, "prayer_of_mending")
  power(c, "shadowform")
  c.player.st.atonement = 2
  play(c, "solace", 1)
  -- Solace 4 (holy, pas de bonus) + Atonement 2 rendus → 2 + N dégâts sans carte
  eq(c.enemies[1].hp, 100 - 4 - 2 - M[1])
  Combat.applyStatus(c, c.enemies[1], "armor_broken", 2)
  Combat.applyStatus(c, c.player, "regen", 4)
  local before = c.enemies[1].hp
  Combat.endTurn(c)
  -- tic de Regen 4 : 4 rendus + N → (4 + N) × 1,25, arrondi bas
  eq(before - c.enemies[1].hp, math.floor((4 + M[1]) * 1.25), "tic de Regen, Sundered")
end)

test("Prayer of Mending : la cible tuée, le soin suivant en tire une autre ; dernière cible tuée = victoire", function()
  local c = setup({ "flash_heal", "flash_heal" }, { hp = 30, encounter = { "tp_dummy", "tp_dummy" } })
  epic(c, "prayer_of_mending")
  c.enemies[1].hp = 1
  c.enemies[2].hp = 5
  play(c, "flash_heal")
  local dead = (c.enemies[1].dead and 1 or 0) + (c.enemies[2].dead and 1 or 0)
  eq(dead, 1, "une cible tuée")
  play(c, "flash_heal")
  eq(c.result, "won", "le second soin vise l'ennemi restant")
end)

---------------------------------------------------------------------------
-- Misery
---------------------------------------------------------------------------
local THREE = { "tp_dummy", "tp_dummy", "tp_dummy" }

local MU = P.MISERY_UP
test("Misery : le DoT posé sur une cible va aussi, + N, à chaque autre ennemi vivant et éveillé", function()
  local c = setup({ "sw_pain" }, { encounter = THREE })
  epic(c, "misery")
  c.enemies[3].dead = true
  play(c, "sw_pain", 1)
  eq(c.enemies[1].st.pain, 5); eq(c.enemies[2].st.pain, 5 + MU[1]); eq(c.enemies[3].st.pain, nil, "mort : rien")
  local u = setup({ "sw_pain" }, { encounter = THREE })
  epic(u, "misery", true)
  play(u, "sw_pain", 2)
  eq(u.enemies[2].st.pain, 5); eq(u.enemies[1].st.pain, 5 + MU[2]); eq(u.enemies[3].st.pain, 5 + MU[2])
  local s = setup({ "sw_pain" }, { encounter = THREE })
  epic(s, "misery")
  s.enemies[3].st.asleep = 2
  play(s, "sw_pain", 1)
  eq(s.enemies[2].st.pain, 5 + MU[1]); eq(s.enemies[3].st.pain, nil, "dormeur : rien"); eq(s.enemies[3].st.asleep, 2)
end)

test("Misery : valeur finale copiée (Shadowform compris), sans repasser par le crochet apply ni boucler", function()
  local c = setup({ "vampiric_touch" }, { encounter = THREE })
  epic(c, "misery")
  power(c, "shadowform")
  play(c, "vampiric_touch", 1)
  eq(c.enemies[1].st.pain, 6, "3 + 3"); eq(c.enemies[2].st.pain, 6 + MU[1], "copie de 6 (+ N), pas 9")
  eq(c.enemies[3].st.pain, 6 + MU[1])
end)

test("Misery : « to all » (Mind Sear) ne copie rien ; le DoT sur soi (Shadow Mend) non plus", function()
  local c = setup({ "mind_sear", "shadow_mend" }, { encounter = THREE })
  epic(c, "misery")
  play(c, "mind_sear")
  for i = 1, 3 do eq(c.enemies[i].st.pain, 5, "Mind Sear " .. i) end
  play(c, "shadow_mend")
  for i = 1, 3 do eq(c.enemies[i].st.pain, 5, "Shadow Mend " .. i) end
  eq(c.player.st.pain, 2)
end)

test("Misery : Surge de Devouring Plague, DoT de Holy Fire incantée, DoT hors carte non copié", function()
  local c = setup({ "devouring_plague", "holy_fire" }, { encounter = THREE })
  epic(c, "misery")
  c.player.res = 3
  play(c, "devouring_plague", 1)
  eq(c.enemies[1].st.pain, 6); eq(c.enemies[2].st.pain, 6 + MU[1]); eq(c.enemies[3].st.pain, 6 + MU[1])
  play(c, "holy_fire", 2)
  -- les DoT tiquent (baisse de 1), puis Holy Fire se résout : DoT 3 sur la cible, 3 + N sur les autres
  Combat.endTurn(c)
  eq(c.enemies[2].st.pain, 5 + MU[1] + 3); eq(c.enemies[1].st.pain, 5 + 3 + MU[1])
  eq(c.enemies[3].st.pain, 5 + MU[1] + 3 + MU[1])
  local e2 = c.enemies[2].st.pain
  Combat.applyStatus(c, c.enemies[1], "pain", 4)
  eq(c.enemies[2].st.pain, e2, "pas une carte : pas de copie")
end)

test("Misery : boss seul = un deck de DoT ordinaire", function()
  local c = setup({ "sw_pain" })
  epic(c, "misery")
  play(c, "sw_pain", 1)
  eq(c.enemies[1].st.pain, 5)
end)

---------------------------------------------------------------------------
-- Echo of Light
---------------------------------------------------------------------------
local EP = P.ECHO_PLUS

test("Echo of Light : Regen de départ ; le tic ne soigne plus, il frappe chaque ennemi vivant (+ N), puis baisse de 1", function()
  local c = setup({ "renew" }, { hp = 40, encounter = { "tp_dummy", "tp_dummy" } })
  epic(c, "echo_of_light")
  eq(c.player.st.regen, P.ECHO_START, "Regen de départ")
  play(c, "renew")
  local r = c.player.st.regen
  eq(r, P.ECHO_START + 3, "Renew s'ajoute")
  Combat.endTurn(c)
  eq(c.player.hp, 40, "aucun soin"); eq(c.enemies[1].hp, 100 - r - EP[1]); eq(c.enemies[2].hp, 100 - r - EP[1])
  eq(c.player.st.regen, r - 1)
  local u = setup({ "renew" }, { hp = 40, encounter = { "tp_dummy", "tp_dummy" } })
  epic(u, "echo_of_light", true)
  play(u, "renew")
  Combat.endTurn(u)
  eq(u.enemies[1].hp, 100 - r - EP[2], "amélioré")
  assert(EP[2] > EP[1], "l'amélioration frappe plus fort")
end)

test("Echo of Light : la Regen de départ frappe dès le premier tour (combat réel)", function()
  local deck = deckOf({ "smite", "smite", "smite", "smite", "smite", "smite", "smite" })
  deck[#deck + 1] = { id = "echo_of_light", up = false }
  local c = Combat.new({ seed = 3, class = "priest", hp = 30, maxHp = 36, deck = deck, encounter = { "tp_dummy", "tp_dummy" } })
  eq(c.enemies[1].hp, 100 - P.ECHO_START - EP[1], "tic du premier tour"); eq(c.enemies[2].hp, 100 - P.ECHO_START - EP[1])
  eq(c.player.hp, 30, "aucun soin"); eq(c.player.st.regen, P.ECHO_START - 1)
end)

test("Echo of Light : les autres soins soignent ; Sundered s'applique ; Spirit of Redemption frappe", function()
  local c = setup({ "flash_heal" }, { hp = 30 })
  epic(c, "echo_of_light")
  play(c, "flash_heal")
  eq(c.player.hp, 37, "Flash Heal soigne")
  Combat.applyStatus(c, c.enemies[1], "armor_broken", 3)
  c.player.st.regen = 4
  Combat.endTurn(c)
  eq(c.enemies[1].hp, 100 - math.floor((4 + EP[1]) * 1.25), "(4 + N) × 1,25")
  -- Spirit of Redemption : Regen 6 au Last Breath, qui frappe au tic
  local s = setup({ "smite" }, { hp = 5, encounter = { "tp_hitter" } })
  epic(s, "echo_of_light")
  s.player.st.regen = nil
  power(s, "spirit_of_redemption")
  Combat.endTurn(s)
  eq(s.player.hp, 1, "sauvé, puis aucun soin"); eq(s.enemies[1].hp, 100 - 6 - EP[1], "Regen 6 frappe")
end)

test("Echo of Light : le tic épargne les dormeurs (Asleep)", function()
  local c = setup({ "smite" }, { hp = 40, encounter = { "tp_dummy", "tp_dummy" } })
  epic(c, "echo_of_light")
  c.enemies[1].st.asleep = 3
  local r = c.player.st.regen
  Combat.endTurn(c)
  eq(c.enemies[1].hp, 100, "le dormeur n'est pas touché"); eq(c.enemies[2].hp, 100 - r - EP[1])
end)

test("Echo of Light : un tic qui tue le dernier ennemi gagne le combat", function()
  local c = setup({ "smite" })
  epic(c, "echo_of_light")
  c.enemies[1].hp = 2
  c.player.st.regen = 3
  Combat.endTurn(c)
  eq(c.result, "won")
end)

---------------------------------------------------------------------------
-- Shadow Covenant
---------------------------------------------------------------------------
local CH, CS = P.COVENANT_HP, P.COVENANT_STEP

test("Shadow Covenant : la première carte Shadow du tour est gratuite, les suivantes en mana tant qu'il suffit", function()
  local c = setup({ "mind_blast", "mind_flay", "smite", "sw_pain" }, { hp = 50 })
  epic(c, "shadow_covenant")
  local i = hi(c, "mind_blast")
  eq(Combat.cost(c, c.hand[i]), 0); eq(Combat.payHpOf(c, Card.def(c.hand[i]), c.hand[i]), 0)
  play(c, "mind_blast", 1)
  eq(c.player.mana, 3, "gratuite"); eq(c.player.hp, 50)
  play(c, "mind_flay", 1)
  eq(c.player.mana, 2, "en mana"); eq(c.player.hp, 50)
  play(c, "smite", 1)
  eq(c.player.mana, 1, "Smite : 1 mana")
  play(c, "sw_pain", 1)
  eq(c.player.mana, 0, "en mana tant qu'il suffit"); eq(c.player.hp, 50)
  Combat.endTurn(c)
  c.hand[#c.hand + 1] = Card.new("sw_pain", false, 776)
  play(c, "sw_pain", 1)
  eq(c.player.mana, 3, "nouveau tour : de nouveau gratuite")
end)

test("Shadow Covenant : sans assez de mana, N PV par mana + 1 par carte Shadow déjà jouée ; coût 0 inchangé", function()
  local c = setup({ "mind_blast", "mind_flay", "sw_pain", "devouring_plague" }, { hp = 50 })
  epic(c, "shadow_covenant")
  play(c, "mind_blast", 1)
  c.player.mana = 0
  local i = hi(c, "mind_flay")
  eq(Combat.cost(c, c.hand[i]), 0); eq(Combat.payHpOf(c, Card.def(c.hand[i]), c.hand[i]), CH[1] + CS, "deuxième")
  play(c, "mind_flay", 1)
  eq(c.player.hp, 50 - CH[1] - CS)
  play(c, "sw_pain", 1)
  eq(c.player.hp, 50 - 2 * CH[1] - 3 * CS, "troisième : + 2 N")
  c.player.res = 2
  local hp = c.player.hp
  play(c, "devouring_plague", 1)
  eq(c.player.hp, hp, "coût 0 : aucun PV")
end)

test("Shadow Covenant : le paiement ignore l'Absorb, compte comme une perte de PV, jamais mortel", function()
  local c = setup({ "mind_blast", "mind_flay", "mind_flay" }, { hp = CH[1] + CS + 1 })
  epic(c, "shadow_covenant")
  play(c, "mind_blast", 1)
  c.player.mana = 0
  c.player.block = 10
  play(c, "mind_flay", 1)
  eq(c.player.hp, 1); eq(c.player.block, 10)
  local ok, why = Combat.canPlay(c, hi(c, "mind_flay"))
  assert(not ok); eq(why, "hp", "ferait tomber à 0")
end)

test("Shadow Covenant amélioré : les deux premières cartes Shadow du tour ne coûtent rien", function()
  local c = setup({ "mind_blast", "mind_flay", "sw_pain" }, { hp = 50 })
  epic(c, "shadow_covenant", true)
  play(c, "mind_blast", 1)
  play(c, "mind_flay", 1)
  eq(c.player.hp, 50, "gratuites"); eq(c.player.mana, 3)
  play(c, "sw_pain", 1)
  eq(c.player.mana, 2, "la troisième en mana")
end)

test("Shadow Covenant : tour gratuit (Spirit of Redemption) = ni mana ni PV ; coût final lu (Psychic Scream+ à 0)", function()
  local c = setup({ "mind_blast", "mind_flay", "psychic_scream" }, { hp = 50 })
  epic(c, "shadow_covenant")
  play(c, "mind_blast", 1)
  c.player.mana = 0
  c.player.flags.freeTurnActive = true
  play(c, "mind_flay", 1)
  eq(c.player.hp, 50)
  c.player.flags.freeTurnActive = nil
  c.hand[hi(c, "psychic_scream")] = Card.new("psychic_scream", true, 778)
  play(c, "psychic_scream")
  eq(c.player.hp, 50, "coût 0 après amélioration : aucun PV")
end)

---------------------------------------------------------------------------
-- Reflective Shield
---------------------------------------------------------------------------
local function refl(n, up)
  return math.floor(n * P.REFLECT_PCT[up and 2 or 1] + 1e-9)
end

test("Reflective Shield : un coup qui entame l'Absorb renvoie une part de l'Absorb perdue à son auteur (amélioré : plus)", function()
  local c = setup({ "inner_fire" }, { encounter = { "tp_hitter" } })
  epic(c, "reflective_shield")
  play(c, "inner_fire")
  Combat.endTurn(c)
  eq(c.enemies[1].hp, 100 - refl(6), "6 absorbés"); eq(c.player.hp, 56)
  local u = setup({ "inner_fire" }, { encounter = { "tp_hitter" } })
  epic(u, "reflective_shield", true)
  play(u, "inner_fire")
  Combat.endTurn(u)
  eq(u.enemies[1].hp, 100 - refl(6, true), "amélioré")
  assert(refl(6, true) > refl(6), "l'amélioration renvoie plus")
end)

test("Reflective Shield : coup absorbé en entier ; sans Absorb rien ; coup par coup ; Pain Suppression", function()
  local c = setup({ "smite" }, { encounter = { "tp_hitter" } })
  epic(c, "reflective_shield")
  c.player.block = 30
  Combat.endTurn(c)
  eq(c.enemies[1].hp, 100 - refl(10), "10 absorbés en entier")
  local n = setup({ "smite" }, { encounter = { "tp_hitter" } })
  epic(n, "reflective_shield")
  Combat.endTurn(n)
  eq(n.enemies[1].hp, 100, "sans Absorb : rien")
  local t = setup({ "smite" }, { encounter = { "tp_twice" } })
  epic(t, "reflective_shield")
  t.player.block = 7
  Combat.endTurn(t)
  eq(t.enemies[1].hp, 100 - refl(5) - refl(2), "5 puis 2 absorbés, coup par coup")
  local h = setup({ "pain_suppression" }, { encounter = { "tp_hitter" } })
  epic(h, "reflective_shield")
  play(h, "pain_suppression")
  h.player.block = 30
  Combat.endTurn(h)
  eq(h.enemies[1].hp, 100 - refl(5), "coup divisé avant l'Absorb : 5 absorbés")
end)

test("Reflective Shield : le DoT n'est pas un coup ; un auteur qui n'attaque pas ne renvoie rien", function()
  local c = setup({ "smite" })
  epic(c, "reflective_shield")
  c.player.block = 10
  c.player.st.pain = 3
  Combat.endTurn(c)
  eq(c.enemies[1].hp, 100)
end)

---------------------------------------------------------------------------
-- Voidform
---------------------------------------------------------------------------
test("Voidform : les cartes à Surge sont injouables (raison Voidform)", function()
  local c = setup({ "devouring_plague", "void_eruption", "mind_blast" })
  epic(c, "voidform")
  c.player.res = 5
  local ok, why = Combat.canPlay(c, hi(c, "devouring_plague"))
  assert(not ok); eq(why, P.VOIDFORM_REASON)
  ok, why = Combat.canPlay(c, hi(c, "void_eruption"))
  assert(not ok); eq(why, P.VOIDFORM_REASON)
  assert(Combat.canPlay(c, hi(c, "mind_blast")))
  for _, a in ipairs(Combat.legalPlays(c)) do
    assert(c.hand[a[1]].id == "mind_blast", "seul Mind Blast est un coup légal")
  end
end)

test("Voidform : chaque coup Shadow + 1 par Insanity, lue au coup ; Holy et DoT rien (amélioré : + 2)", function()
  local c = setup({ "mind_blast", "smite" })
  epic(c, "voidform")
  c.player.res = 7
  play(c, "mind_blast", 1)
  eq(c.enemies[1].hp, 100 - 17, "10 + 7 (7 Insanity)")
  eq(c.player.res, 9, "+2 Insanity, sans plafond")
  play(c, "smite", 1)
  eq(c.enemies[1].hp, 83 - 8, "Holy : rien")
  c.enemies[1].st.pain = 5
  local before = c.enemies[1].hp
  Combat.endTurn(c)
  eq(before - c.enemies[1].hp, 5, "DoT : rien")
  local u = setup({ "mind_blast" })
  epic(u, "voidform", true)
  u.player.res = 7
  play(u, "mind_blast", 1)
  eq(u.enemies[1].hp, 100 - 24, "amélioré : 10 + 2 × 7")
end)

---------------------------------------------------------------------------
-- Inner Focus
---------------------------------------------------------------------------
local FS = P.FOCUS_SCALE
local function sc(v, up) return math.ceil(v * FS[up and 2 or 1] - 1e-9) end

test("Inner Focus : la première carte du tour part en Cast et se résout au tour suivant, valeurs multipliées", function()
  local c = setup({ "smite", "smite" })
  epic(c, "inner_focus")
  play(c, "smite", 1)
  eq(c.enemies[1].hp, 100, "incantée"); eq(c.player.cast.card.id, "smite"); eq(c.player.mana, 2)
  play(c, "smite", 1)
  eq(c.enemies[1].hp, 92, "la deuxième est normale")
  Combat.endTurn(c)
  eq(c.enemies[1].hp, 92 - sc(8), "8 × facteur")
  eq(c.player.cast, nil)
  local u = setup({ "smite" })
  epic(u, "inner_focus", true)
  play(u, "smite", 1)
  Combat.endTurn(u)
  eq(u.enemies[1].hp, 100 - sc(8, true), "amélioré")
end)

test("Inner Focus : une carte déjà Cast reçoit le bonus (DoT arrondi au supérieur), plus d'autre Cast ce tour", function()
  local c = setup({ "holy_fire", "halo" })
  epic(c, "inner_focus")
  play(c, "holy_fire", 1)
  c.player.mana = 5
  local ok, why = Combat.canPlay(c, hi(c, "halo"))
  assert(not ok); eq(why, "casting")
  Combat.endTurn(c)
  eq(c.enemies[1].hp, 100 - sc(24)); eq(c.enemies[1].st.pain, sc(3), "DoT 3 × facteur, au supérieur")
end)

test("Inner Focus : Absorb incantée gagnée au tour suivant (protège ce tour-là) ; Regen et soin aussi", function()
  local c = setup({ "inner_fire", "smite" }, { encounter = { "tp_hitter" } })
  epic(c, "inner_focus")
  play(c, "inner_fire")
  eq(c.player.block, 0, "rien ce tour")
  Combat.endTurn(c)
  eq(c.player.hp, 50, "le coup passe en entier")
  eq(c.player.block, sc(6), "Absorb × facteur au début du tour suivant")
  local h = setup({ "halo" }, { hp = 40, encounter = { "tp_dummy", "tp_dummy" } })
  epic(h, "inner_focus")
  play(h, "halo")
  Combat.endTurn(h)
  eq(h.enemies[1].hp, 100 - sc(22)); eq(h.enemies[2].hp, 100 - sc(22), "22 × facteur à tous")
  eq(h.player.st.regen, sc(3), "Regen 3 × facteur")
end)

test("Inner Focus : un Power ne compte pas, la carte suivante est la première ; Penance : Absorb par coup aussi", function()
  local c = setup({ "shadowform", "penance" })
  epic(c, "inner_focus")
  play(c, "shadowform")
  eq(c.player.cast, nil)
  c.player.st.atonement = 3
  play(c, "penance", 1)
  eq(c.player.cast.card.id, "penance")
  Combat.endTurn(c)
  eq(c.enemies[1].hp, 100 - 3 * sc(5), "5 × facteur par coup")
  eq(c.player.block, 3 * sc(2), "2 × facteur Absorb par coup")
end)

test("Inner Focus : incantation coupée = carte perdue ; le tour suivant a de nouveau sa première carte", function()
  local c = setup({ "smite" }, { encounter = { "tp_kicker" } })
  epic(c, "inner_focus")
  play(c, "smite", 1)
  Combat.endTurn(c)
  eq(c.player.cast, nil, "interrompue")
  eq(c.enemies[1].hp, 100)
  eq(c.discard[#c.discard].id, "smite")
  assert(P.focusReady(c), "nouvelle première carte")
  c.hand[#c.hand + 1] = Card.new("smite", false, 779)
  play(c, "smite", 1)
  eq(c.player.cast.card.id, "smite")
end)

---------------------------------------------------------------------------
-- Clone et bots
---------------------------------------------------------------------------
test("clone : l'état des épiques (c.cls) suit la copie sans toucher l'original", function()
  local c = setup({ "smite", "smite" })
  epic(c, "inner_focus")
  local k = Combat.clone(c)
  play(k, "smite", 1)
  assert(P.focusReady(c), "original intact")
  assert(not P.focusReady(k))
  assert(Save.isPlain(k))
end)

test("bots : note des épiques et conseils du deck piloté", function()
  local b = ns.Classes.priest.bot
  for _, id in ipairs(P.EPICS) do assert(b.byEpic[id], id) end
  local exp = { class = "priest", deck = deckOf({ "smite", "renew", "renew", "flash_heal" }) }
  assert(b.epic(exp, "prayer_of_mending") > b.epic(exp, "voidform"), "le deck soigne : Prayer of Mending")
  eq(ns.SimExpedition.epicRating(exp, "misery"), 7)
end)

---------------------------------------------------------------------------
-- Paliers +2 et +3 (15/11/2026, docs/ameliorations.md) : les crochets lisent Card.level(src)
---------------------------------------------------------------------------
test("paliers : chaque épique a ses paliers 2 et 3, tables { base, +1, +2, +3 } lues par Card.level", function()
  for _, id in ipairs(P.EPICS) do
    eq(Card.tiers(id), 3, id)
    eq(Card.defById(id, 3).name, ns.Cards[id].name .. "+3")
  end
  eq(P.tier(P.MENDING_UP, { up = 3 }), 5); eq(P.tier(P.MENDING_UP, { up = true }), 3, "true = palier 1")
  eq(P.tier(P.MENDING_UP, 2), 4); eq(P.tier(P.MENDING_UP, false), 2)
  for _, t in ipairs({ P.MENDING_UP, P.MISERY_UP, P.ECHO_PLUS, P.COVENANT_HP, P.COVENANT_FREE, P.REFLECT_PCT,
    P.VOID_BONUS, P.VOID_FLAT, P.FOCUS_SCALE }) do
    eq(#t, 4, "quatre paliers")
  end
end)

test("paliers : Prayer of Mending +3 (+5), Misery +2 (+4), Echo of Light +3 (+4)", function()
  local c = setup({ "flash_heal" }, { hp = 50 })
  epic(c, "prayer_of_mending", 3)
  play(c, "flash_heal")
  eq(c.enemies[1].hp, 100 - 7 - P.MENDING_UP[4], "7 rendus + 5")
  local m = setup({ "sw_pain" }, { encounter = THREE })
  epic(m, "misery", 2)
  play(m, "sw_pain", 1)
  eq(m.enemies[1].st.pain, 5); eq(m.enemies[2].st.pain, 5 + P.MISERY_UP[3]); eq(m.enemies[3].st.pain, 5 + P.MISERY_UP[3])
  local e = setup({ "smite" }, { hp = 40, encounter = { "tp_dummy", "tp_dummy" } })
  epic(e, "echo_of_light", 3)
  local r = e.player.st.regen
  Combat.endTurn(e)
  eq(e.enemies[1].hp, 100 - r - EP[4]); eq(e.enemies[2].hp, 100 - r - EP[4])
end)

test("paliers : Shadow Covenant +2 (trois cartes Shadow gratuites par tour), +3 (quatre)", function()
  local c = setup({ "mind_blast", "mind_flay", "sw_pain", "mind_blast" }, { hp = 50 })
  epic(c, "shadow_covenant", 2)
  c.player.mana = 0
  play(c, "mind_blast", 1); play(c, "mind_flay", 1); play(c, "sw_pain", 1)
  eq(c.player.hp, 50, "trois gratuites")
  play(c, "mind_blast", 1)
  eq(c.player.hp, 50 - CH[3] - 3 * CS, "la quatrième paie (trois cartes Shadow déjà jouées)")
  local u = setup({ "mind_blast", "mind_flay", "sw_pain", "mind_blast" }, { hp = 50 })
  epic(u, "shadow_covenant", 3)
  u.player.mana = 0
  play(u, "mind_blast", 1); play(u, "mind_flay", 1); play(u, "sw_pain", 1); play(u, "mind_blast", 1)
  eq(u.player.hp, 50, "quatre gratuites"); eq(u.player.mana, 0)
end)


test("paliers : Reflective Shield +2 (trois cinquièmes), +3 (deux tiers)", function()
  for n = 2, 3 do
    local c = setup({ "inner_fire", "inner_fire" }, { encounter = { "tp_hitter" } })
    epic(c, "reflective_shield", n)
    play(c, "inner_fire"); play(c, "inner_fire")
    Combat.endTurn(c)
    eq(c.enemies[1].hp, 100 - math.floor(10 * P.REFLECT_PCT[n + 1] + 1e-9), "10 absorbés, palier " .. n)
  end
end)

test("paliers : Voidform +2 / +3 (dégâts fixes en plus par coup Shadow), Holy rien", function()
  for n = 2, 3 do
    local c = setup({ "mind_blast", "smite" })
    epic(c, "voidform", n)
    c.player.res = 7
    play(c, "mind_blast", 1)
    eq(c.enemies[1].hp, 100 - (10 + 2 * 7 + P.VOID_FLAT[n + 1]), "palier " .. n)
    play(c, "smite", 1)
    eq(c.enemies[1].hp, 100 - (10 + 2 * 7 + P.VOID_FLAT[n + 1]) - 8, "Holy : rien")
  end
end)

test("paliers : Inner Focus +2 (× 2,25), +3 (× 2,5), arrondi au supérieur", function()
  for n = 2, 3 do
    local c = setup({ "smite" })
    epic(c, "inner_focus", n)
    play(c, "smite", 1)
    Combat.endTurn(c)
    eq(c.enemies[1].hp, 100 - math.ceil(8 * FS[n + 1] - 1e-9), "palier " .. n)
  end
  eq(FS[3], 2.25); eq(FS[4], 2.5)
end)

for _, id in ipairs({ "tp_dummy", "tp_hitter", "tp_twice", "tp_kicker" }) do E[id] = nil end

print(("%d réussis, %d échoués"):format(passed, failed))
if failed == 0 then print("ALL PASS") else os.exit(1) end
