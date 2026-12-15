-- Modèles de familles déjà utilisés dans le client, avec leur propre cadrage.
local _, ns = ...
local E = ns.Art.enemies
local function model(id, source, scale, icon)
  local art = ns.Util.copy(E[source])
  art.scale = scale
  if icon then art.icon = E[icon].icon end
  E[id] = art
end

model("iron_reaper", "harvest_golem", 1.35, "panzor")
model("gravehowl", "vile_fang", 1.3)
model("mirejaw", "wetlands_crocolisk", 1.2)
model("gloomfang", "shadowmaw_panther", 1.25)
model("hollowroot", "swampwalker", 1.35)
model("bog_bud", "swampwalker", 0.7)
model("kilnheart", "volchan", 1.35)
model("ashenwing", "vaelastrasz", 1.4)
