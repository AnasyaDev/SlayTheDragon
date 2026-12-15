-- Bilan de défaite : événements réels, rechargement, retour aux résultats.
return function(T)
  local H, check, click = T.H, T.check, T.clickOption
  local ns = H.boot(nil)
  local C = ns.Controller
  ns.Persist.db.meta.quests.druid_restoration = 3
  ns.Meta.classState(ns.Persist.db.meta, "druid").xp = ns.Meta.XP_LEVELS[2]
  H.slash("")
  check("Bilan inaccessible au départ", not C.choose("ui:defeat"))
  assert(C.start("druid", "heroic", 198, "druid_of_the_grove"))
  local e = C.exp()
  local node = e.map.start[1]
  e.map.nodes[node].kind = "combat"
  click("path:" .. node)
  H.settle()
  local c = e.combat
  c.party[2].hp = 3
  assert(C.castSpell(2))
  H.settle()
  local a = ns.Combat.legalPlays(c)[1]
  assert(C.play(unpack(a)))
  H.settle()
  check("Une action refusée ne compte pas", not C.play(999) and #e.review.actions == 2)
  check("Le suivi reste sérialisable", ns.Save.validate(ns.Persist.db))
  ns = H.boot(ns.Save.copy(ns.Persist.db))
  H.slash("")
  H.settle()
  C = ns.Controller
  e, c = C.exp(), C.combat()
  check("Le bilan survit à la reprise", #e.review.actions == 2 and e.review.casts == 1 and e.review.variants == 1)
  c.player.potions[1] = "mana_potion"
  assert(C.usePotion(1))
  H.settle()
  for i = 1, 3 do
    c.player.mana = 3
    a = ns.Combat.legalPlays(c)[1]
    assert(C.play(unpack(a)))
    H.settle()
  end
  -- Les pertes alliées sont distinctes des dommages du soigneur.
  local enemy = c.enemies[1]
  ns.Combat.kill(c, c.party[2])
  c.player.hp, c.player.block = 21, 4
  ns.Combat.dealDamage(c, enemy, c.player, 7)
  ns.Combat.dealDamage(c, enemy, c.player, 8)
  ns.Combat.dealDamage(c, enemy, c.player, 5)
  ns.Combat.dealDamage(c, enemy, c.player, 9)
  assert(C.endTurn())
  H.settle()
  check("Défaite avant le bilan", C.over() == "lost" and not C.choose("ui:defeat"))
  assert(C.finishCombat())
  H.settle()
  check("Consultation facultative après la défaite", T.currentKind() == "end" and T.option("ui:defeat"))
  local talents = T.R.rect(T.button("ui:talents"))
  local review = T.R.rect(T.button("ui:defeat"))
  check("Accès visible avec les quatre boutons", talents[3] < review[1] and review[3] < T.R.rect(T.button("ui:new"))[1])
  T.snap("defeat-end", true)
  click("ui:defeat")
  H.settle()
  local s, v = ns.UI.step, ns.UI.current
  check("Page de défaite et coup fatal", s.kind == "defeat" and #s.hits == 4 and s.hits[1].absorbed == 4
    and s.hits[4].damage == 9 and s.hits[4].before == 5 and v.turn:GetText():find("4 overkill", 1, true)
    and v.hits[4].shade:IsVisible())
  check("Bosquet avec sort, cartes et compagnon", #s.actions == 6 and s.casts == 1 and s.variants == 4
    and #s.fallen == 1 and s.fallen[1] == "Cat" and v.legend:IsVisible() and s.healing >= 2 and not s.partial)
  check("Page des dernières actions", v.index == 2 and v.prev:IsVisible() and not v.next:IsVisible())
  H.click(v.prev)
  H.settle()
  check("Retour aux premières actions", v.index == 1 and v.actions[1].name._text == "Lifeline"
    and v.actions[1].target._text == "Cat" and v.actions[3].name._text == "Mana Potion")
  T.snap("defeat-review", true)
  ns.UI.close("landing")
  ns.UI.open("flight")
  H.settle()
  check("Réouverture de la défaite", T.currentKind() == "defeat" and v.panel:IsVisible())
  click("ui:back")
  H.settle()
  check("Retour au bilan et aucune archive des coups", T.currentKind() == "end"
    and not ns.Persist.db.journal[1].review and ns.Save.validate(ns.Persist.db))
  click("ui:new")
  H.settle()
  check("Pas de consultation après le retour à l'accueil", not C.choose("ui:defeat"))
  assert(C.start("mage", "normal", 91))
  assert(C.abandon())
  check("Aucun bilan de défaite en cas d'abandon", not T.option("ui:defeat"))
  assert(C.start("mage", "normal", 92))
  e = C.exp()
  node = e.map.start[1]
  e.map.nodes[node].kind = "combat"
  e.hp, e.nextCombat = 1, { { "loseHp", 3 } }
  click("path:" .. node)
  H.settle()
  check("Mort à l'ouverture du combat", T.option("ui:defeat"))
  click("ui:defeat")
  H.settle()
  check("Aucune trace du Bosquet sur la nouvelle défaite", #ns.UI.step.actions == 0 and not v.legend:IsVisible()
    and not v.actions[1]:IsVisible() and v.emptyCards:IsVisible() and v.fallen._text == "")
end
