-- Tests des règles du Warlock (docs/classes/warlock.md) : Soul Shards (gain par PV payés, reste, plafond), bonus
-- de DoT, Malefic, Siphon Life (sort de classe : Combat.castSpell), Soul Link, démons, cartes et bibelots clés.
-- Usage : lua5.1 Sim/tests_warlock.lua   (ou luajit) — doit finir par ALL PASS.
local root = (arg and arg[0] or ""):match("^(.*)/Sim/[^/]*$") or "."
if jit and jit.opt then pcall(jit.opt.start, "maxtrace=65535", "maxmcode=262144") end
local ns = dofile(root .. "/Sim/load.lua")(root)
local Combat, Card, WL = ns.Combat, ns.Card, ns.Warlock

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

ns.Enemies.wl_dummy = { name = "Mannequin", hp = 200,
  moves = { idle = { name = "Rien", intent = "buff", actions = {} } }, pattern = { "idle" } }
ns.Enemies.wl_small = { name = "Petit", hp = 5,
  moves = { idle = { name = "Rien", intent = "buff", actions = {} } }, pattern = { "idle" } }

local function deckOf(list)
  local d = {}
  for i, id in ipairs(list) do
    if type(id) == "table" then d[i] = { id = id[1], up = id[2] } else d[i] = { id = id, up = false } end
  end
  return d
end

