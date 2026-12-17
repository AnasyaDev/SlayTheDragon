-- Travailleur de tools/progression.py. Un départ par ligne, même graine à chaque palier.
if jit and jit.opt then pcall(jit.opt.start, "maxtrace=65535", "maxmcode=262144") end
collectgarbage("setpause", 380)
local ns = dofile("Sim/load.lua")(".")
local X, SE, T = ns.Expedition, ns.SimExpedition, ns.Talent
local function variants(class)
  local list = {}
  for _, q in pairs(ns.Quests) do
    if q.class == class then
      for _, id in ipairs(q.legendaries) do
        list[#list+1] = {id=id, spec=id=="druid_of_the_moon" and "balance" or q.spec}
      end
    end
  end
  table.sort(list,function(a,b) return a.id < b.id end)
  return list
end

local function play(class, mode, profile, i, seed)
  local paths = variants(class)
  local path = paths[1+(i-1)%#paths]
  local leg = profile:sub(1,1)=="L"
  local points = tonumber(profile:sub(2))
  local opts = {class=class, mode=mode, seed=seed, level=7, zones=7, questDone=3, quest=false,
    bot="human", human={skill=0.5}, pick="rated", bosses="mixed", legendary=leg and path.id or nil}
  if points>0 then
    opts.talents,opts.spec = T.fromShare(class, points*100/24, path.spec)
    assert(T.spentIn(opts.talents)==points)
  end
  local earlyCards,earlyRelics = {},{}
  if profile=="B0" then opts.epic = "none" end
  opts.act = function(exp,action)
    local prev=exp.phase
    local ok,why=X.act(exp,action)
    -- Photographier le matériel avant le changement de difficulté. Un deck
    -- final plus fourni peut être une conséquence de la survie à Blackrock.
    if exp.phase=="transit" and prev~="transit" and exp.zone=="stranglethorn" then
      for _,card in ipairs(exp.deck) do earlyCards[#earlyCards+1]=card.id end
      earlyRelics = ns.Util.copyArr(exp.relics)
    end
    if profile=="B0" and (prev~="combat" or exp.phase~="combat") then
      if exp.phase=="merchant" and prev~="merchant" then
        for _,it in ipairs(exp.shop.cards) do
          if ns.Card.isEpic(ns.Cards[it.id]) then it.sold=true end
        end
      end
      for _,inst in ipairs(exp.deck) do assert(not ns.Card.isEpic(ns.Cards[inst.id])) end
    end
    return ok,why
  end
  local rec,exp=SE.play(opts)
  assert(exp.result=="won" or exp.result=="lost")
  assert(exp.mode==mode and exp.legend==opts.legendary)
  local spent=0
  for _,t in ipairs(exp.talents or {}) do spent=spent+t.rank end
  assert(spent==points and (not rec.won or exp.zone=="blackrock"))
  local cards,played,events,fights={},{},{},{}
  for _,card in ipairs(exp.deck) do cards[#cards+1]=card.id end
  local taken,heals,wards,failed=0,0,0,0
  for _,f in ipairs(rec.combats) do
    fights[#fights+1]=f.encounter
    taken,heals=taken+f.hpLost,heals+f.healed
    local z=f.zoneStats or {}
    wards,failed=wards+(z.dreadWards or 0),failed+(z.dreadWardFailed or 0)
    for k,n in pairs(f.played) do played[k]=(played[k] or 0)+n end
  end
  local uses={}
  for k,n in pairs(played) do uses[#uses+1]=k..":"..n end
  for k,v in pairs(rec.events or {}) do events[#events+1]=k..":"..tostring(v) end
  table.sort(uses)
  table.sort(events)
  print(table.concat({mode,profile,class,i,seed,opts.legendary or "-",opts.spec or "-",spent,rec.won and 1 or 0,
    ns.Zone.order(exp.zone),rec.cleared,rec.epicsEnd,rec.won and "-" or rec.combats[#rec.combats].encounter,
    taken,heals,wards,failed,table.concat(cards," "),table.concat(rec.relics," "),table.concat(uses," "),table.concat(events," "),
    table.concat(earlyCards," "),table.concat(earlyRelics," "),table.concat(fights," ")},","))
  io.flush()
end
for line in io.lines(arg[1]) do
  local class, mode, profile, first, last, base = line:match("(%w+) (%w+) (%w+) (%d+) (%d+) (%d+)")
  for i=tonumber(first),tonumber(last) do play(class,mode,profile,i,tonumber(base)*1000003+i) end
  io.flush()
end
