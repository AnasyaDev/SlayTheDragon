return function(T)
  local H, check, click = T.H, T.check, T.clickOption
  local ns = H.boot(nil)
  local title = ns.ZoneView.wardTitle("swamp", "hollowroot")
  check("Dégâts annoncés uniquement pour le boss renforcé", title:find(
    ("Boss attacks deal %d%% damage"):format(ns.Mythic.damage.hollowroot), 1, true)
    and not ns.ZoneView.wardTitle("swamp", "somnus"):find("Boss attacks", 1, true))
  local db = ns.Persist.db
  db.meta.quests.warlock_demonology = 3
  H.slash("")
  check("Mythique bloqué après la seule légendaire", T.option("mode:mythic").disabled
    and table.concat(H.hover(T.button("mode:mythic"))):find("Win a Heroic expedition", 1, true))
  ns.Meta.classState(db.meta, "mage").heroicWins = 1
  click("class:warlock")
  click("legend:legion_call")
  click("mode:mythic")
  H.settle()
  local ui = T.UI()
  local last
  for i,b in ipairs(ui.current.modeButtons) do
    local rect = T.R.rect(b)
    check("Difficulté " .. i, b:IsVisible() and (not last or last < rect[1]))
    last = rect[3]
  end
  check("Mythique disponible sur un autre personnage", ui.current.go:GetText() == "Start Mythic"
    and T.option("mode:mythic").selected and #ns.Widgets.truncatedNow() == 0)
  T.snap("mythic-start", true)
  ns.Controller.makeSeed = function() return 7 end
  click("go")
  H.settle()
  local exp = T.EXP()
  check("Carte mythique", exp.mode == "mythic" and exp.legend == "legion_call"
    and ui.current.title:GetText():find("Mythic", 1, true))
  local node = exp.map.start[1]
  exp.map.nodes[node].kind = "boss"
  click("path:" .. node)
  H.settle()
  local c, v = exp.combat, T.V()
  check("Garde annoncée", v.threat.ward:IsVisible() and v.threat.ward.label:GetText():find("Ward on turn"))
  for i = 1, ns.Mythic.interval - 1 do assert(ns.Controller.endTurn()) H.settle() end
  local target = ns.Mythic.target(c)
  check("Garde activée", v.threat.ward.label:GetText():find("Break") and target
    and table.concat(H.hover(v.slotOf[target.uid].intent)):find("Dread Ward", 1, true)
    and table.concat(H.hover(v.threat.ward)):find("Absorb", 1, true))
  T.snap("mythic-ward", true)
  ns.Combat.dealDamage(c, c.player, target, target.block)
  v:Render(true)
  check("Garde détruite", v.threat.ward.label:GetText():find("Ward broken", 1, true)
    and #ns.Widgets.truncatedNow() == 0)
end
