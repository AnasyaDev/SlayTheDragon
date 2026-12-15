-- Transitions jouées une seule fois. L'avance du pilote capture le milieu
-- de l'interpolation, sans attendre la minuterie de secours du harnais.
return function(T)
  local H, check, snap, run = T.H, T.check, T.snap, T.run
  local ns = H.boot(nil)
  local M, C, X, UI = ns.Moments, ns.Controller, ns.Expedition, ns.UI
  local meta = ns.Persist.db.meta
  meta.quests.mage_arcane = 3
  H.slash("")
  assert(C.start("mage", "heroic", 7, "borrowed_hour"))
  local e = C.exp()
  local function advance(dt)
    run(ns.Widgets.driver, "OnUpdate", dt)
    H.advance(dt)
  end
  local function showing(kind)
    return M.banner and M.banner:IsVisible() and M.banner.kind == kind
  end
  local function boss()
    local id = e.map.start[1]
    e.map.nodes[id].kind = "boss"
    assert(C.choose("path:" .. id))
    advance(0.53)
    return e.combat
  end
  local c = boss()
  check("Entrée de VanCleef en héroïque", showing("boss") and not M.banner.card:IsShown() and M.banner.line._text:find("Ambush"))
  snap("moments-boss", true)
  check("Lancement sans attendre l'annonce", C.castSpell() and not showing("boss") and c.player.mana == 5)
  H.settle()
  check("La gerbe du sort disparaît", T.V().spellBtn.burst and not T.V().spellBtn.burst:IsShown())
  UI.close("landing")
  UI.open("flight")
  check("Retour sans rejouer l'arrivée", not showing("boss"))
  C.abandon()
  assert(C.start("mage", "heroic", 17, "borrowed_hour"))
  e = C.exp()
  X.enterZone(e, "blackrock")
  assert(C.choose("continue"))
  for i = 1, 6 do e.beaten[i] = ns.Zone.ORDER[i] end
  e.stats.bosses, e.stats.cleared, e.stats.elites = 6, 55, 4
  c = boss()
  local target
  for _, enemy in ipairs(c.enemies) do if enemy.id == "nefarian" then target = enemy end end
  check("Arrivée du dernier boss", target and showing("boss"))
  for _, enemy in ipairs(c.enemies) do
    if not enemy.boss then ns.Combat.kill(c, enemy) end
  end
  for i = 1, 2 do
    c.events = {}
    ns.Combat.dealDamage(c, c.player, target, target.hp * 5)
    T.V():Render(true)
    for _, ev in ipairs(c.events) do
      if ev.t == "phase" then M.phase(c, target, ev) end
    end
    check("Seuil " .. i .. " de Nefarian", target.mem.phase == i and showing("phase"))
  end
  c.events = {}
  advance(0.54)
  check("Dernière phase annoncée", showing("phase") and M.banner.tag._text == "FINAL PHASE")
  snap("moments-phase", true)
  for _, enemy in ipairs(c.enemies) do if not enemy.dead then ns.Combat.kill(c, enemy) end end
  assert(C.endTurn())
  H.settle()
  assert(C.finishCombat())
  assert(C.choose("leave"))
  advance(0.92)
  check("Victoire en fin de campagne", showing("victory") and UI.step.won and M.banner.title._text:find("Nefarian"))
  check("Bilan avec la classe et la zone", UI.className._text == "Mage" and UI.zone._text:find(ns.Zone.name("blackrock"), 1, true))
  snap("moments-victory", true)
  UI.close("landing")
  check("Atterrissage pendant la présentation", not M.banner:IsShown())
  UI.open("flight")
  check("Le bilan reste disponible", UI.step.won and not M.banner:IsShown())
  -- Exercer le passage combat -> récompense avec les trois vrais objets.
  -- Les compteurs des combats gagnés sont vérifiés dans tests_paths.lua.
  meta.quests.mage_frost = 3
  for i = 1, 3 do
    assert(C.start("mage", "normal", 55 + i))
    e = C.exp()
    local q = e.quest
    assert(q.story == "mage_fire" and q.chapter == i)
    if e.zone ~= q.zone then X.enterZone(e, q.zone) assert(X.act(e, { "continue" })) end
    e.node, e.floor = q.node, e.map.nodes[q.node].floor
    assert(ns.Quest.take(e))
    if i == 3 then
      e.phase = "campfire"
      assert(C.choose("campAction:quest:mage_fire"))
    else
      X.startFight(e, "combat")
      e.combat.tally.story = i == 1 and 1 or 4
      UI.refresh()
    end
    for _, enemy in ipairs(e.combat.enemies) do
      if not enemy.dead then ns.Combat.kill(e.combat, enemy) end
    end
    assert(C.endTurn())
    H.settle()
    check("Attente du bouton Continuer", C.over() == "won" and not showing("chapter"))
    local sounds = #H.sounds
    assert(C.finishCombat())
    advance(0.95)
    local gain = ns.Quest.chapterUnlocks("mage_fire", i)
    local d = ns.Cards[gain.legendary or gain.cards[1]]
    check("Chapitre " .. i .. " et carte obtenue", showing("chapter") and M.banner.card:IsVisible()
      and M.banner.title._text == d.name and M.banner.card._calls.SetAlpha[1] > 0.9 and meta.quests.mage_fire == i)
    check("Son de la récompense " .. i, #H.sounds > sounds
      and H.sounds[#H.sounds] == SOUNDKIT[ns.Art.sounds[d.rarity]])
    snap("moments-chapter-" .. i, true)
    if i == 2 then run(M.banner.panel, "OnMouseDown", "LeftButton") else H.advance(4) end
    check("L'annonce disparaît sans changer d'écran", not M.banner:IsShown() and e.phase == "reward")
    if i == 2 then
      e.reward.cards = { gain.cards[1] }
      sounds = #H.sounds
      check("Son de carte rare au choix", C.choose("pickCard:1") and #H.sounds > sounds
        and H.sounds[#H.sounds] == SOUNDKIT[ns.Art.sounds.rare])
      sounds = #H.sounds
      UI.refresh()
      check("Pas de nouveau son au rafraîchissement", #H.sounds == sounds)
    end
    assert(C.abandon())
  end
  ns.Persist.options().fast = true
  C.arrival = { kind = "chapter", story = "mage_fire", chapter = 1 }
  UI.refresh()
  check("Mode rapide sans bandeau", not M.banner:IsShown() and not C.arrival)
end
