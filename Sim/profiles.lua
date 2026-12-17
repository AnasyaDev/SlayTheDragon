-- Comparaisons par départ. Chaque processus reçoit une tranche de graines (tools/profiles.py).
-- Les choix observés passent tous par les actions du jeu. Aucun changement de note du bot.
if jit and jit.opt then pcall(jit.opt.start, "maxtrace=65535", "maxmcode=262144") end
collectgarbage("setpause", 400)
local ns = dofile("Sim/load.lua")(".")
local X, T = ns.Expedition, ns.Talent
local profiles = {
  career = { mode = "normal", fresh = true, attempts = 12 },
  fresh = { mode = "normal", fresh = true },
  normal = { mode = "normal", share = 100 },
  bare = { mode = "heroic", share = 0 },
  mid = { mode = "heroic", share = 60 },
  mythic = { mode = "mythic", share = 100 },
  veteran = { mode = "heroic", share = 100 },
}
-- without : ajouter, pour chaque spécialisation d'une voie, la même spécialisation sans légendaire
-- (ligne « none_<spec> », légendaire absente : comparaison appariée, mêmes graines).
local function rows(profile, without, only)
  local filter = "," .. only .. ","
  local function matches(class, id)
    return only == "all" or filter:find("," .. class .. ",", 1, true)
      or filter:find("," .. id .. ",", 1, true)
  end
  local list = {}
  if profile.fresh then
    for class in pairs(ns.Classes) do
      if matches(class, "-") then list[#list+1] = { class = class, id = "-" } end
    end
  else
    local seen = {}
    for _, q in pairs(ns.Quests) do
      for _, id in ipairs(q.legendaries) do
        local spec = id == "druid_of_the_moon" and "balance" or q.spec
        local selected = matches(q.class, id)
        if selected then
          list[#list+1] = { class = q.class, id = id, spec = spec, legendary = id }
        end
        local key = q.class .. ":" .. spec
        -- Filtrer les voies avant de dédupliquer leurs témoins (Griffe et Croc
        -- partagent la spécialisation Feral). Accepter aussi un témoin seul.
        if without and not seen[key] and (selected or matches(q.class, "none_" .. spec)) then
          seen[key] = true
          list[#list+1] = { class = q.class, id = "none_" .. spec, spec = spec }
        end
      end
    end
  end
  table.sort(list, function(a,b)
    if a.class == b.class then return a.id < b.id end
    return a.class < b.class
  end)
  return list
end

-- Un compte par graine. Garder la première légendaire obtenue et sa spécialisation.
local function career(opts, attempts, add)
  local base, class = opts.seed, opts.class
  local meta, spec = ns.Meta.new()
  local order = T.tree(class).bot.order
  opts.account, opts.legendary = meta, nil
  for attempt = 1, attempts do
    opts.seed = base + (attempt - 1) * 1000003
    opts.tutorialFight = attempt == 1 and "intro" or nil
    for i = ns.Meta.spent(meta, class) + 1, ns.Meta.talentPoints(meta, class) do
      assert(ns.Meta.learn(meta, class, order[i], spec or T.tree(class).bot.spec))
    end
    local rec, exp = ns.SimExpedition.play(opts)
    assert(exp.result == "won" or exp.result == "lost", "Campagne interrompue "..opts.seed)
    add("attempt", attempt)
    add("level", attempt, ns.Meta.levelOf(meta, class))
    add("zoneReached", attempt, ns.Zone.order(exp.zone))
    add("talentsSpent", attempt, ns.Meta.spent(meta, class))
    if opts.legendary then add("equipped", attempt) end
    ns.Meta.record(meta, exp)
    if not opts.legendary and ns.Meta.heroicOpen(meta) then
      for _, id in ipairs(ns.Quest.stories(class)) do
        if ns.Quest.finished(meta.quests, id) then
          local story = ns.Quests[id]
          opts.legendary, spec = story.legendaries[1], story.spec
          local current = ns.Meta.unlocks(meta, class).spec
          if current and current ~= spec then
            assert(ns.Meta.learn(meta, class, "specialization", spec))
          end
          add("legendary", attempt)
          add("earned", opts.legendary)
          break
        end
      end
      assert(opts.legendary)
    end
    if rec.won then
      add("firstWin", attempt)
      return true
    end
    add("loss", exp.zone)
  end
  return false
end

local function simulate(profile, row, bosses, omit, first, last, seed)
  local opts = { class = row.class, mode = profile.mode, bot = "human", pick = "rated",
    human = { skill = 0.5 }, bosses = bosses, quest = profile.fresh == true, level = 1, zones = 0 }
  if not profile.fresh then
    opts.level, opts.zones, opts.questDone, opts.legendary = 7, 7, 3, row.legendary
    if profile.share > 0 then
      opts.talents, opts.spec = T.fromShare(row.class, profile.share, row.spec)
      assert(opts.spec == row.spec, "Spécialisation absente "..row.id)
    end
  end
  if omit ~= "-" then
    -- Contrefactuel : retirer le talent, sans réaffecter ses points.
    assert(opts.talents and opts.talents[omit], "Talent absent "..row.id.." "..omit)
    opts.talents[omit] = nil
    if omit == "specialization" then opts.spec = nil end
  end
  local counts = {}
  local function add(kind, id, n)
    local key = kind.."\t"..id
    counts[key] = (counts[key] or 0) + (n or 1)
  end
  local function stock(kind, items, gold)
    for _, it in ipairs(items) do
      add(kind.."Offered", it.id)
      if gold >= it.price then add(kind.."Affordable", it.id) end
    end
  end
  local lastShop
  opts.act = function(exp, a)
    -- Photographier la décision réelle du bot, jamais ses simulations de coups.
    local c = exp.combat
    if c and (exp.legend == "perfect_shot" or exp.legend == "druid_of_the_claw") then
      local aim = c.cls.aim
      if a[1] == "spell" then
        local foe = aim and ns.Hunter.petTarget(c)
        local covered = foe and foe.block > 0
        add("spellSpent", aim or c.player.res)
        if covered then add("shotIntoAbsorb", aim) end
      elseif a[1] == "endTurn" then
        add("turnEndResource", aim or c.player.res)
      end
    end
    if exp.phase == "event" and a[1] == "choose" and exp.event.id then
      local ev = ns.Events[exp.event.id]
      if ev.weather then
        add("weatherChoice", exp.zone .. "/" .. ev.choices[a[2]].effects[1][2])
      elseif ev.journey and not ev.arrival then
        add("journeyStarted", exp.zone)
      end
    elseif exp.phase == "reward" and exp.reward.kind == "boss" and a[1] == "leave"
        and ns.Roads.epilogue(exp) then
      add("weatherEnding", exp.zone .. "/" .. exp.weatherChoice)
    end
    if exp.phase == "map" and a[1] == "path" and ns.Roads.gate(exp) then
      add("secretAvailable", exp.zone)
      if a[2] == ns.Roads.gate(exp) then add("secretOpened", exp.zone) end
    elseif exp.phase == "event" and exp.event.offer and a[1] == "choose" then
      local id = exp.event.offer[a[2]]
      if id then add("guardian", exp.zone) add("secretChosen", id)
      else add("secretDeclined", exp.zone) end
    end
    if exp.phase == "reward" and (a[1] == "pickCard" or a[1] == "skipCards") then
      for i,id in ipairs(exp.reward.cards) do
        add("offered", id)
        if a[1] == "pickCard" and i == a[2] then add("picked", id) end
      end
    elseif exp.phase == "start" and (a[1] == "startRelic" or a[1] == "skipStartRelic") then
      for i,id in ipairs(exp.startRelics) do
        add("startRelicOffered", id)
        if a[1] == "startRelic" and i == a[2] then add("startRelicPicked", id) end
      end
    elseif exp.phase == "merchant" then
      -- Une seule observation par étal, avec le budget avant le premier achat ou retrait.
      if lastShop ~= exp.shop then
        lastShop = exp.shop
        stock("shopCard", exp.shop.cards, exp.gold)
        stock("shopRelic", exp.shop.relics, exp.gold)
      end
      if a[1] == "buyCard" then add("shopCardBought", exp.shop.cards[a[2]].id) end
      if a[1] == "buyRelic" then add("shopRelicBought", exp.shop.relics[a[2]].id) end
    end
    return X.act(exp, a)
  end
  for i = first,last do
    opts.seed = seed * 1000003 + i
    if profile.attempts then
      add("runs", "all")
      add("result", career(opts, profile.attempts, add) and "won" or "pending")
    else
      local rec, exp = ns.SimExpedition.play(opts)
      assert(exp.result == "won" or exp.result == "lost", "Campagne interrompue "..opts.seed)
      assert(exp.legend == opts.legendary and exp.mode == opts.mode, "Profil inattendu")
      add("runs", "all")
      add("result", rec.won and "won" or rec.zone)
      for _, id in ipairs(exp.relics) do
        if ns.Relics[id].rarity == "legendary" then
          add("secretEarned", id)
          if rec.won then add("secretVictory", id) end
        end
      end
      for _, fight in ipairs(rec.combats) do
        local category = fight.kind
        if fight.encounter:match("^bell_keeper%+") then category = "belfry"
        elseif fight.encounter:match("^pit_champion%+") then category = "ring"
        elseif fight.encounter:match("^forge_master%+") then category = "forge" end
        if fight.kind == "secret" and fight.won then
          local site = assert(ns.Roads.secrets[exp.secretZone])
          assert(fight.encounter == table.concat(exp.mode == "mythic" and site.mythic or site.group, "+"),
            "Gardien remplacé " .. fight.encounter)
          add("guardianWon", exp.secretZone)
        end
        add("fights", category)
        add("turns", category, fight.turns)
        add("damageTaken", category, fight.hpLost)
        add("healed", category, fight.healed)
        add("netHpLost", category, fight.hpBefore - fight.hpAfter)
        if not fight.won then add("fatalEncounter", fight.encounter) end
        for id in fight.encounter:gmatch("[^+]+") do
          if ns.Enemies[id] and ns.Enemies[id].roadHint then
            add("roadsGroup", fight.encounter)
            if not fight.won then add("roadsDefeat", fight.encounter) end
            break
          end
        end
        if fight.kind == "boss" then
          add("boss", fight.encounter)
          if not fight.won then add("defeat", fight.encounter) end
        end
        for id,n in pairs(fight.zoneStats or {}) do
          if id == "dreadWards" or id == "dreadWardFailed" then add("ward", id, n) end
        end
        for id,n in pairs(fight.drawn) do add("drawn", id, n) end
        for id,n in pairs(fight.played) do add("played", id, n) end
      end
    end
  end
  for key,n in pairs(counts) do
    io.write(row.class, "\t", row.id, "\t", key, "\t", n, "\n")
  end
  io.flush()
end

local profile = assert(profiles[arg[1]])
local selected = rows(profile, arg[8] == "without", arg[2])
assert(#selected > 0, "Aucune voie sélectionnée")
for _, row in ipairs(selected) do
  simulate(profile, row, arg[3], arg[4], tonumber(arg[5]), tonumber(arg[6]), tonumber(arg[7]))
end
