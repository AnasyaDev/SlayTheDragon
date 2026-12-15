-- Un chemin par site, dont un avec l'icône du phénomène et la quête voisine.
return function(T)
  local H, check, click = T.H, T.check, T.clickOption
  for _, seed in ipairs({ 12, 72, 127, 116 }) do
    local ns = H.boot(nil)
    if seed ~= 12 then
      ns.Meta.classState(ns.Persist.db.meta, "mage").heroicWins = 1
      ns.Persist.db.meta.quests.warlock_demonology = 3
    end
    H.slash("")
    ns.Controller.makeSeed = function() return seed end
    click("class:warrior")
    if seed ~= 12 then click("mode:mythic") end
    click("go")
    local e, ui = T.EXP(), T.UI()
    ns.Expedition.enterZone(e, e.secretZone)
    ui.refresh()
    H.settle()
    click("continue")
    H.settle()
    local first = e.map.start[1]
    e.node, e.floor = e.map.nodes[first].next[1], 2
    e.path = { first, e.node }
    ui.refresh()
    H.settle()
    local gate = ns.Roads.gate(e)
    local key = "path:" .. tostring(gate)
    check("Entrée de " .. e.zone, gate and T.option(key) and ui.step.secret and ui.phenomenon:IsVisible()
      and table.concat(H.hover(ui.phenomenon)):find(ui.step.phenomenon.name, 1, true))
    check("Infobulle du gardien", table.concat(H.hover(T.button(key))):find("Secret path", 1, true))
    T.run(T.button(key), "OnLeave")
    H.settle()
    if seed == 12 then T.snap("roads-map", true) end
    click(key)
    H.settle()
    check("Choix de " .. e.zone, ui.step.kind == "event" and T.option("choose:1").item.id == e.event.offer[1]
      and T.option("choose:2").item.id == e.event.offer[2] and #ns.Widgets.truncatedNow() == 0)
    for _, mob in ipairs(ns.Roads.guardians(e)) do
      check("Préchargement de " .. mob, ns.Scene.preloads[mob] ~= nil)
    end
    local escort = ns.Roads.secrets[e.zone].escort
    check("Escorte annoncée en Mythique uniquement", (ui.step.text:find(ns.Enemies[escort].name, 1, true) ~= nil)
      == (seed ~= 12))
    if seed == 116 then
      check("Bonus de la lanterne avant le défi", ui.step.text:find("lantern adds 7", 1, true))
      T.snap("roads-belfry-mythic", true)
    else
      T.snap("roads-" .. e.zone, true)
    end
    click("choose:1")
    H.settle()
    check("Combat de " .. e.zone, e.combat and e.combat.enemies[1].id == ns.Roads.secrets[e.zone].group[1]
      and ui.phenomenon:IsVisible() and #ns.Widgets.truncatedNow() == 0)
    if seed == 12 then T.snap("roads-fight", true) end
  end
end
