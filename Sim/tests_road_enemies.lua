-- lua5.1 Sim/tests_road_enemies.lua
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local C, R, X, Rng = ns.Combat, ns.Roads, ns.Expedition, ns.Rng
local checks = 0
local function check(ok, label)
  assert(ok, label)
  checks = checks + 1
end
local function fight(group, zone, kind)
  local c = C.new({ seed = 17, class = "priest", hp = 1000, maxHp = 1200, encounter = group,
    zone = zone, kind = kind, deck = { { id = "smite" } } })
  return c, c.enemies[1], c.enemies[2]
end
local function play(c, id)
  c.hand[#c.hand + 1] = ns.Card.new(id, false, 500)
  check(C.play(c, #c.hand, 1), id)
end
local function hit(c, e, n)
  C.dealDamage(c, c.player, e, n)
end

-- Chaque groupe tourne dans sa vraie zone pendant un cycle complet et au-delà.
-- Les valeurs de base des capacités sont ensuite testées sans modificateur de zone.
local function groupTest(zone, pool, group, new)
  local label = zone .. "/" .. pool .. "/" .. table.concat(group, "+")
  local road, mist = false, false
  for _, id in ipairs(group) do
    local d = assert(ns.Enemies[id], label)
    if d.roadHint then
      check(#d.roadHint > 0 and ns.Enemies[d.modelSource], id .. " présentation")
      new[id], road = true, true
    end
    if id == "mist_caller" then mist = true end
  end
  check(road, label)
  local c = fight(group, zone, pool == "elite" and "elite" or "combat")
  for i = 1, 5 do
    for _, e in ipairs(c.enemies) do
      if not e.dead then check(C.intentInfo(c, e).name, label .. " intention") end
    end
    check(C.endTurn(c) and not c.result, label .. " tour " .. i)
    if mist and i == 2 then
      -- Une action d'allié après le voile remettrait sa propre Absorb à zéro.
      for _, e in ipairs(c.enemies) do check(e.block >= 10, label .. " voile sur " .. e.id) end
    end
  end
  check(ns.Save.isPlain(c), label .. " sauvegarde")
end

-- Trois sacs successifs par difficulté, reconstitués à l'identique sur une copie.
local function drawTest(exp, pool, additions)
  local zone = exp.zone
  local old = ns.Encounters[zone][pool]
  local expected = ns.Util.copyArr(old)
  local size = #old
  for _, group in ipairs(additions) do expected[#expected + 1] = group end
  local rng = Rng.stream(275, zone .. pool)
  for cycle = 1, 3 do
    local seen = {}
    for i = 1, #expected do
      local copy, stream = ns.Util.copy(exp), ns.Util.copy(rng)
      local list, idx = R.draw(exp, pool, rng, old)
      local _, again = R.draw(copy, pool, stream, old)
      check(idx == again and #list == #expected and list[idx] == expected[idx], zone .. " tirage " .. pool)
      check(not seen[idx] and idx ~= exp.lastEnc[pool], zone .. " doublon " .. pool)
      seen[idx], exp.lastEnc[pool] = true, idx
      check(#X.zoneState(exp).bags[pool] == #expected - i, zone .. " reste " .. pool)
    end
  end
  check(#old == size, zone .. " taille historique")
  for i = 1, size do check(old[i] == expected[i], zone .. " ordre historique") end
end

local kinds = { easy = 2, normal = 3, elite = 1 }
local all, count = {}, 0
for _, zone in ipairs(ns.Zone.ORDER) do
  local exp, new, unique = { zone = zone, lastEnc = {} }, {}, {}
  for _, pool in ipairs({ "easy", "normal", "elite" }) do
    local groups = R.groups[zone][pool]
    check(#groups == kinds[pool], zone .. " effectif " .. pool)
    for _, group in ipairs(groups) do
      local key = table.concat(group, "+")
      check(not unique[key], zone .. " doublon " .. key)
      unique[key], count = true, count + 1
      groupTest(zone, pool, group, new)
    end
    drawTest(exp, pool, groups)
  end
  local n = 0
  for id in pairs(new) do
    check(not all[id], id .. " partagé entre zones")
    all[id], n = true, n + 1
  end
  check(n == 2, zone .. " nouveaux ennemis")
  check(ns.Save.isPlain(exp), zone .. " sauvegarde des sacs")
end
check(count == 42, "groupes")

-- L'intégration utilise un sac distinct par difficulté. Aucun tirage pour une
-- rencontre imposée, un boss ou une ancienne expédition.
do
  local function start(roads)
    return X.new({ class = "priest", seed = 275, quest = false, roads = roads })
  end
  local exp = start(true)
  X.startFight(exp, "combat", "normal", {})
  local bags = X.zoneState(exp).bags
  local before = table.concat(bags.normal, ",")
  X.startFight(exp, "combat", "easy", {})
  X.startFight(exp, "elite", "elite", {}, { group = { "murloc" } })
  X.startFight(exp, "boss", "boss", {})
  check(before == table.concat(bags.normal, ",") and bags.easy and not bags.elite and not bags.boss,
    "sacs indépendants et rencontres imposées")
  local old = start(false)
  X.startFight(old, "combat", "normal", {})
  check(not X.zoneState(old).bags, "tirage historique")
end

-- Annulation effective des six incantations avec la bombe des arcanes.
for _, id in ipairs({ "field_bugler", "grave_lantern", "reed_singer", "mist_caller",
    "ember_carrier", "brood_whistler" }) do
  local c, e = fight({ id })
  if id ~= "field_bugler" then C.endTurn(c) end
  hit(c, e, 10)
  local hp, player = e.hp, c.player.hp
  check(C.intentInfo(c, e).cast, id .. " sort annoncé")
  play(c, "arcane_bomb")
  check(e.interrupted, id .. " interruption")
  C.endTurn(c)
  check(e.hp == hp and c.player.hp == player and not c.player.st.pain and not e.st.force
    and e.block == 0 and #c.enemies == 1, id .. " sort annulé")
end

-- Couvrir exactement les coups protège l'incantation. Un point manquant la perd.
for _, id in ipairs({ "hedge_warden", "canopy_stalker", "vault_sentinel" }) do
  for block = 7, 8 do
    local c, e = fight({ id })
    if id == "hedge_warden" then C.endTurn(c); C.endTurn(c) end
    local hp = c.player.hp
    check(C.intentInfo(c, e).interrupts, id .. " menace")
    C.gainBlock(c, c.player, block)
    play(c, "greater_heal")
    C.endTurn(c)
    check(c.player.hp == hp + (block == 8 and 10 or -1), id .. " absorption " .. block)
  end
end

do
  local c, bugler, warden = fight({ "field_bugler", "hedge_warden", "murloc" })
  C.endTurn(c)
  check(bugler.st.force == 2 and warden.st.force == 2 and c.enemies[3].st.force == 2, "signal")
  C.kill(c, warden)
  check(bugler.block == 7 and c.enemies[3].block == 7, "protection des survivants")
end
do
  local c, lantern = fight({ "grave_lantern", "pygmy_spider", "pygmy_spider" })
  C.kill(c, c.enemies[2])
  C.kill(c, c.enemies[3])
  C.endTurn(c)
  C.endTurn(c)
  local info = C.intentInfo(c, lantern)
  check(lantern.st.force == 4 and info.times == 3 and info.damage == 6 and c.player.st.pain == 2,
    "vengeance cumulative et premier tic")
  local h, dog = fight({ "hollow_hound" })
  hit(h, dog, 15)
  C.endTurn(h)
  check(C.intentInfo(h, dog).name == "Snap", "seuil strict")
  hit(h, dog, 10)
  C.endTurn(h)
  check(C.intentInfo(h, dog).name == "Drain", "drain sous la moitié")
  C.endTurn(h)
  check(dog.hp == 12 and C.intentInfo(h, dog).name == "Snap", "alternance après soin")
  C.endTurn(h)
  check(C.intentInfo(h, dog).name == "Drain", "retour du drain")
end
do
  local c, singer, snapper = fight({ "reed_singer", "silt_snapper" })
  hit(c, singer, 10)
  hit(c, snapper, 12)
  C.endTurn(c)
  check(snapper.block == 11 and C.intentInfo(c, snapper).damage == 13, "embuscade sous carapace")
  C.endTurn(c)
  check(singer.hp == singer.maxHp - 1 and snapper.hp == snapper.maxHp - 3, "soin de groupe")
end
do
  local c, drummer, stalker = fight({ "vine_drummer", "canopy_stalker" })
  C.endTurn(c)
  check(stalker.st.force == 1 and drummer.st.force == 1 and c.player.hp == 990, "rythme avant la double frappe")
  C.kill(c, drummer)
  check(c.player.block == 8, "mort du tambour")
end
do
  local c, husk = fight({ "peat_husk" })
  hit(c, husk, 4)
  check(husk.block == 2, "écorce")
  hit(c, husk, 2)
  check(husk.block == 0, "aucune écorce sans perte de PV")
  hit(c, husk, 2)
  check(husk.hp == husk.maxHp - 6 and husk.block == 2, "écorce renouvelée")
  C.endTurn(c)
  C.endTurn(c)
  check(c.player.st.demoralized == 1, "entrave")
end
do
  local c, mauler, ember = fight({ "slag_mauler", "ember_carrier" })
  C.endTurn(c)
  local info = C.intentInfo(c, mauler)
  check(c.player.st.armor_broken == 1 and info.damage == 7 and info.times == 2, "armure brisée")
  check(C.intentInfo(c, ember).damage == 16, "flamme sur armure brisée")
  C.kill(c, ember)
  check(c.player.st.pain == 2, "braises à la mort")
  C.cleanse(c, c.player)
  check(not c.player.st.pain and not c.player.st.armor_broken, "dissipation")
end
do
  local c, sentinel = fight({ "vault_sentinel", "brood_whistler" })
  C.gainBlock(c, sentinel, 1)
  hit(c, sentinel, 1)
  for i = 1, 6 do
    hit(c, sentinel, 1)
    check((sentinel.st.force or 0) == 2 * math.floor(i / 3), "sentinelle coup " .. i)
  end
  C.endTurn(c)
  C.endTurn(c)
  check(#c.enemies == 3 and c.enemies[3].id == "rookery_whelp", "appel du dragonnet")
end
print(checks, "ALL PASS")
