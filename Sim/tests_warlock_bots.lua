-- Tests des conseils de simulation du Warlock (Sim/classes/warlock.lua ; docs/classes/warlock.md, § 2 et § 11) :
-- le bot heuristic encaisse avant les tics mortels et avant Malefic Grasp, n'encaisse pas à PV pleins, ne frappe
-- pas les Infernals (Fel Hide) ; statistiques du rapport (enveloppes actives seulement pour le Warlock).
-- Usage : lua5.1 Sim/tests_warlock_bots.lua   (ou luajit) — doit finir par ALL PASS.
local root = (arg and arg[0] or ""):match("^(.*)/Sim/[^/]*$") or "."
if jit and jit.opt then pcall(jit.opt.start, "maxtrace=65535", "maxmcode=262144") end
local ns = dofile(root .. "/Sim/load.lua")(root)
local Combat, Bots = ns.Combat, ns.Bots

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

ns.Enemies.wlb_mortal = { name = "Boss", hp = 98, boss = true,
  moves = { ms = { name = "Mortal Strike", intent = "attack", actions = { { "attack", 22 } } } }, pattern = { "ms" } }
ns.Enemies.wlb_bite = { name = "Gnoll", hp = 20,
  moves = { bite = { name = "Bite", intent = "attack", actions = { { "attack", 7 } } } }, pattern = { "bite" } }
ns.Enemies.wlb_dummy = { name = "Mannequin", hp = 200,
  moves = { idle = { name = "Rien", intent = "buff", actions = {} } }, pattern = { "idle" } }

local function deckOf(list)
  local d = {}
  for i, id in ipairs(list) do d[i] = { id = id, up = false } end
  return d
end

