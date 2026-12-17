-- Tests de l'arbre de talents du Warlock (Data/Talents/warlock.lua ; docs/classes/warlock.md, § 7) : forme de
-- l'arbre, rangées ouvertes à 0 / 5 / 10 / 16 points, ordre du bot, un test par nœud et par rang, constante
-- SIPHON_PER_SHARD lue sur l'état du combat (module intact, texte de Siphon Life), simulation (tree=).
-- Modèle : Sim/tests_talents_druid.lua.
-- Usage : lua5.1 Sim/tests_talents_warlock.lua   (ou luajit) — doit finir par ALL PASS.
local root = (arg and arg[0] or ""):match("^(.*)/Sim/[^/]*$") or "."
if jit and jit.opt then pcall(jit.opt.start, "maxtrace=65535", "maxmcode=262144") end
local ns = dofile(root .. "/Sim/load.lua")(root)
local X, Meta, Combat, Talent, Card, U = ns.Expedition, ns.Meta, ns.Combat, ns.Talent, ns.Card, ns.Util
local WL, WT = ns.Warlock, ns.WarlockTalents
local WHP = ns.Classes.warlock.hp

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

ns.Enemies.tdw_dummy = { name = "Mannequin", hp = 200,
  moves = { idle = { name = "Rien", intent = "buff", actions = {} } }, pattern = { "idle" } }

local function entries(map, spec) return Talent.entries("warlock", map, spec) end

