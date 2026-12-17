-- Contrôle de la difficulté par zone et de la reprise des anciennes parties.
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local X, R, C, M = ns.Expedition, ns.Record, ns.Combat, ns.Mythic
local n = 0
local function check(ok, label)
  assert(ok, label)
  n = n + 1
end

local old = { warlock=70, warrior=70, rogue=57, druid=59, priest=36, mage=42, hunter=56 }
for class, hp in pairs(old) do
  local opts = {class=class, mode="normal", seed=128}
  local prev = R.newExp({ start = opts })
  check(prev.maxHp == hp and not prev.progression, "PV historiques " .. class)
  local e, db = X.new(opts), {}
  check(e.maxHp == ns.Classes[class].hp and e.progression, "PV " .. class)
  R.begin(db, e, opts)
  local copy = R.newExp(db.records[1])
  check(copy.maxHp == e.maxHp and copy.progression, "rejeu " .. class)
  -- Une règle de zone ne doit pas dépendre de l'apprentissage de Toughness.
  local talents = ns.Talent.fromShare(class, 100)
  local function atVolcano(full)
    local x = X.new({seed=128, class=class, zone="blackrock", mode="heroic",
      unlocks = {talents=full and talents or nil}})
    X.startFight(x, "boss")
    return x.combat
  end
  local bare, full = atVolcano(false), atVolcano(true)
  check(bare.enemies[1].maxHp == full.enemies[1].maxHp, "PV du boss " .. class)
  check(C.zoneHard(bare, "dmg") == C.zoneHard(full, "dmg"), "dégâts " .. class)
end

-- Le premier sort de la Couronne soigne le manque, puis protège. Le sort
-- suivant ne peut pas déclencher une deuxième fois le soin du même combat.
for _, previous in ipairs({true, false}) do
  local c = C.new({seed=13, class="mage", hp=39, maxHp=42, deck={{id="phoenix_crown"}},
    talents={{id="field_medic", rank=1}}, legacyBalance=previous, encounter={"gnoll"}})
  c.enemies[1].hp, c.enemies[1].maxHp = 100, 100
  c.cls.heat = 1
  check(C.castSpell(c, 1), "premier sort")
  check(c.player.hp == (previous and 39 or 42) and c.player.block == (previous and 0 or 5), "soin et surplus")
  local copy = C.clone(c)
  assert(C.endTurn(copy))
  copy.player.hp, copy.player.block = 39, 0
  copy.cls.heat = 1
  check(C.castSpell(copy, 1) and copy.player.block == 0 and copy.player.hp == 39, "une fois par combat")
end