-- Combat de test : main imposée (le reste en pioche), mana 9 sauf opts.mana ; sans bibelot (Orb : opts.relics).
local FILL = { "shadow_bolt", "shadow_bolt", "shadow_bolt", "shadow_bolt", "shadow_bolt", "shadow_bolt" }
local function setup(hand, opts)
  opts = opts or {}
  local list = {}
  for _, id in ipairs(hand) do list[#list + 1] = id end
  for _, id in ipairs(opts.extra or FILL) do list[#list + 1] = id end
  local c = Combat.new({ seed = 7, class = "warlock", hp = opts.hp or 60, maxHp = opts.maxHp or 70, deck = deckOf(list),
    encounter = opts.encounter or { "wl_dummy" }, relics = opts.relics, stats = true, zone = opts.zone })
  local all = {}
  for _, x in ipairs(c.hand) do all[#all + 1] = x end
  for _, x in ipairs(c.draw) do all[#all + 1] = x end
  c.hand, c.draw = {}, {}
  local byId = {}
  for _, x in ipairs(all) do byId[x.id] = byId[x.id] or {}; table.insert(byId[x.id], x) end
  for _, id in ipairs(hand) do
    local key = type(id) == "table" and id[1] or id
    c.hand[#c.hand + 1] = assert(table.remove(byId[key] or {}), "carte absente : " .. key)
  end
  for _, l in pairs(byId) do for _, x in ipairs(l) do c.draw[#c.draw + 1] = x end end
  c.player.mana = opts.mana or 9
  return c
end

local function idx(c, id)
  for i, x in ipairs(c.hand) do if x.id == id then return i end end
  error("pas en main : " .. id)
end
local function play(c, id, t, o)
  local ok, why = Combat.play(c, idx(c, id), t, o)
  assert(ok, "jeu refusé : " .. id .. " (" .. tostring(why) .. ")")
end
local function give(c, id, up)
  local inst = Card.new(id, up, c.nextUid)
  c.nextUid = c.nextUid + 1
  c.hand[#c.hand + 1] = inst
  Combat.listenCard(c, id)
  return inst
end
local function power(c, id, up)
  local inst = Card.new(id, up, c.nextUid)
  c.nextUid = c.nextUid + 1
  c.player.powers[#c.player.powers + 1] = inst
  Combat.listenCard(c, id)
  return inst
end
local function cast(c, t)
  local ok, why = Combat.castSpell(c, t)
  assert(ok, "Siphon Life refusée (" .. tostring(why) .. ")")
end
local function logOf(c, t)
  local out = {}
  for _, ev in ipairs(c.events) do if ev.t == t then out[#out + 1] = ev end end
  return out
end
local function inPile(c, uid)
  for _, pile in ipairs({ c.hand, c.draw, c.discard, c.exhaust }) do
    for _, x in ipairs(pile) do if x.uid == uid then return true end end
  end
  return false
end

-- Sort de classe ------------------------------------------------------------------------------------------

test("Siphon Life : sort de classe hors de toute pile, main de 5 comme les autres classes", function()
  local deck = {}
  for i = 1, 12 do deck[i] = { id = "shadow_bolt", up = false } end
  local c = Combat.new({ seed = 3, class = "warlock", hp = 70, deck = deck, encounter = { "wl_dummy" } })
  assert(c.spell and c.spell.id == "siphon_life", "sort de classe posé")
  eq(#c.hand, Combat.DRAW_PER_TURN, "main de départ")
  assert(not inPile(c, c.spell.uid), "jamais dans une pile")
  eq(c.player.res, 0, "0 Soul Shard au départ")
  -- les autres classes n'en ont pas
  local p = Combat.new({ seed = 3, class = "priest", hp = 50, deck = deck, encounter = { "wl_dummy" } })
  eq(p.spell, nil)
  -- jamais proposé, jamais dans la grille des niveaux
  for _, id in ipairs(ns.Card.pool("warlock", true)) do assert(id ~= "siphon_life", "récompenses") end
  for _, id in ipairs(ns.Meta.classContent("warlock")) do assert(id ~= "siphon_life", "contenu de classe") end
  eq(Card.tiers("siphon_life"), 0, "pas d'amélioration")
end)

test("Siphon Life : ne compte pas dans la main (HAND_MAX inchangé, pioche jusqu'à 10 cartes)", function()
  local c = setup({})
  for i = 1, 6 do c.draw[#c.draw + 1] = Card.new("shadow_bolt", false, 900 + i) end
  Combat.drawCards(c, 20)
  eq(#c.hand, Combat.HAND_MAX, "10 cartes piochées")
  c.player.res = 2
  local ok = Combat.castSpell(c)
  assert(ok, "lançable main pleine")
end)

test("Siphon Life : rejouable dans le tour, injouable à 0 Soul Shard, jouable à PV pleins", function()
  local c = setup({ "corruption", "corruption" }, { hp = 50 })
  c.enemies[1].st.pain = 30
  local ok, why = Combat.canCastSpell(c)
  eq(ok, false); eq(why, "resource", "0 Soul Shard")
  play(c, "corruption", 1)
  eq(c.player.res, 1)
  local m0 = c.player.mana
  cast(c)
  eq(c.player.res, 0, "Soul Shards dépensés")
  eq(c.player.mana, m0 - 1, "1 mana")
  eq(c.player.hp, 47 + 5, "5 PV par Soul Shard")
  eq(Combat.canCastSpell(c), false, "plus de Soul Shard")
  play(c, "corruption", 1)
  cast(c)
  eq(c.player.hp, 52 - 3 + 5, "rejouée dans le même tour")
  eq(c.player.mana, m0 - 2)
  -- PV pleins : jouable, soin perdu, Soul Shards dépensés
  local f = setup({}, { hp = 70 })
  f.enemies[1].st.pain = 10
  f.player.res = 2
  cast(f)
  eq(f.player.hp, 70); eq(f.player.res, 0)
  eq(logOf(f, "siphon")[1].possible, 10, "soin possible 10")
  -- sans mana
  local m = setup({}, { mana = 0 })
  m.player.res = 1
  eq(select(2, Combat.canCastSpell(m)), "mana")
end)

test("Siphon Life : pas une carte jouée (compteurs du tour, onCardPlayed, Curse of Tongues)", function()
  local seen = {}
  ns.Relics.zz_wlspy = { id = "zz_wlspy", name = "Spy", hooks = {
    onCardPlayed = function(c, src, inst) seen[#seen + 1] = "played:" .. inst.id end,
    onCardCommitted = function(c, src, inst) seen[#seen + 1] = "committed:" .. inst.id end,
    onClassSpell = function(c, src, inst, ctx) seen[#seen + 1] = "spell:" .. inst.id .. ":" .. ctx.healed end } }
  local c = setup({}, { relics = { "zz_wlspy" }, hp = 50 })
  c.enemies[1].st.pain = 8
  c.player.res = 2
  cast(c)
  eq(c.turn.played, 0, "aucune carte jouée")
  eq(table.concat(seen, ","), "spell:siphon_life:8")
  eq(c.stats.zone.classSpells, 1)
  eq(next(c.stats.played), nil, "statistique des cartes jouées")
  ns.Relics.zz_wlspy = nil
  -- Curse of Tongues en main (Duskwood) : la première carte du tour coûte 1 de plus ; Siphon Life non, et elle
  -- ne compte pas comme première carte
  local d = setup({ "shadow_bolt" }, { zone = "duskwood" })
  give(d, "curse_of_tongues")
  d.player.res = 1
  eq(Combat.spellCost(d), 1, "Siphon Life sans Curse of Tongues")
  eq(Combat.cost(d, d.hand[idx(d, "shadow_bolt")]), 2, "Shadow Bolt avec Curse of Tongues")
  cast(d)
  eq(Combat.cost(d, d.hand[idx(d, "shadow_bolt")]), 2, "toujours la première carte du tour")
end)

test("Siphon Life : cas limites (§ 1.3) — endormi, mort, Malefic, DoT 0, tour gratuit, pas un Cast, soin réduit", function()
  -- ennemi endormi : son DoT compte ; il n'est pas réveillé
  local c = setup({}, { encounter = { "wl_dummy", "wl_dummy" }, hp = 30 })
  c.enemies[1].st.pain, c.enemies[1].st.asleep = 6, 2
  c.enemies[2].st.pain = 4
  c.player.res = 3
  cast(c)
  eq(c.player.hp, 40, "DoT 6 + 4")
  eq(c.enemies[1].st.asleep, 2, "pas réveillé")
  eq(c.enemies[1].st.pain, 6, "DoT inchangé")
  eq(c.enemies[1].hp, 200, "aucun dégât")
  -- ennemi mort : 0 ; Malefic : la valeur, pas le double
  local m = setup({}, { encounter = { "wl_dummy", "wl_dummy" }, hp = 30 })
  m.enemies[1].st.pain = 9
  m.enemies[1].dead = true
  m.enemies[2].st.pain, m.enemies[2].st.malefic = 4, 2
  m.player.res = 5
  cast(m)
  eq(m.player.hp, 34, "mort compté 0, Malefic non doublé")
  -- DoT 0 : soin 0, Soul Shards dépensés
  local z = setup({}, { hp = 30 })
  z.player.res = 4
  cast(z)
  eq(z.player.hp, 30); eq(z.player.res, 0)
  eq(WL.siphonPreview(z), 0)
  -- tour gratuit : 0 mana, à chaque fois
  local f = setup({}, { mana = 0, hp = 30 })
  f.player.flags.freeTurnActive = true
  f.player.res = 1
  cast(f)
  eq(f.player.mana, 0)
  -- pas un Cast : rien d'incanté, rien à interrompre
  eq(f.player.cast, nil)
  -- Mortal Wound (Wetlands) : soin divisé par deux
  local w = setup({}, { zone = "wetlands", hp = 30 })
  w.enemies[1].st.pain = 20
  w.player.st.mortal_wound = 2
  w.player.res = 2
  local got = WL.siphonPreview(w)
  cast(w)
  eq(w.player.hp, 35, "10 divisé par deux"); eq(got, 5, "aperçu")
  -- fin du combat : les Soul Shards ne passent pas au combat suivant
  local n = setup({})
  eq(n.player.res, 0)
end)

test("Siphon Life : aperçus maintenant / après le prochain tic (Malefic, tic mortel)", function()
  local c = setup({}, { encounter = { "wl_dummy", "wl_small", "wl_dummy" }, hp = 20 })
  c.enemies[1].st.pain = 10                        -- tic 10, reste 9
  c.enemies[2].st.pain = 6                         -- tic mortel (5 PV) : 0
  c.enemies[3].st.pain, c.enemies[3].st.malefic = 8, 1 -- tic 16, reste 4
  c.player.res = 5
  local now, possible = WL.siphonPreview(c)
  eq(possible, 24); eq(now, 24)
  local after, possible2 = WL.siphonAfterTick(c)
  eq(possible2, 13); eq(after, 13)
  c.player.hp = 60
  eq((WL.siphonPreview(c)), 10, "PV max")
end)

test("Soul Link : laisse N Soul Shards, hors du plafond du soin ; pas de réencaissement", function()
  local c = setup({}, { hp = 10 })
  power(c, "soul_link")
  c.enemies[1].st.pain = 100
  c.player.res = 5
  cast(c)
  eq(c.player.res, 1, "1 Soul Shard laissé")
  eq(c.player.hp, 30, "4 dépensés : 20")
  cast(c)
  eq(c.player.res, 1, "le Soul Shard laissé reste")
  eq(c.player.hp, 30, "rien de réencaissé")
  local u = setup({}, { hp = 10 })
  power(u, "soul_link", true)
  u.enemies[1].st.pain = 100
  u.player.res = 5
  cast(u)
  eq(u.player.res, 2); eq(u.player.hp, 25)
end)

-- Soul Shards -------------------------------------------------------------------------------------------

test("Soul Shards : 1 par 3 PV payés, reste gardé (Pay 2 puis Pay 1 = 1)", function()
  local c = setup({})
  Combat.loseHp(c, 2, "pay")
  eq(c.player.res, 0); eq(c.cls.hpRest, 2)
  eq(WL.hpToNext(c), 1)
  Combat.loseHp(c, 1, "pay")
  eq(c.player.res, 1); eq(c.cls.hpRest, 0)
  Combat.loseHp(c, 7, "pay")
  eq(c.player.res, 3); eq(c.cls.hpRest, 1)
  -- PV perdus autrement : rien
  Combat.loseHp(c, 6, "curse")
  eq(c.player.res, 3)
  -- carte payante : Soul Shard gagné avant les effets
  local d = setup({ "dark_pact" })
  play(d, "dark_pact")
  eq(d.player.res, 2); eq(d.player.hp, 54); eq(d.stats.hpPaid, 6)
end)

test("Soul Shards : plafond 5, Soul Shard perdu journalisé et notifié ; Felcloth Bag 6", function()
  local lost = {}
  ns.Relics.zz_lostspy = { id = "zz_lostspy", name = "Spy", hooks = {
    onShardLost = function(c, src, n) lost[#lost + 1] = n end } }
  local c = setup({ "dark_pact" }, { relics = { "zz_lostspy" } })
  c.player.res = 4
  play(c, "dark_pact")
  eq(c.player.res, 5, "plafond")
  eq(#logOf(c, "shard_lost"), 1); eq(logOf(c, "shard_lost")[1].n, 1)
  eq(table.concat(lost, ","), "1")
  eq(c.stats.zone.warlock_shards_lost, 1)
  eq(c.player.hp, 54, "payé quand même")
  ns.Relics.zz_lostspy = nil
  local b = setup({ "dark_pact" }, { relics = { "felcloth_bag" } })
  b.player.res = 5
  play(b, "dark_pact")
  eq(b.player.res, 6, "Felcloth Bag")
end)

test("Soul Shards : la perte annulée (Libram of Resilience) ne donne rien", function()
  ns.Relics.zz_nolose = { id = "zz_nolose", name = "NoLose", hooks = { hpLoss = function() return 0 end } }
  local c = setup({ "corruption" }, { relics = { "zz_nolose" } })
  play(c, "corruption", 1)
  eq(c.player.res, 0, "rien de payé")
  eq(c.enemies[1].st.pain, 3, "DoT sans bonus")
  ns.Relics.zz_nolose = nil
end)

-- Bonus de DoT ------------------------------------------------------------------------------------------------

test("bonus de DoT : +1 par Soul Shard à la pose, le Soul Shard payé compte ; à tous ; fixé à la pose", function()
  local c = setup({ "corruption", "seed_of_corruption", "curse_of_exhaustion" }, { encounter = { "wl_dummy", "wl_dummy" } })
  play(c, "corruption", 1)
  eq(c.enemies[1].st.pain, 4, "DoT 3 + 1 (le Soul Shard payé)")
  play(c, "seed_of_corruption")
  eq(c.enemies[1].st.pain, 4 + 2 + 2); eq(c.enemies[2].st.pain, 4, "à tous : chacun son bonus")
  play(c, "curse_of_exhaustion", 2)
  eq(c.enemies[2].st.pain, 4 + 3 + 2, "carte sans paiement : bonus des Soul Shards détenus")
  eq(c.enemies[2].st.demoralized, 2, "Demoralized sans bonus")
  cast(c)
  eq(c.enemies[1].st.pain, 8, "dépenser ne retire rien")
end)

test("sans bonus : Orb of Soran'ruk, Summon Darkglare, Soul Swap, copie de carte", function()
  local c = setup({ "soul_swap" }, { relics = { "orb_of_soranruk" }, encounter = { "wl_dummy", "wl_dummy", "wl_dummy" } })
  eq(c.enemies[1].st.pain, 2, "Orb : DoT 2"); eq(c.enemies[3].st.pain, 2)
  c.player.res = 4
  c.enemies[1].st.pain = 10
  play(c, "soul_swap", 1)
  eq(c.enemies[2].st.pain, 12, "copie : DoT 10 tel quel"); eq(c.enemies[3].st.pain, 12)
  eq(c.enemies[1].st.pain, 10, "la cible garde le sien")
  local g = setup({})
  power(g, "summon_darkglare")
  g.player.res = 5
  Combat.endTurn(g)
  local e = g.enemies[1]
  -- DoT 3 posé à la fin du tour (sans bonus), puis tic au tour ennemi (3), reste 2
  eq(e.hp, 197); eq(e.st.pain, 2)
  -- copie d'une carte (ctx.copy) : sans bonus
  local k = setup({})
  k.player.res = 3
  Combat.copyCard(k, Card.new("corruption", false, 999), k.enemies[1])
  eq(k.enemies[1].st.pain, 3)
end)

-- Malefic -------------------------------------------------------------------------------------------------------

-- Tics successifs d'un DoT d : Malefic sur les deux premiers, puis sans (table du § 1.4).
local function ticks(d, n)
  local c = setup({})
  local e = c.enemies[1]
  e.hp, e.maxHp = 500, 500
  e.st.pain = d
  local out = {}
  for i = 1, n do
    if not e.st.pain then break end
    e.st.malefic = i <= 2 and 1 or nil
    out[#out + 1] = Combat.tickDot(c, e)
  end
  return table.concat(out, ","), 500 - e.hp
end

test("Malefic : table des tics (§ 1.4) — 20, 10, 3, 1", function()
  local s, dmg = ticks(20, 4)
  eq(s, "40,20,5,4"); eq(dmg, 69)
  eq((ticks(10, 4)), "20,10,2,1")
  eq((ticks(3, 4)), "6,2")
  eq((ticks(1, 4)), "2")
  -- sans Malefic : − 1
  local c = setup({})
  c.enemies[1].st.pain = 20
  eq(Combat.tickDot(c, c.enemies[1]), 20); eq(c.enemies[1].st.pain, 19)
end)

test("Malefic Grasp : Surge, Malefic 2 ⌛ couvre les deux tics suivants (rounds réels)", function()
  local c = setup({ "malefic_grasp" })
  local e = c.enemies[1]
  e.st.pain = 20
  eq(select(2, Combat.canPlay(c, idx(c, "malefic_grasp"))), "resource", "injouable à 0")
  c.player.res = 2
  play(c, "malefic_grasp", 1)
  eq(c.player.res, 0, "Surge"); eq(e.st.malefic, 2)
  Combat.endTurn(c)
  eq(e.hp, 160, "tic de 40"); eq(e.st.pain, 10)
  Combat.endTurn(c)
  eq(e.hp, 140, "tic de 20"); eq(e.st.pain, 5)
  eq(e.st.malefic or 0, 0, "fini")
  Combat.endTurn(c)
  eq(e.hp, 135); eq(e.st.pain, 4)
end)

test("Agony : le DoT ne baisse plus, sauf sous Malefic (la moitié l'emporte)", function()
  local c = setup({})
  power(c, "agony")
  local e = c.enemies[1]
  e.st.pain = 10
  eq(Combat.tickDot(c, e), 10); eq(e.st.pain, 10)
  e.st.malefic = 1
  eq(Combat.tickDot(c, e), 20); eq(e.st.pain, 5)
  e.st.malefic = nil
  eq(Combat.tickDot(c, e), 5); eq(e.st.pain, 5, "après Malefic, Agony garde ce qui reste")
end)

test("Conflagrate sous Malefic : tic doublé tout de suite, puis moitié ; Malefic ne baisse pas", function()
  local c = setup({ "conflagrate" })
  local e = c.enemies[1]
  e.st.pain, e.st.malefic = 10, 1
  play(c, "conflagrate", 1)
  eq(e.hp, 200 - 4 - 20); eq(e.st.pain, 5); eq(e.st.malefic, 1)
  eq(c.player.res, 1)
end)

test("Soul Rot : Malefic 1 ⌛ sur tous ; Soul Fire : 7 par Soul Shard dépensé", function()
  local c = setup({ "soul_rot", "soul_fire" }, { encounter = { "wl_dummy", "wl_dummy" } })
  c.player.res = 1
  play(c, "soul_rot")
  eq(c.enemies[1].st.malefic, 1); eq(c.enemies[2].st.malefic, 1)
  c.player.res = 3
  play(c, "soul_fire", 2)
  eq(c.enemies[2].hp, 200 - 21); eq(c.player.res, 0)
end)

-- Démons ----------------------------------------------------------------------------------------------------

test("démons : un seul à la fois, l'ancien part aux épuisées ; Imp à la fin du tour (2 + Soul Shards)", function()
  local c = setup({ "summon_imp", "summon_voidwalker" })
  play(c, "summon_imp")
  eq(WL.demon(c).id, "summon_imp")
  c.player.res = 3
  Combat.endTurn(c)
  eq(c.enemies[1].hp, 195, "Imp : 2 + 3")
  local c2 = setup({ "summon_imp", "summon_voidwalker" })
  play(c2, "summon_imp")
  play(c2, "summon_voidwalker")
  eq(#c2.player.powers, 1); eq(WL.demon(c2).id, "summon_voidwalker")
  eq(c2.exhaust[#c2.exhaust].id, "summon_imp", "remplacé : épuisé")
  eq(c2.player.res, 1, "Voidwalker : Pay 3 HP")
  Combat.endPlayerTurn(c2)
  eq(c2.player.block, 2 + 1, "Voidwalker : 2 + 1 Absorb")
end)

test("Hand of Gul'dan : le démon agit tout de suite ; sans démon, seulement les dégâts", function()
  local c = setup({ "hand_of_guldan" }, { encounter = { "wl_dummy", "wl_dummy" } })
  play(c, "hand_of_guldan")
  eq(c.enemies[1].hp, 195); eq(c.enemies[2].hp, 195)
  eq(#logOf(c, "demon_act"), 0)
  local d = setup({ "summon_infernal", "hand_of_guldan" }, { encounter = { "wl_dummy", "wl_dummy" } })
  play(d, "summon_infernal")
  play(d, "hand_of_guldan")
  eq(#logOf(d, "demon_act"), 1)
  eq(d.enemies[1].hp, 200 - 5 - 5, "5 à tous + Infernal 5 à tous")
end)

test("Felhunter et Felguard : la dernière cible ; Demonbolt et Spell Lock lisent le démon", function()
  local c = setup({ "summon_felhunter", "shadow_bolt", "demonbolt", "spell_lock" }, { encounter = { "wl_dummy", "wl_dummy" } })
  play(c, "summon_felhunter")
  play(c, "shadow_bolt", 2)
  c.player.res = 2
  play(c, "demonbolt", 2)
  eq(c.enemies[2].hp, 200 - 6 - (7 + 3), "Demonbolt : 1 de plus par Soul Shard avec un démon")
  local h0 = #c.hand
  play(c, "spell_lock", 2)
  eq(#c.hand, h0, "Spell Lock : draw 1 avec un démon")
  Combat.endPlayerTurn(c)
  eq(c.enemies[2].st.malefic, 1, "Felhunter : Malefic sur la dernière cible")
  eq(c.enemies[1].st.malefic, nil)
  local g = setup({ "summon_felguard", "shadow_bolt" }, { encounter = { "wl_dummy", "wl_dummy" } })
  play(g, "summon_felguard")
  play(g, "shadow_bolt", 1)
  Combat.endPlayerTurn(g)
  eq(g.enemies[1].hp, 200 - 6 - 2 * 2, "Felguard : 2 par Soul Shard (Pay 6 HP = 2)")
end)

-- Cartes et bibelots ---------------------------------------------------------------------------------------

test("Eradication, Soulstone, Healthstone, Infernal Stone, Felheart Horns, The Black Book", function()
  local c = setup({ "shadow_bolt", "shadow_bolt" }, { encounter = { "wl_dummy", "wl_dummy" } })
  power(c, "eradication")
  c.enemies[1].st.pain = 1
  play(c, "shadow_bolt", 1)
  play(c, "shadow_bolt", 2)
  eq(c.enemies[1].hp, 191); eq(c.enemies[2].hp, 194)
  -- Soulstone : Last Breath
  local s = setup({}, { hp = 5 })
  power(s, "soulstone")
  Combat.loseHp(s, 20, "test")
  eq(s.result, nil); eq(s.player.hp, 11)
  -- Healthstone : une fois, sous la moitié
  local h = setup({}, { hp = 40, relics = { "healthstone" } })
  Combat.loseHp(h, 10, "test")
  eq(h.player.hp, 38, "30 < 35 : +8")
  Combat.loseHp(h, 10, "test")
  eq(h.player.hp, 28, "une fois par combat")
  -- Infernal Stone : la première Siphon Life de chaque tour coûte 0
  local i = setup({}, { relics = { "infernal_stone" }, mana = 3 })
  i.player.res = 1
  eq(Combat.spellCost(i), 0)
  cast(i)
  eq(i.player.mana, 3)
  i.player.res = 1
  eq(Combat.spellCost(i), 1)
  cast(i)
  eq(i.player.mana, 2)
  Combat.endTurn(i)
  eq(Combat.spellCost(i), 0, "tour suivant")
  -- Felheart Horns : tous les ennemis ont du DoT
  local f = setup({}, { relics = { "felheart_horns" }, encounter = { "wl_dummy", "wl_dummy" } })
  f.enemies[1].st.pain = 1
  Combat.endPlayerTurn(f)
  eq(f.player.block, 0)
  local f2 = setup({}, { relics = { "felheart_horns" }, encounter = { "wl_dummy", "wl_dummy" } })
  f2.enemies[1].st.pain, f2.enemies[2].st.pain = 1, 1
  Combat.endPlayerTurn(f2)
  eq(f2.player.block, 4)
  -- The Black Book : chaque démon joué pioche 1
  local b = setup({ "summon_imp" }, { relics = { "black_book" } })
  play(b, "summon_imp")
  eq(#b.hand, 1)
end)

test("Life Tap, Shadowfury, Death Coil, Chaos Bolt (Cast payé au jeu)", function()
  local c = setup({ "life_tap", "chaos_bolt" }, { mana = 2 })
  play(c, "life_tap")
  eq(c.player.mana, 3); eq(c.player.res, 1)
  c.enemies[1].st.pain = 1
  play(c, "chaos_bolt", 1)
  eq(c.player.res, 3, "Cast : 6 PV payés au jeu, 2 Soul Shards")
  eq(c.player.hp, 51)
  local s = setup({ "shadowfury" }, { encounter = { "wl_dummy", "wl_dummy" } })
  play(s, "shadowfury")
  eq(s.enemies[2].st.stunned, 1); eq(s.enemies[2].hp, 196)
end)

test("même graine : deux combats Warlock joués par le bot heuristic donnent le même journal", function()
  local Bots = ns.Bots
  local function run()
    local deck = {}
    for _, id in ipairs(ns.Classes.warlock.deck) do deck[#deck + 1] = { id = id, up = false } end
    local c = Combat.new({ seed = 11, class = "warlock", hp = 70, deck = deck, encounter = { "wl_dummy", "wl_small" },
      relics = { "orb_of_soranruk" }, stats = true })
    local bot = Bots.new("heuristic", ns.Rng.stream(11, "bot"))
    local spells = 0
    for _ = 1, 200 do
      if c.result or c.round > 8 then break end
      local a = bot:act(c)
      if a[1] == "play" then
        if not Combat.play(c, a[2], a[3], a[4] == "nospend" and { spend = false } or nil) then Combat.endTurn(c) end
      elseif a[1] == "spell" then
        spells = spells + 1
        if not Combat.castSpell(c, a[2]) then Combat.endTurn(c) end
      elseif a[1] == "potion" then
        if not Combat.usePotion(c, a[2], a[3]) then Combat.endTurn(c) end
      else
        Combat.endTurn(c)
      end
    end
    return c.player.hp .. ":" .. c.enemies[1].hp .. ":" .. tostring(c.result) .. ":" .. c.round, spells
  end
  local a = run()
  eq(run(), a)
end)

print(("%d réussis, %d échoués"):format(passed, failed))
if failed == 0 then print("ALL PASS") else os.exit(1) end
