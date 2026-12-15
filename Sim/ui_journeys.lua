-- Le chariot bleu, du premier choix jusqu'au retour sur la carte de Duskwood.
return function(T)
  local H, UI, click, check, snap = T.H, T.UI, T.clickOption, T.check, T.snap
  local ns = H.boot(nil)
  H.slash("")
  ns.Controller.makeSeed = function() return 55 end
  click("class:warrior")
  click("go")
  local exp, X = T.EXP(), ns.Expedition
  local id = exp.map.start[1]
  exp.map.nodes[id].kind = "event"
  exp.gold = 120
  for _, other in ipairs(X.eventPool(exp)) do
    if other ~= "road_cart" then exp.seenEvents[other] = true end
  end
  click("path:" .. id)
  H.settle()
  check("Chariot bleu · quatrième choix du Guerrier", UI().step.title == "The Blue Cart"
    and T.option("choose:4") and #ns.Widgets.truncatedNow() == 0)
  snap("journey-cart")
  click("choose:4")
  click("leave")
  X.enterZone(exp, "duskwood")
  UI().refresh()
  H.settle()
  click("continue")
  H.settle()
  check("Chariot bleu · le marchand revient avant la première étape", exp.event.id == "road_cart_stall"
    and UI().step.speaker == "Westfall Trader" and not UI().dots[1]:IsVisible()
    and #ns.Widgets.truncatedNow() == 0)
  snap("journey-stall")
  click("choose:1")
  H.settle()
  check("Chariot bleu · remise annoncée et prix du moteur", UI().current.discount:IsVisible()
    and UI().step.discount == 25 and T.option("buyCard:1").price == exp.shop.cards[1].price
    and #ns.Widgets.truncatedNow() == 0)
  snap("journey-shop")
  click("leave")
  H.settle()
  check("Chariot bleu · carte intacte", UI().step.kind == "map" and #exp.path == 0 and not exp.node)
end