local legacy = {stranglethorn=1.45, swamp=1.8, steppes=1.9, blackrock=1.9}
for _, quest in pairs(ns.Quests) do
  for _, path in ipairs(quest.legendaries) do
    for _, previous in ipairs({true, false}) do
      local unlocks = ns.Meta.allUnlocked(7, 7)
      unlocks.talents = { veterans_arsenal=2 }
      local opts = {class=quest.class, path=path, unlocks=unlocks, seed=441}
      local e = previous and R.newExp({start=opts}) or X.new(opts)
      local id = e.talentEpics[1]
      assert(X.act(e, {"talentEpic", 1}))
      local card = e.deck[#e.deck]
      check(card.id == id and ns.Card.level(card) == (previous and 0 or 2), "arsenal " .. path)
      local function mana(rank, round, epic, legend)
        local c = C.new({class=quest.class, seed=441, deck={}, hp=80, encounter={"gnoll"},
          talents={{id="veterans_arsenal", rank=rank}}, legacyBalance=previous})
        c.round, c.player.mana = round, 0
        if epic then c.epic = {id=id, up=card.up} end
        if legend then c.legendary = {id=path} end
        ns.Talent.node(quest.class, "veterans_arsenal").hooks.onTurnStart(c, c.talents[1])
        return c.player.mana
      end
      check(mana(2, 1, true, true) == (previous and 0 or 1), "ouverture " .. path)
      check(mana(2, 2, true, true) == 0 and mana(1, 1, true, true) == 0
        and mana(2, 1, false, true) == 0 and mana(2, 1, true, false) == 0, "conditions " .. path)
    end
  end
end
for _, zone in ipairs(ns.Zone.ORDER) do
  local base = {seed=10, class="mage", zone=zone, mode="mythic"}
  local prev = R.newExp({start=base})
  local nextRun = X.new(base)
  X.startFight(prev, "boss")
  X.startFight(nextRun, "boss")
  local c, newer = prev.combat, nextRun.combat
  check(not c.zoneScale and newer.zoneScale == "heroic", zone)
  for _, field in ipairs({"hp","dmg"}) do
    check(C.zoneHard(c, field) == (legacy[zone] or 1), "ancien " .. field)
    check(C.zoneHard(C.clone(newer), field) == C.zoneHard(newer, field), "clone " .. field)
    if legacy[zone] then
      check(C.zoneHard(newer, field) > C.zoneHard(c, field), "nouveau " .. field)
    else
      check(C.zoneHard(newer, field) == 1, "début " .. field)
    end
  end
end
check(M.bossHealth("steppes", nil, true) == 170, "ancien boss")
check(M.bossHealth("blackrock", "ashenwing", true) == 185, "ancienne variante")
check(M.penalty(true) == 15 and M.wardText(true):find("15 HP"), "ancienne garde")
check(M.text:find(M.loss .. " HP"), "nouvelle garde")
check(M.shield("blackrock", true) == 40 and M.shield("blackrock") == 34, "croissance de la garde")
for _, oldRules in ipairs({true, false}) do
  local function fight(class, id, rank)
    return C.new({seed=17, class=class, maxHp=50, hp=50, deck={}, legacyBalance=oldRules,
      talents={{id=id,rank=rank}}, encounter={"gnoll","gnoll"}})
  end
  local mage = fight("mage", "provisions", 1)
  check(C.modify(mage, "drawPerTurn", 5) == 5, "Provisions sans légendaire")
  mage.legendary = {id="phoenix_crown"}
  check(C.modify(mage, "drawPerTurn", 5) == (oldRules and 5 or 6), "pioche initiale")
  mage.round = 2
  check(C.modify(mage, "drawPerTurn", 5) == 5, "pioche suivante")

  local hunter = fight("hunter", "thrill_of_the_hunt", 2)
  C.kill(hunter, hunter.enemies[1])
  check(hunter.player.res == 2 and hunter.player.block == (oldRules and 0 or 4), "protection du chasseur")
  local warrior = fight("warrior", "battle_ready", 2)
  check(warrior.player.res == 2 and warrior.player.block == (oldRules and 0 or 4), "ouverture du guerrier")
  local demon = C.new({seed=17, class="warlock", maxHp=60, hp=40, deck={{id="legion_call"}},
    legacyBalance=oldRules, talents={{id="demonic_knowledge", rank=1}}, encounter={"gnoll"}})
  demon.enemies[1].hp, demon.enemies[1].maxHp = 100, 100
  local start = demon.player.mana
  demon.player.res = 3
  C.spendRes(demon, 1)
  check(demon.player.mana == start and demon.player.block == 0, "pas de remboursement hors sort")
  for i = 1, 2 do
    demon.cls.imps = 1
    check(C.castSpell(demon), "Implosion")
    check(demon.player.mana == start - i + (oldRules and 0 or 1)
      and demon.player.block == (oldRules and 0 or 4), "remboursement unique")
  end
  for _, mark in ipairs({"effigy", "cinders", "none"}) do
    local w = fight("warlock", "grim_ward", 1)
    if mark == "effigy" then w.cls.effigy = w.enemies[2].uid end
    if mark == "cinders" then w.enemies[2].mem.cinders = 1 end
    C.fire(w, "onPayHp", 2)
    C.fire(w, "onPayHp", 1)
    check(w.player.block == ((oldRules or mark == "none") and 2 or 5), "Grim Ward " .. mark)
  end
  for _, form in ipairs({"bear","moonkin","tree","cat"}) do
    local d = fight("druid", "living_seed", 3)
    d.cls.permanentForm = form
    local tree = form == "tree"
    check(C.const(d, "TREE_ABSORB", 2) == (tree and not oldRules and 2 or 5), "Living Seed " .. form)
    C.heal(d, d.player, 3)
    local over = oldRules and (form == "tree" or form == "cat") and 3 or 0
    check(d.player.block == over, "sursoin " .. form)
    d.player.hp = 42
    C.heal(d, d.player, 2)
    C.heal(d, d.player, 2)
    check(d.player.block == over + (oldRules and form ~= "bear" and 6 or 3), "soins multiples " .. form)
  end
  local owl = fight("druid", "moonglow", 1)
  owl.cls.permanentForm = "moonkin"
  local hook = ns.Talent.node("druid", "moonglow").hooks.onTurnEnd
  owl.cls.cycles = 1
  hook(owl, owl.talents[1])
  check(owl.player.block == (oldRules and 1 or 0), "une seule carte")
  owl.cls.cycles = 2
  hook(owl, owl.talents[1])
  check(owl.player.block == (oldRules and 2 or 1), "alternance")
end
print(n, "ALL PASS")
