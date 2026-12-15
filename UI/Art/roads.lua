-- Réemploi des modèles de la zone. Le portrait, l'échelle et la tactique
-- appartiennent au nouvel ennemi et ne modifient jamais son modèle d'origine.
local _, ns = ...
local A = ns.Art
for id, def in pairs(ns.Enemies) do
  if def.roadHint then
    local entry = ns.Util.copy(A.enemies[def.modelSource])
    entry.scale = (entry.scale or 1) * (def.elite and 1.12 or 0.94)
    A.enemies[id] = entry
    A.enemyTraits[id] = { { name = "Tactics", text = def.roadHint } }
  end
end