-- Combat du Warlock avec ces talents (mannequins, sans bibelot) : main imposée (hand), le reste en pioche ;
-- mana 9 ; o.enemies : nombre de mannequins.
local FILL = { "shadow_bolt", "shadow_bolt", "demon_skin", "demon_skin", "shadow_bolt", "demon_skin" }
local function wcombat(map, spec, hand, o)
  o = o or {}
  local list = {}
  for _, id in ipairs(hand or {}) do list[#list + 1] = { id = id, up = false } end
  for _, id in ipairs(FILL) do list[#list + 1] = { id = id, up = false } end
  local enc = {}
  for i = 1, o.enemies or 1 do enc[i] = "tdw_dummy" end
  local ts = map and entries(map, spec) or nil
  local c = Combat.new({ seed = o.seed or 5, class = "warlock", hp = o.hp or 60, maxHp = 70, deck = list,
    kind = o.kind, encounter = enc, relics = o.relics, talents = ts and U.copy(ts) or nil,
    tstate = ts and (o.tstate or {}) or nil, quiet = true })
  -- main imposée
  local all = {}
  for _, x in ipairs(c.hand) do all[#all + 1] = x end
  for _, x in ipairs(c.draw) do all[#all + 1] = x end
  c.hand, c.draw = {}, {}
  local byId = {}
  for _, x in ipairs(all) do byId[x.id] = byId[x.id] or {}; table.insert(byId[x.id], x) end
  for _, id in ipairs(hand or {}) do c.hand[#c.hand + 1] = assert(table.remove(byId[id] or {}), "absente : " .. id) end
  for _, l in pairs(byId) do for _, x in ipairs(l) do c.draw[#c.draw + 1] = x end end
  c.player.mana = 9
  return c
end

local function wexp(map, spec, o)
  o = o or {}
  local unlocks = Meta.allUnlocked(o.level or 1, o.zones or 0)
  unlocks.talents, unlocks.spec = map, spec
  return X.new({ seed = o.seed or 11, class = "warlock", unlocks = unlocks, quiet = true })
end

local function enter(exp, kind)
  local id = exp.map.start[1]
  exp.map.nodes[id].kind = kind or "combat"
  assert(X.act(exp, { "path", id }))
end
local function winCombat(exp)
  local c = exp.combat
  for _, e in ipairs(c.enemies) do
    if not e.dead then e.hp, e.block, e.st.pain = 1, 0, 5 end
  end
  assert(X.act(exp, { "endTurn" }))
  if exp.phase == "combat" then assert(X.act(exp, { "endTurn" })) end
end

local function idx(c, id)
  for i, x in ipairs(c.hand) do if x.id == id then return i end end
  error("pas en main : " .. id)
end
local function play(c, id, t)
  local ok, why = Combat.play(c, idx(c, id), t)
  assert(ok, "jeu refusé : " .. id .. " (" .. tostring(why) .. ")")
end
local function give(c, id)
  local inst = Card.new(id, false, c.nextUid)
  c.nextUid = c.nextUid + 1
  c.hand[#c.hand + 1] = inst
  Combat.listenCard(c, id)
  return inst
end
local function power(c, id)
  local inst = Card.new(id, false, c.nextUid)
  c.nextUid = c.nextUid + 1
  c.player.powers[#c.player.powers + 1] = inst
  Combat.listenCard(c, id)
  return inst
end
local function nextTurn(c)
  Combat.endPlayerTurn(c); Combat.enemyPhase(c); Combat.endRound(c); Combat.startPlayerTurn(c)
  c.player.mana = 9
end

local function node(id) return ns.Talents.warlock.byId[id] end

---------------------------------------------------------------------------
-- Forme de l'arbre
---------------------------------------------------------------------------
test("arbre du Warlock : 14 nœuds, 24 points, 4 rangées, un Specialization, ordre du bot légal", function()
  local errs = Talent.check("warlock")
  assert(#errs == 0, table.concat(errs, " ; "))
  local t = ns.Talents.warlock
  eq(#t.nodes, 14)
  local rows, total = { 0, 0, 0, 0 }, 0
  for _, n in ipairs(t.nodes) do rows[n.row] = rows[n.row] + n.ranks; total = total + n.ranks end
  eq(rows[1], 11); eq(rows[2], 3); eq(rows[3], 4); eq(rows[4], 6); eq(total, 24)
  eq(t.rows[1], 0); eq(t.rows[2], 5); eq(t.rows[3], 10); eq(t.rows[4], 16)
  -- rangs et rangées de la fiche (§ 7)
  local want = {
    toughness = { 1, 3 }, improved_corruption = { 1, 3 }, nightfall = { 1, 2 }, improved_demon_skin = { 1, 3 },
    soul_siphon = { 2, 1 }, improved_shadow_bolt = { 2, 1 }, provisions = { 2, 1 },
    specialization = { 3, 1 }, grim_ward = { 3, 1 }, fel_domination = { 3, 1 }, field_medic = { 3, 1 },
    demonic_knowledge = { 4, 1 }, veterans_arsenal = { 4, 2 }, unending_resolve = { 4, 3 },
  }
  for id, w in pairs(want) do
    assert(t.byId[id], "nœud absent : " .. id)
    eq(t.byId[id].row, w[1], id .. " rangée"); eq(t.byId[id].ranks, w[2], id .. " rangs")
  end
  -- textes : anglais simple, une phrase qui finit par un point ; icônes présentes dans Media/Icons
  local icons = {}
  for _, n in ipairs(t.nodes) do
    local list = {}
    for _, s in ipairs(n.text or {}) do list[#list + 1] = s end
    icons[#icons + 1] = n.icon
    for _, ch in ipairs(n.choices or {}) do list[#list + 1] = ch.text; icons[#icons + 1] = ch.icon end
    for _, s in ipairs(list) do
      assert(s:find("%.$") and not s:find("[éèàç]") and not s:find("\n"), n.id .. " : " .. s)
    end
  end
  for _, ic in ipairs(icons) do
    local f = io.open(root .. "/Media/Icons/" .. ic .. ".tga", "rb")
    assert(f, "icône absente : " .. tostring(ic))
    f:close()
  end
  -- Toughness : 3 % de 70 PV = 2 par rang
  eq(WT.hp, 2)
  eq(t.byId.toughness.text[1], "+2 max HP."); eq(t.byId.toughness.text[3], "+6 max HP.")
  eq(t.byId.provisions.text[1], ("Start with %d more gold. With a legendary, draw 1 extra card on turn 1 of each fight."):format(ns.TalentCommon.PROVISIONS_GOLD))
  eq(#t.byId.specialization.choices, 3)
  eq(t.byId.specialization.byChoice.affliction.name, "Affliction")
  eq(t.byId.specialization.byChoice.demonology.name, "Demonology")
  eq(t.byId.specialization.byChoice.destruction.name, "Destruction")
  -- textes par rang (fiche § 7)
  eq(t.byId.improved_corruption.text[2], "Corruption adds 1 DoT per Soul Shard (max 2). Cinder Brand +2 damage. Imp Hatchery +2 Imps.")
  eq(t.byId.nightfall.text[1], "The first Malefic Grasp each combat costs 0.")
  eq(t.byId.nightfall.text[2], "Malefic Grasp costs 0.")
  eq(t.byId.improved_demon_skin.text[3], "Demon Skin grants 3 more Absorb.")
  eq(t.byId.soul_siphon.text[1], "Siphon Life, Implosion and Cataclysm heal up to 6 per Soul Shard.")
  eq(t.byId.improved_shadow_bolt.text[1], "Shadow Bolt deals 2 more.")
  eq(t.byId.grim_ward.text[1], "First card costing HP each turn: gain 2 Absorb, plus 3 if a foe has a brand or Soul Effigy.")
  eq(t.byId.fel_domination.text[1], "The first Demon card each combat costs 0.")
  eq(t.byId.demonic_knowledge.text[1], "Soul Shard cap +1. Spend Shards with a legendary spell: gain 1 mana and 4 Absorb once per turn.")
  eq(t.byId.unending_resolve.text[1], "Once per expedition, a hit that would kill you leaves you at 1 HP.")
  eq(t.byId.unending_resolve.text[3], "Once per expedition, a hit that would kill you leaves you at 1 HP with 20 Absorb.")
  eq(t.byId.specialization.byChoice.affliction.text, "Cards that apply DoT to all apply 1 more to each.")
  eq(t.byId.specialization.byChoice.demonology.text, "Demons count 1 more Soul Shard.")
  eq(t.byId.specialization.byChoice.destruction.text, "Attacks deal 1 more against enemies with DoT or a brand.")
end)

test("rangées ouvertes à 0, 5, 10 et 16 points dépensés", function()
  local cases = {
    { "improved_corruption", 1, 0 }, { "soul_siphon", 2, 5 }, { "grim_ward", 3, 10 }, { "demonic_knowledge", 4, 16 },
  }
  for _, cs in ipairs(cases) do
    local id, row, need = cs[1], cs[2], cs[3]
    eq(node(id).row, row, id)
    eq(Talent.rowNeed("warlock", row), need, "rangée " .. row)
    -- need − 1 points dépensés : refusé (rangée) ; need : accepté
    local spentMap = function(n)
      local m, left = {}, n
      for _, fill in ipairs({ { "toughness", 3 }, { "improved_corruption", 3 }, { "improved_demon_skin", 3 },
        { "nightfall", 2 }, { "soul_siphon", 1 }, { "improved_shadow_bolt", 1 }, { "provisions", 1 },
        { "fel_domination", 1 }, { "field_medic", 1 }, { "veterans_arsenal", 2 } }) do
        if left <= 0 then break end
        if fill[1] ~= id then
          local k = math.min(left, fill[2])
          m[fill[1]] = k
          left = left - k
        end
      end
      assert(left == 0, "remplissage")
      return m
    end
    if need > 0 then
      local ok, why = Talent.canLearn("warlock", spentMap(need - 1), id, nil, 24)
      eq(ok, nil, id .. " à " .. (need - 1)); eq(why, "row")
    end
    local ok2 = Talent.canLearn("warlock", spentMap(need), id, nil, 24)
    eq(ok2, true, id .. " à " .. need)
  end
end)

test("tree= : paliers 20 à 100 % dans l'ordre du bot (5, 10, 15, 20, 24 points), voie Affliction", function()
  local t = ns.Talents.warlock
  eq(t.bot.spec, "affliction")
  local m20, s20, n20 = Talent.fromShare("warlock", 20)
  eq(n20, 5); eq(s20, nil, "Specialization pas encore prise")
  eq(m20.improved_corruption, 3); eq(m20.nightfall, 1); eq(m20.toughness, 1)
  local m40 = Talent.fromShare("warlock", 40)
  eq(Talent.spentIn(m40), 10)
  eq(m40.soul_siphon, 1); eq(m40.provisions, 1); eq(m40.improved_shadow_bolt, 1); eq(m40.toughness, 3)
  eq(m40.specialization, nil)
  local m60 = Talent.fromShare("warlock", 60)
  eq(Talent.spentIn(m60), 15)
  eq(m60.specialization, 1); eq(m60.grim_ward, 1); eq(m60.field_medic, 1); eq(m60.nightfall, 2)
  eq(m60.improved_demon_skin, 1); eq(select(2, Talent.fromShare("warlock", 60)), "affliction")
  local m80 = Talent.fromShare("warlock", 80)
  eq(Talent.spentIn(m80), 20)
  eq(m80.improved_demon_skin, 3); eq(m80.demonic_knowledge, 1); eq(m80.unending_resolve, 1)
  eq(m80.fel_domination, 1); eq(m80.veterans_arsenal, nil)
  local m100, s100 = Talent.fromShare("warlock", 100)
  eq(Talent.spentIn(m100), 24); eq(s100, "affliction")
  eq(m100.veterans_arsenal, 2); eq(m100.unending_resolve, 3)
  for _, n in ipairs(t.nodes) do eq(m100[n.id], n.ranks, "arbre plein : " .. n.id) end
  eq(select(2, Talent.fromShare("warlock", 100, "destruction")), "destruction")
end)

---------------------------------------------------------------------------
-- Génériques (nombres du Warlock)
---------------------------------------------------------------------------
test("Toughness, Provisions, Field Medic, Veteran's Arsenal : PV, or, passage de zone, épique au départ", function()
  for r = 1, 3 do
    local e = wexp({ toughness = r })
    eq(e.maxHp, WHP + 2 * r, "Toughness rang " .. r); eq(e.hp, e.maxHp)
  end
  eq(wexp({ toughness = 3 }).maxHp, 66)
  local p = wexp({ provisions = 1 })
  eq(p.gold, X.START_GOLD + ns.TalentCommon.PROVISIONS_GOLD)
  local fm = wexp({ field_medic = 1 })
  fm.hp = 1
  X.enterZone(fm, "duskwood")
  eq(fm.transit.healed, math.floor(fm.maxHp * ns.TalentCommon.FIELD_MEDIC_HEAL))
  -- Veteran's Arsenal : crochets d'expédition communs (épiques du Warlock en cours d'écriture : phase « start »
  -- seulement s'il y en a dans les zones battues)
  for r = 1, 2 do
    local run = Talent.run("warlock", { id = "veterans_arsenal", rank = r })
    eq(run.startEpics(nil, { rank = r }, 0), 1); eq(run.startEpicOffer(nil, { rank = r }, 0), ns.TalentCommon.ARSENAL_OFFER[r])
  end
  local va = wexp({ veterans_arsenal = 1 }, nil, { zones = 7, level = 7 })
  local epics = 0
  for _, d in pairs(ns.Cards) do if d.class == "warlock" and d.rarity == "epic" then epics = epics + 1 end end
  if epics > 0 then
    eq(va.phase, "start"); eq(va.talentEpicsLeft, 1)
    for _, id in ipairs(va.talentEpics) do eq(ns.Cards[id].class, "warlock", id) end
  end
end)

---------------------------------------------------------------------------
-- Nœuds du Warlock
---------------------------------------------------------------------------
test("Improved Corruption : le bonus est limité par les fragments après paiement et par le rang", function()
  for r = 0, 3 do
    local c = wcombat(r > 0 and { improved_corruption = r } or nil, nil, { "corruption", "corruption" })
    play(c, "corruption", 1)
    -- Le paiement de la carte peut compléter le premier fragment.
    eq(c.enemies[1].st.pain, 3 + 1 + WT.corruption * math.min(r, 1), "premier fragment, rang " .. r)
    local first = c.enemies[1].st.pain
    play(c, "corruption", 1)
    eq(c.enemies[1].st.pain, first + 3 + 2 + WT.corruption * math.min(r, 2), "deux fragments, rang " .. r)
  end
  local demo = Combat.new({ class = "warlock", hp = 40, maxHp = 70, encounter = { "tdw_dummy" },
    talents = entries({ improved_corruption = 3 }), deck = { { id = "legion_call" }, { id = "corruption" } } })
  demo.cls.imps = 0 -- isoler le talent sans atteindre le plafond de six
  play(demo, "legion_corruption")
  eq(demo.player.res, 1)
  eq(WL.imps(demo), 5, "Imp Hatchery conserve les trois rangs")
  local full = wcombat({ improved_corruption = 3 }, nil, { "corruption" })
  full.player.res = 2
  play(full, "corruption", 1)
  eq(full.enemies[1].st.pain, 3 + 3 + WT.corruption * 3, "trois fragments, bonus complet")
  local u = wcombat({ improved_corruption = 3 }, nil, { "unstable_affliction" })
  play(u, "unstable_affliction", 1)
  eq(u.enemies[1].st.pain, 6 + 1, "Unstable Affliction : sans bonus")
  -- Orb of Soran'ruk (bibelot) : sans bonus
  local o = wcombat({ improved_corruption = 3 }, nil, {}, { relics = { "orb_of_soranruk" } })
  eq(o.enemies[1].st.pain, 2)
end)

test("Nightfall : rang 1, la première Malefic Grasp du combat coûte 0 ; rang 2, toutes ; combat suivant remis à neuf", function()
  local c0 = wcombat(nil, nil, { "malefic_grasp" })
  eq(Combat.cost(c0, c0.hand[1]), 1)
  local c1 = wcombat({ nightfall = 1 }, nil, { "malefic_grasp", "corruption" })
  local mg = c1.hand[idx(c1, "malefic_grasp")]
  eq(Combat.cost(c1, mg), 0)
  eq(Combat.cost(c1, c1.hand[idx(c1, "corruption")]), 0, "Corruption : son coût (0)")
  play(c1, "corruption", 1)
  local mana = c1.player.mana
  play(c1, "malefic_grasp", 1)
  eq(c1.player.mana, mana, "première : gratuite")
  eq(c1.enemies[1].st.malefic, 2)
  local again = give(c1, "malefic_grasp")
  eq(Combat.cost(c1, again), 1, "deuxième : coût normal")
  -- une autre carte à 1 mana : pas touchée
  local sb = give(c1, "shadow_bolt")
  eq(Combat.cost(c1, sb), 1)
  local c2 = wcombat({ nightfall = 2 }, nil, { "malefic_grasp", "corruption" })
  play(c2, "corruption", 1)
  play(c2, "malefic_grasp", 1)
  eq(Combat.cost(c2, give(c2, "malefic_grasp")), 0, "rang 2 : toutes")
  eq(Combat.cost(wcombat({ nightfall = 1 }, nil, { "malefic_grasp" }), (wcombat({ nightfall = 1 }, nil,
    { "malefic_grasp" })).hand[1]), 0, "nouveau combat : de nouveau gratuite")
end)

test("Improved Demon Skin : Demon Skin donne 1 Absorb de plus par rang, une fois par carte ; pas les autres cartes", function()
  for r = 0, 3 do
    local c = wcombat(r > 0 and { improved_demon_skin = r } or nil, nil, { "demon_skin", "dark_pact" })
    play(c, "demon_skin")
    eq(c.player.block, 5 + WT.demonSkin * r, "rang " .. r)
    c.player.block = 0
    play(c, "dark_pact")
    eq(c.player.block, 10, "Dark Pact : sans bonus, rang " .. r)
  end
end)

test("Soul Siphon : SIPHON_PER_SHARD 5 -> 6 lu sur le combat, texte de Siphon Life, module et fiche intacts", function()
  for _, case in ipairs({ { nil, 5 }, { { soul_siphon = 1 }, 6 } }) do
    local c = wcombat(case[1], nil, {})
    eq(WL.perShard(c), case[2])
    c.enemies[1].st.pain = 30
    c.player.res, c.player.hp = 2, 30
    assert(Combat.castSpell(c))
    eq(c.player.hp, 30 + 2 * case[2], "soin de 2 Soul Shards")
    eq(Combat.spellText(c), ("Surge: heal equal to the DoT on all enemies, up to %d per Soul Shard."):format(case[2]))
    eq(WL.siphonText(c), Combat.spellText(c))
    -- aperçu (pastille, bots) : même plafond
    c.player.res, c.player.hp = 3, 10
    eq(select(2, WL.siphonPreview(c)), 3 * case[2])
  end
  eq(WL.SIPHON_PER_SHARD, 5, "module intact")
  eq(ns.Cards.siphon_life.text, WL.siphonText(nil), "fiche tirée de la constante")
  eq(ns.Cards.siphon_life.text, "Surge: heal equal to the DoT on all enemies, up to 5 per Soul Shard.")
  eq(node("soul_siphon").text[1], ("Siphon Life, Implosion and Cataclysm heal up to %d per Soul Shard."):format(WL.SIPHON_PER_SHARD + WT.siphon))
end)

test("Improved Shadow Bolt : Shadow Bolt fait 2 de plus, pas Haunt", function()
  for r = 0, 1 do
    local c = wcombat(r > 0 and { improved_shadow_bolt = r } or nil, nil, { "shadow_bolt", "haunt" })
    local hp = c.enemies[1].hp
    play(c, "shadow_bolt", 1)
    eq(hp - c.enemies[1].hp, 6 + WT.shadowBolt * r, "rang " .. r)
    hp = c.enemies[1].hp
    play(c, "haunt", 1)
    eq(hp - c.enemies[1].hp, 6, "Haunt")
  end
end)

test("Specialization Affliction : les cartes « to all » posent 1 DoT de plus sur chaque ennemi, pas les autres", function()
  for _, spec in ipairs({ false, true }) do
    local c = wcombat(spec and { specialization = 1 } or nil, spec and "affliction" or nil,
      { "seed_of_corruption", "corruption" }, { enemies = 2 })
    play(c, "seed_of_corruption")
    -- 2 + 1 (Soul Shard payé) + 1 (voie)
    local want = 2 + 1 + (spec and WT.dotAll or 0)
    eq(c.enemies[1].st.pain, want); eq(c.enemies[2].st.pain, want)
    play(c, "corruption", 1)
    eq(c.enemies[1].st.pain, want + 3 + 2, "Corruption (une cible) : sans bonus de voie")
  end
  -- Orb of Soran'ruk (DoT 2 à tous, bibelot) : sans bonus
  local o = wcombat({ specialization = 1 }, "affliction", {}, { enemies = 2, relics = { "orb_of_soranruk" } })
  eq(o.enemies[1].st.pain, 2); eq(o.enemies[2].st.pain, 2)
end)

test("Specialization Demonology : les démons comptent 1 Soul Shard de plus ; Demonbolt (carte) non", function()
  for _, spec in ipairs({ false, true }) do
    local c = wcombat(spec and { specialization = 1 } or nil, spec and "demonology" or nil, { "demonbolt" })
    power(c, "summon_voidwalker")
    c.player.res = 2
    eq(WL.shardsFor(c, "demon"), 2 + (spec and WT.demonShards or 0))
    eq(WL.shardsFor(c), 2, "autre lecture : inchangée")
    Combat.endPlayerTurn(c)
    eq(c.player.block, 2 + 2 + (spec and WT.demonShards or 0), "Voidwalker : 2 + Soul Shards")
  end
  local d = wcombat({ specialization = 1 }, "demonology", { "demonbolt" })
  power(d, "summon_imp")
  local hp = d.enemies[1].hp
  play(d, "demonbolt", 1)
  -- Demonbolt : 7 + 1 par Soul Shard (le Soul Shard payé : 1), sans le bonus des démons
  eq(hp - d.enemies[1].hp, 7 + 1)
end)

test("Specialization Destruction : les Attacks font 1 de plus à un ennemi qui porte du DoT", function()
  for _, spec in ipairs({ false, true }) do
    local c = wcombat(spec and { specialization = 1 } or nil, spec and "destruction" or nil,
      { "shadow_bolt", "shadow_bolt", "demon_skin" })
    local hp = c.enemies[1].hp
    play(c, "shadow_bolt", 1)
    eq(hp - c.enemies[1].hp, 6, "sans DoT")
    c.enemies[1].st.pain = 3
    hp = c.enemies[1].hp
    play(c, "shadow_bolt", 1)
    eq(hp - c.enemies[1].hp, 6 + (spec and WT.destruction or 0), "avec DoT")
  end
end)

test("Grim Ward : 2 Absorb à la première carte payée en PV de chaque tour, pas aux suivantes", function()
  local c = wcombat({ grim_ward = 1 }, nil, { "corruption", "corruption", "shadow_bolt" })
  play(c, "shadow_bolt", 1)
  eq(c.player.block, 0, "carte sans PV : rien")
  play(c, "corruption", 1)
  eq(c.player.block, WT.grimWard, "première carte payée")
  play(c, "corruption", 1)
  eq(c.player.block, WT.grimWard, "deuxième : rien")
  nextTurn(c)
  c.player.block = 0
  give(c, "corruption")
  play(c, "corruption", 1)
  eq(c.player.block, WT.grimWard, "tour suivant : de nouveau")
  local n = wcombat(nil, nil, { "corruption" })
  play(n, "corruption", 1)
  eq(n.player.block, 0, "sans talent")
end)

test("Fel Domination : la première carte Demon du combat coûte 0, la suivante son coût", function()
  local c = wcombat({ fel_domination = 1 }, nil, { "summon_imp", "summon_voidwalker", "shadow_bolt" })
  eq(Combat.cost(c, c.hand[idx(c, "shadow_bolt")]), 1, "pas un démon")
  eq(Combat.cost(c, c.hand[idx(c, "summon_imp")]), 0)
  eq(Combat.cost(c, c.hand[idx(c, "summon_voidwalker")]), 0)
  local mana = c.player.mana
  play(c, "summon_imp")
  eq(c.player.mana, mana, "premier démon gratuit")
  eq(Combat.cost(c, c.hand[idx(c, "summon_voidwalker")]), 1, "deuxième démon : son coût")
  local n = wcombat(nil, nil, { "summon_imp" })
  eq(Combat.cost(n, n.hand[1]), 1, "sans talent")
end)

test("Demonic Knowledge : plafond de Soul Shards +1 (6), le paiement suivant gagne le sixième", function()
  eq(Combat.resCap(wcombat(nil, nil, {})), 5)
  local c = wcombat({ demonic_knowledge = 1 }, nil, { "corruption", "corruption" })
  eq(Combat.resCap(c), 5 + WT.shardCap)
  c.player.res = 5
  play(c, "corruption", 1)
  eq(c.player.res, 6)
  play(c, "corruption", 1)
  eq(c.player.res, 6, "au plafond : perdu")
end)

test("Unending Resolve : une fois par expédition, 1 PV (rangs 2 et 3 : 10 et 20 Absorb), après Soulstone, gardé d'un combat à l'autre", function()
  for r = 1, 3 do
    local c = wcombat({ unending_resolve = r }, nil, {})
    c.player.hp = 3
    Combat.dealDamage(c, c.enemies[1], c.player, 50)
    eq(c.result, nil, "rang " .. r); eq(c.player.hp, 1); eq(c.player.block, WT.saveAbsorb * (r - 1))
    eq(c.tstate.unending, true)
    c.player.block = 0
    Combat.dealDamage(c, c.enemies[1], c.player, 50)
    eq(c.result, "lost", "une seule fois, rang " .. r)
  end
  -- Soulstone (Power, Last Breath) passe avant : le talent reste à prendre
  local s = wcombat({ unending_resolve = 1 }, nil, {})
  power(s, "soulstone")
  s.player.hp = 2
  Combat.loseHp(s, 10, "test")
  eq(s.result, nil); eq(s.tstate.unending, nil, "Soulstone d'abord")
  assert(s.player.hp > 1, "Soulstone soigne")
  s.player.hp = 2
  Combat.loseHp(s, 10, "test")
  eq(s.result, nil); eq(s.tstate.unending, true, "puis Unending Resolve")
  -- dans l'expédition : l'état revient à l'expédition et suit au combat suivant
  local e = wexp({ unending_resolve = 1 })
  enter(e, "combat")
  e.combat.player.hp = 2
  Combat.loseHp(e.combat, 10, "test")
  eq(e.combat.result, nil)
  winCombat(e)
  eq(e.talentState.unending, true)
  assert(X.act(e, { "leave" }))
  local nx = X.nextNodes(e)[1]
  e.map.nodes[nx].kind = "combat"
  assert(X.act(e, { "path", nx }))
  eq(e.combat.tstate.unending, true, "pas une deuxième fois dans l'expédition")
end)

---------------------------------------------------------------------------
-- Simulation
---------------------------------------------------------------------------
test("simulation : arbre plein du Warlock, même graine = mêmes décisions, module intact", function()
  local map, spec = Talent.fromShare("warlock", 100)
  local function run()
    return ns.SimExpedition.play({ seed = 12, bot = "human", class = "warlock", zones = 3, level = 7, key = 0,
      talents = map, spec = spec, maxZone = "duskwood" })
  end
  local a, ea = run()
  local b = run()
  eq(a.zones[1].maxHp, WHP + 3 * WT.hp)
  eq(a.hp, b.hp); eq(#a.combats, #b.combats)
  eq(ea.talents[1].id, "toughness")
  eq(WL.SIPHON_PER_SHARD, 5); eq(WL.HP_PER_SHARD, 3); eq(ns.Classes.warlock.resource.cap, 5)
  eq(ns.Cards.siphon_life.text, "Surge: heal equal to the DoT on all enemies, up to 5 per Soul Shard.")
  eq(ns.Cards.malefic_grasp.cost, 1); eq(ns.Cards.demon_skin.effects[1][2], 5)
end)

print(("%d réussis, %d échoués"):format(passed, failed))
if failed == 0 then print("ALL PASS") else os.exit(1) end
