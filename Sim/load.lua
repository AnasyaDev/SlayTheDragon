-- Charge l'addon hors du jeu, dans l'ordre exact du TOC, comme le ferait WoW.
-- Usage : local ns = dofile(root .. "/Sim/load.lua")(root)
return function(root)
  root = root or "."
  local ns = {}
  local toc = assert(io.open(root .. "/SlayTheDragon.toc", "r"))
  for line in toc:lines() do
    line = line:gsub("\r", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if line ~= "" and not line:match("^#") and line:match("%.lua$") and not line:match("^UI[\\/]") then
      local path = root .. "/" .. line:gsub("\\", "/")
      local chunk = assert(loadfile(path))
      chunk("SlayTheDragon", ns)
    end
  end
  toc:close()
  -- UI\ est sauté : il appelle l'API WoW (Sim/ui_harness.lua le charge avec des stubs).
  -- Modules réservés à la simulation.
  ns.Bots = dofile(root .. "/Sim/bots.lua")(ns)
  ns.Run = dofile(root .. "/Sim/run.lua")(ns)
  ns.SimExpedition = dofile(root .. "/Sim/expedition.lua")(ns)
  -- Conseils de simulation des zones (Sim/zones/<zone>.lua, facultatif : docs/zones.md) :
  -- return function(ns, Bots, SE) … end — ns.ZoneBots[zone], SE.KIND_SCORE, SE.EFFECT_VALUE, SE.CAMP_ACTION.
  for _, id in ipairs(ns.Zone.ORDER) do
    local path = root .. "/Sim/zones/" .. id .. ".lua"
    local f = io.open(path, "r")
    if f then
      f:close()
      dofile(path)(ns, ns.Bots, ns.SimExpedition)
    end
  end
  -- Conseils de simulation des classes (Sim/classes/<classe>.lua, facultatif), même forme que ceux des zones :
  -- ns.ClassRules[classe].botValue / botSkip, statistiques du rapport (SE.COMBAT_END[classe]).
  local ids = {}
  for id in pairs(ns.Classes) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local path = root .. "/Sim/classes/" .. id .. ".lua"
    local f = io.open(path, "r")
    if f then
      f:close()
      dofile(path)(ns, ns.Bots, ns.SimExpedition)
    end
  end
  return ns
end
