-- Vérifie le contrat entre l'annonce de la carte, le bandeau, l'intention et la victoire.
return function(T)
  local H, check = T.H, T.check
  local ns = H.boot(nil)
  local UI, X, C = ns.UI, ns.Expedition, ns.Controller
  H.slash("")
  for _, mode in ipairs({ "normal", "mythic" }) do
    local exp = X.new({ seed = 193, zone = "blackrock", mode = mode, bosses = "alternate", quest = false, class = "mage" })
    ns.Persist.db.current = exp
    UI.refresh()
    H.settle()
    local boss = exp.map.nodes[#exp.map.nodes]
    local tip = table.concat(H.hover(T.button("path:" .. boss.id)), " ")
    if mode == "mythic" then
      check("Carte mythique et Dread Ward", tip:find(ns.Mythic.text, 1, true)
        and tip:find(ns.Mythic.shield(exp.zone) .. " Absorb", 1, true)
        and tip:find(ns.Mythic.bossHealth(exp.zone, exp.bossId) .. "% HP", 1, true) and tip:find(ns.Mythic.elite .. "% HP", 1, true)
        and table.concat(H.hover(UI.keystone)):find(ns.Mythic.text, 1, true), tip)
    else
      check("Carte normale sans pouvoir supplémentaire", tip:find("Ashenwing", 1, true)
        and not tip:find("Ash Tide", 1, true) and not tip:find("Dread Ward", 1, true), tip)
    end
  end
  for _, zone in ipairs(ns.Zone.ORDER) do
    local exp = X.new({ seed = 193, mode = "heroic", bosses = "alternate", quest = false, class = "mage" })
    ns.Persist.db.current = exp
    local id = ns.Encounters[zone].boss[2][1]
    local chief, rule = ns.Enemies[id], ns.Heroic.rule(zone, id)
    if zone ~= exp.zone then
      X.enterZone(exp, zone)
      UI.refresh()
      check(id .. " au passage de zone", UI.step.text:find(chief.name, 1, true))
      assert(C.choose("continue"))
    else
      UI.refresh()
    end
    H.settle()
    local boss = exp.map.nodes[#exp.map.nodes]
    local button = T.button("path:" .. boss.id)
    local tip = table.concat(H.hover(button), " ")
    local icon = ns.Art.enemies[id].icon.tga:lower()
    check(id .. " carte et portrait", UI.step.bossName == chief.name and tip:find(chief.name, 1, true)
      and button.icon._texture:lower():find(icon, 1, true) and ns.Skin.icons[icon], tip)
    check(id .. " stratégie et pouvoir héroïque", tip:find(ns.Bosses.tips[id], 1, true)
      and tip:find(rule.name, 1, true) and table.concat(H.hover(UI.keystone)):find(rule.name, 1, true), tip)
    if zone == "blackrock" then
      for i = 1, 6 do exp.beaten[i] = ns.Zone.ORDER[i] end
      exp.stats.bosses = 6
      T.snap("boss-ashenwing-map", true)
    end
    local node = exp.map.start[1]
    exp.map.nodes[node].kind = "boss"
    assert(C.choose("path:" .. node))
    H.settle()
    local c = exp.combat
    local foe = c.enemies[1]
    local slot = T.V().slotOf[foe.uid]
    check(id .. " intention", foe.id == id and table.concat(H.hover(slot.intent)):find(rule.name, 1, true))
    check(id .. " bandeau", UI.zone._text:find(rule.name, 1, true), UI.zone._text)
    if zone == "blackrock" then
      T.snap("boss-ashenwing", true)
      for k = 1, 2 do
        ns.Combat.dealDamage(c, c.player, foe, foe.maxHp * 2)
        T.V():Render(true)
        ns.Moments.phase(c, foe, { n = k, name = chief.phases[k].name })
        check("Ashenwing phase " .. k, ns.Moments.banner.title._text == chief.phases[k].name)
      end
      ns.Combat.kill(c, foe)
      assert(C.endTurn())
      H.settle()
      assert(C.finishCombat())
      assert(C.choose("leave"))
      check("Victoire contre Ashenwing", UI.step.won and UI.step.text:find("Ashenwing", 1, true)
        and ns.Moments.banner.title._text:find("Ashenwing", 1, true), UI.step.text)
    end
  end
end
