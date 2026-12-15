-- Les sept dilemmes, avec le rappel de la règle et le dénouement au boss.
return function(T)
  local H, click, check = T.H, T.clickOption, T.check
  local ns = H.boot(nil)
  local X = ns.Expedition
  for i, zone in ipairs(ns.Zone.ORDER) do
    if i > 1 then ns = H.boot(nil) X = ns.Expedition end
    H.slash("")
    ns.Controller.makeSeed = function() return 55 end
    click("class:warrior")
    click("go")
    local e, ui = T.EXP(), T.UI()
    e.weatherZone = zone
    if i > 1 then
      X.enterZone(e, zone)
      ui.refresh()
      H.settle()
      click("continue")
    end
    local first = e.map.start[1]
    e.node, e.floor = e.map.nodes[first].next[1], 2
    e.path = { first, e.node }
    X.leaveNode(e)
    ui.refresh()
    H.settle()
    check("Phénomène de " .. zone, ui.step.weather and T.option("choose:3")
      and #ns.Widgets.truncatedNow() == 0)
    T.snap("weather-" .. zone, true)
    click("choose:" .. (i % 2 + 1))
    H.settle()
    check("Réponse de " .. zone, ui.step.after and #ns.Widgets.truncatedNow() == 0)
    if i == 2 then T.snap("weather-answer", true) end
    click("leave")
    H.settle()
    local rule = ns.Roads.phenomenon(e)
    check("Règle de " .. zone, ui.step.phenomenon == rule and rule.rule
      and table.concat(H.hover(ui.phenomenon)):find(rule.text, 1, true)
      and #ns.Widgets.truncatedNow() == 0)
    T.run(ui.phenomenon, "OnLeave")
    if i == 2 then T.snap("weather-map", true) end
    while e.map.nodes[e.node].kind ~= "boss" do
      e.node = e.map.nodes[e.node].next[1]
      e.path[#e.path + 1] = e.node
    end
    e.floor = e.map.nodes[e.node].floor
    X.startFight(e, "boss")
    for _, foe in ipairs(e.combat.enemies) do ns.Combat.kill(e.combat, foe) end
    assert(X.act(e, { "endTurn" }))
    ui.refresh()
    H.settle()
    check("Dénouement de " .. zone, ui.step.epilogue == rule.ending and ui.current.epilogue:IsVisible()
      and #ns.Widgets.truncatedNow() == 0)
    if i == 2 then T.snap("weather-ending", true) end
  end
end
