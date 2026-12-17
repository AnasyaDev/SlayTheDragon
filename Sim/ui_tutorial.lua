-- Le premier tour via les vrais boutons et les coordonnées résolues du rendu.
return function(T)
  local H, Frame, R, check = T.H, T.Frame, T.R, T.check
  local left, bottom = Frame.GetLeft, Frame.GetBottom
  Frame.GetLeft = function(f) local r = R.rect(f) return r and r[1]/f:GetEffectiveScale() end
  Frame.GetBottom = function(f) local r = R.rect(f) return r and r[2]/f:GetEffectiveScale() end

  local function face(o, id)
    local icon = o.guide.portrait
    assert(icon:IsVisible() and icon:GetTexture():find("anazdormi_" .. id .. ".tga", 1, true))
    local file = assert(io.open(T.root .. "/Media/anazdormi_" .. id .. ".tga", "rb"))
    assert(file:seek("end") == 18 + 128*128*4)
    file:close()
  end
  for _, class in ipairs({"warlock", "warrior", "mage", "priest", "rogue", "hunter", "druid"}) do
    local ns = H.boot(nil, true)
    local O, UI, C = ns.TutorialOverlay, ns.UI, ns.Controller
    C.makeSeed = function() return 11 end
    H.taxi = true
    H.fire("PLAYER_CONTROL_LOST")
    H.advance(10)
    local function stage(key, shot)
      H.settle()
      assert(O.page and O.page.key == key, class .. " attend " .. key .. ", reçu " .. tostring(O.page and O.page.key) .. " / " .. tostring(C.db().tutorial.phase))
      local r = O.rect
      assert(r[3] > r[1] and r[4] > r[2] and r[1] ~= 170, "Zone absente " .. key)
      local g, b = R.rect(O.guide), R.rect(UI.content)
      local scale = UI.content:GetEffectiveScale()
      assert(g[1] >= b[1] and g[3] <= b[3] and g[2] >= b[2] and g[4] <= b[4], "Parchemin hors cadre")
      assert(g[3] <= b[1]+r[1]*scale or g[1] >= b[1]+r[3]*scale or
        g[2] >= b[4]-r[2]*scale or g[4] <= b[4]-r[4]*scale, "Focus masqué " .. key)
      if class == "warlock" and shot then T.snap("guide-" .. shot, true) end
      assert(#ns.Widgets.truncatedNow() == 0, "Texte tronqué " .. key)
    end
    local function advance() H.click(O.guide.next) end
    stage("welcome","welcome")
    assert(O.shades[1]:IsVisible())
    face(O, 1)
    if class == "warlock" then
      H.click(UI.helpButton)
      stage("help")
      advance()
      stage("welcome")
      UI.toggleOptions()
      assert(not O.page)
      T.snap("guide-options", true)
      H.click(UI.optionsClose)
    end
    advance()
    stage("classes")
    T.clickOption("class:" .. class)
    stage("profile","profile")
    advance()
    stage("go")
    T.clickOption("go")
    stage("map","map")
    advance()
    stage("paths","paths")
    T.clickOption("path:" .. T.EXP().map.start[1])
    local v = T.V()
    for _, key in ipairs({"enemies","intent","health","mana"}) do
      stage(key,key)
      advance()
    end
    local function play(key)
      stage(key,key)
      local i = assert(O.page.index)
      local target = C.handInfo(i).needsTarget
      H.click(v.cards[i])
      if target then
        stage(key,key .. "-aim")
        assert(O.page.aim)
        H.click(v.slotOf[C.combat().enemies[1].uid])
      else
        H.click(v.cards[i])
      end
    end
    play("attack")
    if class == "warlock" then
      H.taxi = false
      H.fire("PLAYER_CONTROL_GAINED")
      H.advance(0.5)
      assert(not UI.isShown() and not O.host:IsVisible())
      H.taxi = true
      H.fire("PLAYER_CONTROL_LOST")
      stage("guard")
      check("Atterrissage puis reprise après l'attaque", not UI.recap:IsVisible())
      ns = H.boot(ns.Save.copy(C.db()), true)
      O, UI, C = ns.TutorialOverlay, ns.UI, ns.Controller
      H.slash("")
      H.advance(10)
      v = T.V()
      stage("guard")
      check("Rechargement pendant le combat", C.combat().enemies[1].id == "time_echo")
    end
    play("guard")
    stage("class","class")
    advance()
    for i = 1, #ns.Tutorial.classes[class].plays do play("practice") end
    stage("turn","turn")
    H.click(v.endTurn)
    stage("observe","observe")
    advance()
    stage("free")
    advance()
    H.settle()
    check(class .. " : fin du guidage au deuxième tour", not O.page and C.combat().round == 2)
    ns.Combat.kill(C.combat(), C.combat().enemies[1])
    C.endTurn()
    H.settle()
    H.click(v.banner.button)
    stage("gold","gold")
    face(O, 2)
    H.click(UI.current.goldBag)
    stage("cards","cards")
    advance()
    stage("skipCards","leave")
    H.click(UI.current.leave)
    H.settle()
    check(class .. " : récompense passée", UI.step.kind == "map" and not C.db().tutorial.general)
  end
  local ns = H.boot(nil, true)
  local UI, O, C = ns.UI, ns.TutorialOverlay, ns.Controller
  H.slash("")
  H.advance(0.16)
  T.run(ns.Widgets.driver, "OnUpdate", 0.16)
  check("Fondu à mi-course", O.host._calls.SetAlpha[1] > 0 and O.host._calls.SetAlpha[1] < 1)
  H.settle()
  H.click(O.guide.skip)
  check("Passer coupe le guide automatique", not O.page and not C.db().tutorial.enabled)
  H.click(UI.helpButton)
  check("Aide à la demande après Skip", O.page.key == "help")
  H.click(O.guide.next)
  UI.toggleOptions()
  UI.optionChecks[6]:SetChecked(true)
  H.click(UI.optionChecks[6])
  H.click(UI.replayGuide)
  check("Rejeu et animations réduites", O.page.key == "welcome" and O.host._calls.SetAlpha[1] == 1
    and not O.host:GetScript("OnUpdate"))
  T.clickOption("class:priest")
  T.clickOption("go")
  local e = C.exp()
  T.clickOption("path:" .. e.map.start[1])
  H.settle()
  local c = C.combat()
  ns.Meta.classState(C.db().meta, e.class).xp = 95
  e.stats.cleared = 1
  ns.Combat.dealDamage(c, c.enemies[1], c.player, c.player.maxHp + 20)
  assert(C.endTurn())
  H.settle()
  assert(C.finishCombat())
  H.settle()
  for _, key in ipairs({"death","xp","level","point"}) do
    if key == "death" then face(O, 5) end
    assert(O.page and O.page.key == key, "Bilan " .. key)
    T.snap("guide-" .. key, true)
    H.click(O.guide.next)
    H.settle()
    if key == "xp" then
      ns = H.boot(ns.Save.copy(C.db()), true)
      UI, O, C = ns.UI, ns.TutorialOverlay, ns.Controller
      H.slash("")
      H.settle()
    end
  end
  check("Bilan de défaite, reprise et talent disponible", not O.page and T.option("ui:talents")
    and C.db().tutorial.seen.firstPoint)
  T.clickOption("ui:new")
  assert(not O.page)
  C.db().options.fast = true
  C.db().options.reducedGuide = false
  C.db().meta.quests.warlock_demonology = 3
  T.clickOption("class:warlock")
  check("Première légendaire obtenue et mode rapide", O.page.key == "legendary" and not O.host:GetScript("OnUpdate"))
  face(O, 6)
  T.snap("guide-legendary", true)
  H.click(O.guide.next)
  T.clickOption("mode:heroic")
  T.clickOption("go")
  check("Premier héroïque", O.page.key == "heroic")
  UI.toggleOptions()
  local active = C.exp()
  H.click(UI.replayGuide)
  check("Rejeu différé sans abandon", C.db().tutorial.pending and C.exp() == active and not O.page)
  C.abandon()
  T.clickOption("ui:new")
  check("Retour au guide après l'expédition", O.page.key == "welcome")
  local old = ns.Save.copy(C.db())
  old.tutorial = nil
  ns = H.boot(old, true)
  H.slash("")
  H.settle()
  check("Accueil automatique sur un ancien compte", ns.TutorialOverlay.page.key == "welcome"
    and ns.TutorialOverlay.guide.skip:IsVisible())
  old.tutorial = { enabled = false, classes = {}, seen = {} }
  ns = H.boot(old, true)
  H.slash("")
  H.settle()
  check("Accueil des comptes désactivés en 0.5.0", ns.TutorialOverlay.page.key == "welcome")
  H.click(ns.TutorialOverlay.guide.skip)
  ns = H.boot(ns.Save.copy(ns.Controller.db()), true)
  H.slash("")
  H.settle()
  check("Refus conservé après reconnexion", not ns.TutorialOverlay.page and ns.UI.helpButton:IsVisible()
    and not ns.Controller.db().tutorial.enabled)
  -- Découvertes sur les écrans réels. Seul le type de la case de départ
  -- est forcé pour tester chaque scène sans dépendre de la génération.
  local function discovery(key)
    H.advance(4)
    check("Découverte de " .. key, O.page and O.page.key == key and O.rect[1] ~= 170
      and #ns.Widgets.truncatedNow() == 0, O.page and O.page.key)
    if key == "elite" or key == "boss" or key == "mythic" then face(O, 3) end
    if key == "secret" then face(O, 4) end
    T.snap("guide-" .. key, true)
    H.click(O.guide.next)
    UI.refresh()
    H.settle()
    check("Aucun doublon pour " .. key, not O.page or O.page.key ~= key)
  end
  local function start()
    ns = H.boot(nil, true)
    UI, O, C = ns.UI, ns.TutorialOverlay, ns.Controller
    C.db().tutorial.phase = nil
    C.db().tutorial.classes.warrior = true
    H.slash("")
    assert(C.start("warrior", "normal", 12))
    e = C.exp()
  end
  for _, kind in ipairs({"campfire", "merchant", "elite", "boss"}) do
    start()
    local node = e.map.start[1]
    e.map.nodes[node].kind = kind
    T.clickOption("path:" .. node)
    discovery(kind == "campfire" and "camp" or kind)
    H.click(UI.helpButton)
    check("Aide contextuelle " .. kind, O.page and O.page.title == ns.Tutorial.help[UI.step.kind][2])
    H.click(O.guide.next)
  end
  start()
  e.potions[2] = "mana_potion"
  UI.refresh()
  discovery("potion")
  ns.Expedition.enterZone(e, e.secretZone)
  UI.refresh()
  T.clickOption("continue")
  discovery("weather")
  local first = e.map.start[1]
  e.node, e.floor = e.map.nodes[first].next[1], 2
  e.path = {first, e.node}
  UI.refresh()
  discovery("secret")
  ns = H.boot(nil, true)
  UI, O, C = ns.UI, ns.TutorialOverlay, ns.Controller
  C.db().tutorial.phase = nil
  C.db().meta.quests.warlock_demonology = 3
  ns.Meta.classState(C.db().meta, "mage").heroicWins = 1
  H.slash("")
  assert(C.start("warlock", "mythic", 42))
  discovery("mythic")
  ns = H.boot(nil, true)
  UI, O, C = ns.UI, ns.TutorialOverlay, ns.Controller
  C.db().tutorial.phase = nil
  H.slash("")
  assert(C.start("warlock", "normal", 21))
  e = C.exp()
  e.map.nodes[e.map.start[1]].kind = "quest"
  T.clickOption("path:" .. e.map.start[1])
  H.settle()
  check("Rencontre de quête", O.page and O.page.key == "quest")
  O.guide._mouseOver = true
  H.advance(10)
  check("La lecture suspend la disparition", O.page and O.page.key == "quest")
  O.guide._mouseOver = false
  H.advance(2)
  check("Fin automatique d'une découverte", C.db().tutorial.seen.quest and not O.page)
  Frame.GetLeft, Frame.GetBottom = left, bottom
end