-- Combat de test : main imposée (le reste en pioche), sans bibelot ; o.hp, o.mana, o.shards, o.encounter.
local FILL = { "demon_skin", "demon_skin", "demon_skin", "demon_skin", "demon_skin" }
local function setup(hand, o)
  local list = {}
  for _, id in ipairs(hand) do list[#list + 1] = id end
  for _, id in ipairs(FILL) do list[#list + 1] = id end
  local c = Combat.new({ seed = 11, class = "warlock", hp = o.hp or 60, maxHp = 70, deck = deckOf(list),
    encounter = o.encounter or { "wlb_dummy" }, relics = {}, stats = true })
  local all = {}
  for _, x in ipairs(c.hand) do all[#all + 1] = x end
  for _, x in ipairs(c.draw) do all[#all + 1] = x end
  c.hand, c.draw = {}, {}
  local byId = {}
  for _, x in ipairs(all) do byId[x.id] = byId[x.id] or {}; table.insert(byId[x.id], x) end
  for _, id in ipairs(hand) do c.hand[#c.hand + 1] = assert(table.remove(byId[id] or {}), "carte absente : " .. id) end
  for _, l in pairs(byId) do for _, x in ipairs(l) do c.draw[#c.draw + 1] = x end end
  c.player.mana = o.mana or 3
  c.player.res = o.shards or 0
  return c
end

-- Plan du bot heuristic : liste des coups ("spell" ou id de carte), dans l'ordre.
local function plan(c)
  local seq = Bots.planTurn(c, 4000)
  local out = {}
  for _, ref in ipairs(seq) do
    if ref.spell then
      out[#out + 1] = "spell"
    else
      for _, x in ipairs(c.hand) do if x.uid == ref.uid then out[#out + 1] = x.id end end
    end
  end
  return out
end
local function pos(list, id)
  for i, x in ipairs(list) do if x == id then return i end end
  return nil
end

test("§ 2.2 tour 3 : encaisser, payer, accélérer (Siphon Life avant Corruption puis Malefic Grasp)", function()
  local c = setup({ "corruption", "malefic_grasp", "shadow_bolt", "demon_skin", "demon_skin" },
    { hp = 43, mana = 3, shards = 4, encounter = { "wlb_mortal" } })
  local e = c.enemies[1]
  e.hp, e.st.pain = 31, 15
  local p = plan(c)
  local s, m, k = pos(p, "spell"), pos(p, "malefic_grasp"), pos(p, "corruption")
  assert(s and m and k, "plan : " .. table.concat(p, ", "))
  assert(s < k and k < m, "ordre : " .. table.concat(p, ", "))
end)

test("tic mortel qui finit le combat : encaisser ce tour-ci", function()
  local c = setup({ "demon_skin", "demon_skin", "demon_skin", "demon_skin", "demon_skin" },
    { hp = 40, mana = 1, shards = 3, encounter = { "wlb_bite" } })
  local e = c.enemies[1]
  e.hp, e.st.pain = 8, 12
  local p = plan(c)
  eq(p[1], "spell", "plan : " .. table.concat(p, ", "))
end)

test("PV pleins, combat long : garder les Soul Shards", function()
  local c = setup({ "demon_skin", "demon_skin", "demon_skin", "demon_skin", "demon_skin" },
    { hp = 70, mana = 3, shards = 2 })
  c.enemies[1].st.pain = 10
  local p = plan(c)
  eq(pos(p, "spell"), nil, "plan : " .. table.concat(p, ", "))
end)

test("Infernal (Fel Hide) : pas de Shadow Bolt contre lui, sauf pour le tuer", function()
  local c = setup({ "shadow_bolt", "corruption", "demon_skin", "demon_skin", "demon_skin" },
    { hp = 60, encounter = { "wlb_dummy", "wlb_bite" } })
  local inf = c.enemies[2]
  inf.st.fel_hide = 1
  local cr = ns.ClassRules.warlock
  eq(cr.botSkip(c, { 1, 2 }), true, "Shadow Bolt sur l'Infernal")
  eq(cr.botSkip(c, { 1, 1 }), false, "Shadow Bolt sur l'autre ennemi")
  eq(cr.botSkip(c, { 2, 2 }), false, "Corruption (DoT) sur l'Infernal")
  inf.hp = 3
  eq(cr.botSkip(c, { 1, 2 }), false, "Shadow Bolt qui tue l'Infernal")
end)

test("statistiques : Soul Shards de Malefic, dégâts des tics sous Malefic, DoT au-delà du plafond", function()
  local c = setup({ "malefic_grasp", "demon_skin", "demon_skin", "demon_skin", "demon_skin" },
    { hp = 50, mana = 3, shards = 3 })
  c.enemies[1].st.pain = 20
  assert(Combat.castSpell(c))           -- 3 Soul Shards : soin 15, DoT 20 au-delà du plafond
  local z = c.stats.zone
  eq(z.warlock_siphon_capped, 1); eq(z.warlock_siphon_dot, 20)
  c.player.res = 2
  local ok = Combat.play(c, 1, 1)
  assert(ok, "Malefic Grasp")
  eq(z.warlock_malefic_shards, 2)
  Combat.endTurn(c)
  eq(z.warlock_malefic_dmg, 40)
  local st = c.stats
  ns.SimExpedition.COMBAT_END.warlock(c, st)
  eq(z.warlock_capped_combats, 1); eq(z.warlock_hp_paid, 0)
end)

test("les enveloppes ne comptent rien pour une autre classe", function()
  local c = Combat.new({ seed = 3, class = "rogue", hp = 60, maxHp = 60, deck = deckOf({ "sinister_strike" }),
    encounter = { "wlb_dummy" }, relics = {}, stats = true })
  c.enemies[1].st.pain = 5
  c.enemies[1].st.malefic = 1
  Combat.tickDot(c, c.enemies[1])
  eq((c.stats.zone or {}).warlock_malefic_dmg, nil)
end)

print(("%d passés, %d échoués"):format(passed, failed))
if failed == 0 then print("ALL PASS") else os.exit(1) end
