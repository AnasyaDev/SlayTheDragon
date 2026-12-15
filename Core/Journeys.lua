-- Rencontres en deux temps. La suite appartient à l'expédition, contrairement
-- aux histoires à drapeaux de compte. Voir docs/rencontres-liees.md.
local _, ns = ...
local X, Z = ns.Expedition, ns.Zone
local J = { enabled = true }
ns.Journeys = J

-- Une amorce au plus par zone. Ne jamais promettre une suite hors parcours
-- dans les simulations tronquées (zone, maxzone) ou les tests.
X.CONDITIONS.journey = {
  test = function(exp, last)
    local s = exp.zs and exp.zs[exp.zone]
    return exp.journeys and J.enabled and not (s and s.journey)
      and (not exp.lastZone or Z.order(exp.lastZone) >= Z.order(last))
  end,
  text = function() return "The road ends too soon." end,
}
X.CONDITIONS.journeyClass = {
  test = function(exp, class) return exp.class == class end,
  text = function(class) return "Requires " .. ns.Classes[class].name .. "." end,
}

-- Seuls les identifiants sont enregistrés. Les tirages de la suite se font
-- une seule fois à son ouverture, avec la classe et le deck alors en jeu.
X.EFFECTS.journey = {
  apply = function(exp, e)
    local id = e[2]
    X.zoneState(exp).journey = id
    local s = X.zoneState(exp, ns.Events[id].zone)
    s.arrivals = s.arrivals or {}
    s.arrivals[#s.arrivals + 1] = id
  end,
}

-- Passage après l'annonce de zone, avant la première étape. Plusieurs
-- décisions antérieures peuvent se dénouer ici, dans l'ordre des choix.
function J.arrive(exp)
  local s = exp.zs and exp.zs[exp.zone]
  local queue = s and s.arrivals
  while queue and #queue > 0 do
    local id = table.remove(queue, 1)
    local ev = ns.Events[id]
    if ev and ev.arrival and ev.zone == exp.zone and not exp.seenEvents[id] then
      X.openEvent(exp, id)
      return
    end
  end
  exp.phase = "map"
end

-- Le marchand secouru ouvre un étal supplémentaire. Son offre est figée
-- comme en boutique. Le service de retrait garde son tarif ordinaire.
X.EFFECTS.roadShop = {
  apply = function(exp, e, roll, ctx)
    ctx.follow = { kind = "roadShop", discount = e[2] }
  end,
}
function J.discount(shop, discount)
  shop.discount = discount
  for _, items in ipairs({ shop.cards, shop.relics, shop.potions }) do
    for _, it in ipairs(items) do
      it.price = math.max(1, math.floor(it.price * (100 - discount) / 100 + 0.5))
    end
  end
end
