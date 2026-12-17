-- Harnais du Bosquet, du choix de voie à la visée sur les quatre portraits.
return function(T)
  local H, V, check, click, snap = T.H, T.V, T.check, T.clickOption, T.snap
  local ns = H.boot(nil)
  ns.Persist.db.meta.quests.druid_feral = 3
  ns.Persist.db.meta.quests.druid_restoration = 3
  H.slash("")
  ns.Controller.makeSeed = function() return 198 end
  click("class:druid")
  click("legend:druid_of_the_grove")
  click("mode:heroic")
  H.settle()
  local scr = T.UI().current
  check("UG choix de la sixième option et sort de soin", scr.pathIcons[6]:IsShown()
    and table.concat(H.hover(scr.pathIcons[6])):find("Lifeline", 1, true) and #ns.Widgets.truncatedNow() == 0)
  snap("grove-start")
  click("go")
  H.settle()
  local e, map = T.EXP(), T.UI().current
  check("UG carte et compagnons", e.party and map.partyIcons[3]:IsShown())
  check("UG PV du Sélénien sur la carte", table.concat(H.hover(map.partyIcons[3])):find("12 max HP", 1, true))
  ns.PartyView.map(map, e.party, "steppes")
  local hpTip = table.concat(H.hover(map.partyIcons[2]))
  check("UG croissance du Félin entre zones", hpTip:find("19 max HP", 1, true) and hpTip:find("20 next zone", 1, true))
  ns.PartyView.map(map, e.party, "steppes", true)
  local oldTip = table.concat(H.hover(map.partyIcons[2]))
  check("UG croissance conservée sur une ancienne partie", oldTip:find("16 max HP", 1, true)
    and oldTip:find("17 next zone", 1, true))
  ns.PartyView.map(map, e.party, e.zone)
  snap("grove-map")
  local node = e.map.start[1]
  e.map.nodes[node].kind = "combat"
  -- Le scénario d'interception exige le tir du Conjurer de la graine 198.
  local extra = ns.Roads.groups.westfall
  ns.Roads.groups.westfall = nil
  click("path:" .. node)
  ns.Roads.groups.westfall = extra
  H.settle()
  local v, c = V(), ns.Controller.combat()
  local bar = v.partyButtons
  check("UG quatre portraits affichés", bar[1]:IsVisible() and bar[2]:IsVisible()
    and bar[3]:IsVisible() and bar[4]:IsVisible())
  local predicted = ns.Party.preview(c)
  check("UG prévision du groupe", v.partyForecast.hp[4] == predicted.hp[4]
    and v.partyForecast.hp[1] == predicted.hp[1] and #ns.Widgets.truncatedNow() == 0,
    table.concat(ns.Widgets.truncatedNow(), " | "))
  snap("grove-battle")
  c.party[2].hp = 3
  c.player.mana = 3
  v:Render(true)
  H.click(v.spellBtn)
  H.click(v.slotOf[c.enemies[1].uid])
  check("UG le sort à cible alliée attend le choix d'un allié", v.allySpell
    and c.player.mana == 3 and c.party[2].hp == 3)
  H.click(bar[2], "RightButton")
  check("UG clic droit annule la sélection", not v.allySpell and c.player.mana == 3)
  H.click(v.spellBtn)
  ns.PartyView.hover(v, 2)
  check("UG prévision du soin sans mutation", v.partyForecast.hp[2] > v.partyBase.hp[2]
    and c.party[2].hp == 3 and c.player.mana == 3)
  snap("grove-aim")
  ns.PartyView.hover(v, nil)
  local hit, why = H.mouseClick(bar[2])
  check("UG souris sur le portrait", hit, why)
  H.settle()
  check("UG soin du Félin par le sort", c.party[2].hp == 5 and c.player.mana == 2 and not v.allySpell)
  -- Le survol de Stand Guard prédit la redirection sans changer la cible réelle.
  local guard
  for i, card in ipairs(c.hand) do
    if card.id == "druid_of_the_grove_maul" then guard = i break end
  end
  local index
  for j, targets in ipairs(v.partyBase.targets) do if targets[1] == 4 then index = j break end end
  check("UG attaque annoncée sur le joueur", index and v.threat.total == v.partyBase.damage[index][4])
  check("UG Stand Guard en main", guard)
  if guard and index then
    v:StartDrag(v.cards[guard])
    bar[1]._mouseOver = true
    ns.PartyView.hover(v, ns.PartyView.mouseTarget(v))
    check("UG interception prévue avant de valider", v.partyForecast.targets[index][1] == 1
      and not c.party.guard and v.threat.total == 0)
    v:StopDrag(v.cards[guard])
    bar[1]._mouseOver = false
    H.settle()
    check("UG carte glissée sur l'Ours", c.party.guard and c.party[1].block >= 5 and not v.selected)
  end
  local function boost(id, i)
    for k, card in ipairs(c.hand) do
      if card.id == "druid_of_the_grove_" .. id then
        v.justDragged = nil
        H.click(v.cards[k])
        if id == "wild_bond" then
          check("UG aide de ciblage du lien", v.allyPrompt._text:find("Moonkin +3", 1, true))
        end
        H.click(bar[i])
        H.settle()
        return
      end
    end
    error(id)
  end
  c.player.mana = 3
  v:Render(true)
  boost("wild_bond", 2)
  boost("oak_ward", 1)
  check("UG bonus de groupe visibles", bar[2].buffs:IsVisible() and bar[2].buffs._text == "Bond +7"
    and bar[1].buffs:IsVisible() and bar[1].buffs._text == "Ward +2"
    and table.concat(H.hover(bar[2])):find("+7 damage", 1, true)
    and table.concat(H.hover(bar[1])):find("Absorb next turn", 1, true))
  snap("grove-buffs")
  c.party[1].dead, c.party[1].hp, c.party[1].block, c.party.guard = true, 0, 0, nil
  c.player.hp = c.player.hp - 6
  v:Render(true)
  snap("grove-fallen")
  check("UG le portrait grisé annonce le retour", table.concat(H.hover(bar[1])):find("Returns next zone", 1, true))
  local k
  for i, card in ipairs(c.hand) do
    if card.id == "druid_of_the_grove_thick_hide" then k = i break end
  end
  check("UG carte de soutien", k)
  if k then
    local hp = c.player.hp
    v.justDragged = nil
    H.click(v.cards[k])
    H.click(bar[1])
    check("UG ne peut pas ressusciter un mort", c.party[1].dead and v.selected == k)
    H.click(bar[4])
    H.settle()
    check("UG la carte de soutien vise aussi le Druide", c.player.hp > hp and c.player.block >= 2)
  end
  -- Le groupe prêté ne montre que les places prévues pour le chapitre.
  ns.Party.init(c, { members = { false, true, false } })
  v:Render(true)
  check("UG prêt du Félin seul", not bar[1]:IsShown() and bar[2]:IsShown()
    and not bar[3]:IsShown() and bar[4]:IsShown())
  c.party = nil
  v:Render(true)
  check("UG disparition du groupe sans reliquat", not bar[2]:IsShown() and not bar[4]:IsShown()
    and not v.allyPrompt:IsShown() and not v.partyForecast)
  e.phase, e.combat, e.reward = "reward", nil, { kind = "elite", cardsDone = true }
  e.quest = { story = "druid_restoration", chapter = 3, status = "failed", failedAt = e.stats.combats }
  ns.UI.refresh()
  H.settle()
  check("UG objectif manqué annoncé à la victoire", T.UI().current.bubble:IsVisible()
    and ns.Controller.step().after:find("Retry next expedition", 1, true))
  e.stats.combats = e.stats.combats + 1
  check("UG message de l'objectif absent au combat suivant", not ns.Controller.step().after)
end
