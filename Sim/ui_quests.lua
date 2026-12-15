-- Harnais de l'interface des quêtes de classe et des cartes légendaires (section « UQ » de Sim/ui_harness.lua ;
-- règles : docs/quetes.md ; interface : docs/interface.md, « Quêtes de classe et légendaires »). Maquettes validées
-- (build/maquette-quete) : carte-A (case de quête), rencontre-B, carte-quete-B (main et deck), path-B2 (voie de
-- départ), legendaire-B2b. Aperçus : build/snap/quest-*.svg.
return function(T)
  local H, check, snap = T.H, T.check, T.snap
  local clickOption, UI, EXP, V = T.clickOption, T.UI, T.EXP, T.V
  local ns, W, Art, C

  local function vis(o)
    while o do if not rawget(o, "_shown") then return false end o = rawget(o, "_parent") end
    return true
  end
  local function calls(o, m) return o and rawget(o, "_calls") and o._calls[m] end
  local function tex(t) return (rawget(t, "_texture") or ""):match("([%w_]+)%.tga$") or "" end
  local function near(a, b, eps)
    if not (a and b) then return false end
    for i = 1, 3 do if math.abs(a[i] - b[i]) > (eps or 1e-6) then return false end end
    return true
  end
  local function desat(t) local c = calls(t, "SetDesaturated") return c and c[1] == true end
  local function vc(t) return calls(t, "SetVertexColor") end
  local function textColor(fs) return calls(fs, "SetTextColor") end
  local function tip(o) return table.concat(H.hover(o) or {}, " | ") end
  -- teinte (degrés) d'une couleur RVB
  local function hue(c)
    local r, g, b = c[1], c[2], c[3]
    local mx, mn = math.max(r, g, b), math.min(r, g, b)
    if mx == mn then return 0 end
    local d = mx - mn
    local h
    if mx == r then h = ((g - b) / d) % 6 elseif mx == g then h = (b - r) / d + 2 else h = (r - g) / d + 4 end
    return h * 60
  end
  local function hueGap(a, b)
    local d = math.abs(hue(a) - hue(b)) % 360
    return math.min(d, 360 - d)
  end

  local function boot()
    H.boot(nil)
    H.slash("")
    ns = H.ns
    ns.Persist.options().scale = 1
    ns.UI.applyScale()
    W, Art, C = ns.Widgets, ns.Art, ns.Art.C
  end
  local function setQuests(t)
    ns.Persist.db.meta.quests = t
    ns.UI.refresh()
    H.advance(0.5)
  end
  local function warlockRun(seed)
    boot()
    ns.Controller.makeSeed = function() return seed end
    clickOption("class:warlock")
    clickOption("go")
    H.settle()
    return EXP()
  end
  local function mapButton(id)
    for _, b in ipairs(UI().current.nodes or {}) do if b.node and b.node.id == id then return b end end
    return nil
  end

  -- 1. Carte de zone : case de quête (maquettes carte-A, carte-A-loin) -------------------------------------------
  local e = warlockRun(7)
  local q = ns.Quest.view(e)
  check("UQ1 quête de classe offerte au Warlock (chapitre 1, Westfall, case posée)",
    q and q.chapter == 1 and q.zone == "westfall" and q.node ~= nil, q and (tostring(q.story) .. " " .. tostring(q.node)))
  local qid = q and ("path:" .. q.node)
  local qb = qid and mapButton(qid)
  local WL = Art.classColor("warlock")
  local ok = qb and qb.node.kind == "quest"
  check("UQ1 case de quête : taille d'élite (54), icône de la classe, anneau teinté de la classe, halo de la classe",
    ok and math.abs(qb:GetWidth() - 54) < 1e-6 and tex(qb.icon) == "classicon_warlock" and vis(qb.ring)
      and desat(qb.ring) and near(vc(qb.ring), Art.classTint("warlock", 1.15)) and vis(qb.halo)
      and near(vc(qb.halo), WL), qb and (tostring(qb.node.kind) .. " " .. tex(qb.icon)))
  -- hors de portée (au départ, la case est à l'étape 2 au moins) : couleur gardée, halo plus doux
  check("UQ1 case hors de portée : icône en couleur (non grisée), halo gardé (0,6)",
    ok and qb.node.state == "locked" and not desat(qb.icon) and math.abs((calls(qb.halo, "SetAlpha") or {})[1] - 0.6) < 1e-6,
    ok and qb.node.state)
  check("UQ1 infobulle de la case : le nom du genre seul (« Class Quest »)", ok and tip(qb) == "Class Quest", ok and tip(qb))
  -- les autres cases gardent leur anneau doré (aucune teinte de classe héritée)
  local plain = true
  for _, b in ipairs(UI().current.nodes) do
    if b.node and b.node.kind ~= "quest" and b:IsShown() then
      local c = vc(b.ring)
      if c and not near(c, { 1, 1, 1 }) then plain = false end
      if b.node.state ~= "available" and vis(b.halo) then plain = false end
    end
  end
  check("UQ1 autres cases inchangées (anneau non teinté, halo seulement si accessibles)", plain)
  snap("quest-carte-loin", true)
  -- à portée : le joueur fait une étape, la case devient accessible (même rendu que carte-A)
  do
    local m = e.map
    local parent
    for _, n in ipairs(m.nodes) do
      for _, nx in ipairs(n.next or {}) do if nx == q.node then parent = parent or n end end
    end
    e.node = parent and parent.id
    e.floor = parent and parent.floor or e.floor
    e.path = { parent and parent.id }
    ns.UI.refresh()
    H.advance(0.5)
    qb = mapButton(qid)
    check("UQ1 case à portée : accessible, halo de la classe à 0,95",
      qb and qb.node.state == "available" and math.abs((calls(qb.halo, "SetAlpha") or {})[1] - 0.95) < 1e-6,
      qb and qb.node.state)
    snap("quest-carte", true)
  end

  -- 2. Rencontre de quête (maquette rencontre-B) ---------------------------------------------------------------
  e = warlockRun(21)
  local start = e.map.start[1]
  e.map.nodes[start].kind = "quest"
  clickOption("path:" .. start)
  H.settle()
  local scr = UI().current
  local st = UI().step
  local bub = scr.bubble
  check("UQ2 rencontre de Gakin ouverte par la case (rencontre de quête, classe de la quête)",
    st.kind == "event" and st.questClass == "warlock" and ns.Quest.isQuestEvent(e.event.id), st.title)
  check("UQ2 habillage : sceau de classe (icône de classe, anneau teinté) sur le bord haut, halo de la classe",
    vis(bub.seal) and tex(bub.seal.icon) == "classicon_warlock" and near(vc(bub.seal.ring), Art.classTint("warlock", W.SEAL_RING_K))
      and bub.glow:IsShown() and near(vc(bub.glow.layers[1].parts[1]), WL))
  check("UQ2 titre à l'encre de la classe ; aucun mot de plus (bulle : titre et texte seuls)",
    near(textColor(bub.title), Art.classInk("warlock")) and bub.title._text == st.title)
  -- sceau au-dessus du parchemin, à cheval sur son bord haut ; titre sous le sceau
  local R = T.R
  local sr, br, tr = R.rect(bub.seal), R.rect(bub), R.rect(bub.title)
  check("UQ2 sceau à cheval sur le bord haut du parchemin, titre sous le sceau",
    sr and br and sr[4] > br[4] and sr[2] < br[4] and tr[4] <= sr[2] + 0.5,
    sr and ("%.0f..%.0f / haut %.0f / titre %.0f"):format(sr[2], sr[4], br[4], tr[4]))
  -- réponse « prendre » : l'objet dans la case de la réponse (icône, infobulle = nom et texte de la carte)
  local b1 = scr.buttons[1]
  check("UQ2 réponse « prendre » : icône de l'objet (Sealed Grimoire) dans la case de la réponse",
    b1.option.item and b1.option.item.kind == "card" and b1.option.item.id == "sealed_grimoire"
      and vis(b1.slot.icon) and tex(b1.icon) == "inv_misc_book_09", b1.option.label)
  local t1 = tip(b1)
  check("UQ2 infobulle de l'objet : son nom et son texte (l'indice), rien d'autre",
    t1:find("Sealed Grimoire", 1, true) == 1 and t1:find("It opens for a warlock who wins without striking.", 1, true) ~= nil,
    t1)
  -- Warlock (#8788EE) et épiques (#a335ee) : teintes distinctes ; encre du titre distincte des rencontres d'histoire
  check("UQ2 couleur du Warlock distincte du violet des épiques (≥ 20° de teinte) et de l'encre des histoires",
    hueGap(WL, W.EPIC_COLOR) >= 20 and hueGap(Art.classInk("warlock"), Art.hex("#55237d")) >= 20,
    ("%.0f° / %.0f°"):format(hueGap(WL, W.EPIC_COLOR), hueGap(Art.classInk("warlock"), Art.hex("#55237d"))))
  snap("quest-rencontre", true)
  -- prendre le grimoire : il entre au deck
  clickOption("choose:1")
  H.settle()
  check("UQ2 grimoire pris : au deck, quête active", ns.Quest.view(e).status == "active"
    and (function() for _, c in ipairs(e.deck) do if c.id == "sealed_grimoire" then return true end end end)())
  -- une rencontre ordinaire ensuite : ni sceau ni halo
  do
    boot()
    ns.Controller.makeSeed = function() return 21 end
    clickOption("class:warlock")
    clickOption("go")
    local e2 = EXP()
    local s2 = e2.map.start[1]
    e2.map.nodes[s2].kind = "event"
    clickOption("path:" .. s2)
    H.settle()
    local sc2 = UI().current
    check("UQ2 rencontre ordinaire : ni sceau ni halo de classe, titre à l'encre habituelle",
      UI().step.kind == "event" and not UI().step.questClass and not vis(sc2.bubble.seal) and not sc2.bubble.glow:IsShown(),
      UI().step.title)
  end

  -- 3. Carte de quête en main et dans le deck (maquettes carte-quete-B, carte-quete-B-deck) --------------------
  local uid = 9500
  local function inst(id) uid = uid + 1 return { uid = uid, id = id, up = false } end
  local function combatRun()
    boot()
    ns.Controller.makeSeed = function() return 11 end
    clickOption("class:warlock")
    clickOption("go")
    local ex = EXP()
    local id = ex.map.start[1]
    ex.map.nodes[id].kind = "combat"
    clickOption("path:" .. id)
    H.settle()
    return ex
  end
  local function cardsOf(id)
    local list = {}
    for _, o in ipairs(H.objects) do
      if rawget(o, "cardId") == id and o.SetCard and o:IsVisible() then list[#list + 1] = o end
    end
    return list
  end
  local function questDressed(card)
    return card and vis(card.rim) and near(vc(card.rim), W.QUEST_COLOR) and card.rimKind == "quest"
      and vis(card.questBadge[1]) and vis(card.questBadge[3]) and card.questBadge[3]._text == "!"
      and not vis(card.gem) and not desat(card.bg) and not desat(card.icon)
      and not (card.reasonPlate and vis(card.reasonPlate)) and (card.plateText._text or ""):find("Quest", 1, true)
      and near(textColor(card.plateText), W.QUEST_COLOR) and not vis(card.cost) and not vis(card.costTab)
  end
  local ex = combatRun()
  local v = V()
  local c = ns.Controller.combat()
  local HAND = { "shadow_bolt", "sealed_grimoire", "corruption", "fevered_plague", "demon_skin" }
  c.hand = {}
  for i, id in ipairs(HAND) do c.hand[i] = inst(id) end
  v.c = nil
  v:Show({ state = c })
  H.advance(1)
  v:Render(true)
  H.advance(1.5)
  local qc = cardsOf("sealed_grimoire")[1]
  check("UQ3 carte de quête en main : liseré jaune tenu, pastille « ! » à la place de la gemme, plaque « Quest » jaune,"
    .. " ni coût ni grisé ni raison", questDressed(qc), qc and (tostring(qc.rimKind) .. " " .. tostring(qc.plateText._text)))
  local body = qc and W.cardBodyText(qc):gsub("\n", " ") or ""
  check("UQ3 texte de la carte : l'indice seul (« Quest. » de tête porté par la plaque)",
    body == "It opens for a warlock who wins without striking.", body)
  local curse = cardsOf("fevered_plague")[1]
  check("UQ3 une malédiction reste grisée avec sa raison (témoin)", curse and desat(curse.bg) and vis(curse.reasonPlate)
    and not vis(curse.questBadge[1]))
  -- même rendu pour toutes les classes (aucune couleur de classe)
  local probe = W.card(UI().content)
  probe:SetCard("sealed_grimoire", false, { playable = false, reason = "x" })
  check("UQ3 carte de quête hors combat (sans classe, raison ignorée) : même habillage", questDressed(probe))
  probe:SetCard("shadow_bolt", false, { playable = true })
  check("UQ3 carte réutilisée pour une carte ordinaire : habillage de quête retiré",
    not vis(probe.questBadge[1]) and not vis(probe.rim) and vis(probe.gem) == (ns.Cards.shadow_bolt.rarity ~= "basic"
      and ns.Art.gems[ns.Cards.shadow_bolt.rarity] ~= nil) and near(textColor(probe.plateText), C.text))
  probe:Hide()
  snap("quest-carte-main", true)
  ex.deck[#ex.deck + 1] = inst("sealed_grimoire")
  ex.deck[#ex.deck + 1] = inst("fevered_plague")
  ns.UI.refresh()
  ns.UI.toggleDeckView("deck")
  H.advance(1)
  local dq
  for _, cd in ipairs(cardsOf("sealed_grimoire")) do if cd ~= qc then dq = cd end end
  check("UQ3 carte de quête dans le panneau du deck : même habillage", questDressed(dq))
  snap("quest-carte-deck", true)
  ns.UI.toggleDeckView("deck")

  -- 4. Voie de départ (maquette path-B2) --------------------------------------------------------------------------
  boot()
  clickOption("class:warlock")
  H.settle()
  scr = UI().current
  local function paths()
    local out = {}
    for _, b in ipairs(scr.pathIcons) do if b:IsShown() then out[#out + 1] = b end end
    return out
  end
  local P = paths()
  local legends = ns.Quest.legendaries(ns.Persist.db.meta, "warlock")
  check("UQ4 Warlock : un anneau vide puis une légendaire par histoire écrite (" .. #legends .. ")",
    #P == #legends + 1 and P[1].option.id == "legend:none" and P[2].option.card == "everlasting_affliction", #P)
  check("UQ4 verrouillée : son icône désaturée et assombrie, anneau gris, aucun « ? »",
    desat(P[2].icon) and near(vc(P[2].icon), { 0.5, 0.5, 0.5 }) and desat(P[2].ring) and near(vc(P[2].ring), { 0.55, 0.55, 0.55 })
      and tex(P[2].icon) == "spell_deathknight_necroticplague")
  check("UQ4 anneau vide choisi par défaut (sans icône)", P[1].option.selected and not vis(P[1].icon))
  check("UQ4 infobulle d'une légendaire verrouillée : « Locked » seul", tip(P[2]) == "Locked", tip(P[2]))
  H.click(P[2])
  H.advance(0.5)
  check("UQ4 clic sur une légendaire verrouillée : rien (pas de choix)", not (ns.Controller.ui.paths or {}).warlock
    and UI().current.pathIcons[1].option.selected)
  -- médaillons sous le nom de la classe, la campagne descend ; le panneau grandit sans toucher les boutons du bas
  local R2 = T.R
  local nameR, p1R, zoneR = R2.rect(scr.className), R2.rect(P[1]), R2.rect(scr.zoneLabel)
  local panelR, goR = R2.rect(scr.panel), R2.rect(scr.go)
  check("UQ4 médaillons entre le nom de la classe et « Campaign », dans le panneau",
    nameR and p1R and zoneR and p1R[4] < nameR[2] and zoneR[4] < p1R[2] and p1R[2] > panelR[2],
    nameR and ("nom %.0f, médaillons %.0f..%.0f, campagne %.0f"):format(nameR[2], p1R[2], p1R[4], zoneR[4]))
  check("UQ4 note et boutons du bas sous le panneau", R2.rect(scr.note)[4] <= panelR[2] + 0.5 and goR[4] <= R2.rect(scr.note)[2],
    ("%.0f %.0f"):format(R2.rect(scr.note)[4], panelR[2]))
  snap("quest-voie-verrouillee", true)
  -- légendaire débloquée par le compte : clic = choisie (halo orange), gardée par classe, part dans Controller.start
  setQuests({ warlock_affliction = 3 })
  P = paths()
  check("UQ4 débloquée : icône en couleur, infobulle = nom de la légendaire",
    not desat(P[2].icon) and tip(P[2]) == "Everlasting Affliction", tip(P[2]))
  H.click(P[2])
  H.advance(0.5)
  P = paths()
  check("UQ4 choisie : halo orange, anneau orangé ; l'anneau vide n'est plus choisi",
    P[2].option.selected and near(vc(P[2].glow), W.LEGENDARY_COLOR) and (calls(P[2].glow, "SetAlpha") or {})[1] > 0.9
      and desat(P[2].ring) and not P[1].option.selected)
  snap("quest-voie", true)
  clickOption("class:priest")
  H.advance(0.5)
  local np = #paths()
  local zr = R2.rect(UI().current.zoneLabel)
  check("UQ4 classe sans légendaire écrite : aucun médaillon, accueil inchangé", np == 0
    and math.abs((zr[4] - R2.rect(UI().current.panel)[4]) + ns.UI.START.zones) < 1, np)
  clickOption("class:warlock")
  H.advance(0.5)
  P = paths()
  check("UQ4 choix gardé par classe (retour au Warlock : légendaire toujours choisie)", P[2] and P[2].option.selected)
  clickOption("go")
  H.settle()
  local e4 = EXP()
  local has = false
  for _, cd in ipairs(e4 and e4.deck or {}) do if cd.id == "everlasting_affliction" then has = true end end
  -- (exp.path, la légendaire de départ selon docs/quetes.md, est écrasé par la liste des nœuds visités à l'ouverture
  -- de la carte : on lit l'enregistrement, qui garde les options de départ)
  local recs = ns.Persist.db.records or {}
  local rec = recs[#recs]
  check("UQ4 départ : la voie part dans Controller.start (enregistrement start.path, légendaire au deck)",
    e4 and rec and rec.start.path == "everlasting_affliction" and has, rec and tostring(rec.start.path))

  -- 5. Carte légendaire (maquette legendaire-B2b), épique temporaire, jeton en combat ----------------------------
  local id0 = e4.map.start[1]
  e4.map.nodes[id0].kind = "combat"
  clickOption("path:" .. id0)
  H.settle()
  local cc = ns.Controller.combat()
  local lgTok
  for _, t in ipairs(V().playerSt.tokens or {}) do if t:IsShown() and t.key == "legendary:everlasting_affliction" then lgTok = t end end
  check("UQ5 combat : la légendaire en jeu (c.legendary) est un jeton du héros, aura orange, infobulle complète",
    cc and cc.legendary and lgTok and vis(lgTok.aura) and near(vc(lgTok.aura), W.LEGENDARY_COLOR)
      and tip(lgTok):find("Everlasting Affliction", 1, true) == 1 and tip(lgTok):find("Legendary", 1, true) ~= nil,
    lgTok and tip(lgTok))
  snap("quest-combat-legendaire", true)
  -- planche : épique de référence, légendaire (1,3 et à l'échelle du deck), épique temporaire
  boot()
  clickOption("class:warlock")
  H.settle()
  local root = ns.UI.content
  local panel = W.dialog(root, "Legendary card", 18)
  panel:SetFrameLevel(root:GetFrameLevel() + 60)
  panel:SetPoint("TOPLEFT", root, "TOPLEFT", 40, -60)
  panel:SetSize(954, 500)
  local lv = panel:GetFrameLevel() + 5
  local function put(id, x, y, s)
    local cd = W.card(panel)
    cd:SetCard(id, false, {})
    W.placeCard(cd, root, x, y, s, lv, lv + 40)
    cd:Show()
    return cd
  end
  local ref = put("dark_harvest", 170, 300, 1.2)
  local lg = put("everlasting_affliction", 400, 300, 1.2)
  local lgs = put("everlasting_affliction", 600, 300, 0.75)
  local tmp = put("summon_doomguard", 800, 300, 1.2)
  local function legendFrame(cd)
    return tex(cd.ribbon) == "card_ribbon_legendary" and tex(cd.costTab) == "card_cost_legendary"
      and tex(cd.bg) == "card_body_legendary" and vis(cd.epicGlow) and near(vc(cd.epicGlow), W.LEGENDARY_COLOR)
      and vis(cd.gem) and tex(cd.gem) == "gem_legendary" and vis(cd.epicMark) and cd.epicMark._text == "Legendary"
      and not vis(cd.cost) and vis(cd.costTab) and (cd.plateText._text or "") == "Legendary"
      and near(textColor(cd.plateText), W.LEGENDARY_TEXT)
  end
  check("UQ5 légendaire : ruban, languette et corps orange, aura orange, gemme légendaire, « Legendary » sur la"
    .. " languette et la plaque, sans coût", legendFrame(lg) and legendFrame(lgs),
    tex(lg.ribbon) .. " " .. tex(lg.bg) .. " " .. tostring(lg.plateText._text))
  check("UQ5 épique de référence inchangée (violet, « Epic »)", tex(ref.ribbon) == "card_ribbon_epic"
    and near(vc(ref.epicGlow), W.EPIC_COLOR) and ref.epicMark._text == "Epic" and near(textColor(ref.plateText), C.text))
  check("UQ5 épique temporaire : cadre violet, coût affiché, plaque « Single use », pas de « Epic »",
    tex(tmp.ribbon) == "card_ribbon_epic" and vis(tmp.cost) and tmp.cost._text == "2" and not vis(tmp.epicMark)
      and (tmp.plateText._text or ""):find("Single use", 1, true) ~= nil and not (tmp.plateText._text or ""):find("Epic", 1, true),
    tostring(tmp.plateText._text))
  local tt = tip(tmp)
  check("UQ5 infobulle de l'épique temporaire : pas la règle du plafond d'épiques", not tt:find(W.epicHint(), 1, true), tt)
  check("UQ5 texte de la légendaire dans la zone (règle commune, comme la maquette), palier 8,5 ou plus",
    lg.bodyFit and lg.bodyFit.ok and not lg.bodyFit.under and lg.bodyFit.size >= 8.5,
    lg.bodyFit and (tostring(lg.bodyFit.lines) .. " lignes à " .. tostring(lg.bodyFit.size)))
  -- carte réutilisée : une légendaire puis une épique reprend le violet
  lgs:SetCard("dark_harvest", false, {})
  check("UQ5 carte réutilisée (légendaire puis épique) : violet et « Epic » repris",
    tex(lgs.ribbon) == "card_ribbon_epic" and tex(lgs.bg) ~= "card_body_legendary" and near(vc(lgs.epicGlow), W.EPIC_COLOR)
      and lgs.epicMark._text == "Epic")
  lgs:SetCard("everlasting_affliction", false, {})
  snap("quest-legendaire", true)
  panel:Hide()

  -- 6. Feu de camp « Draw the circle », Hollow Soulstone à trois états --------------------------------------------
  e = warlockRun(5)
  e.quest.chapter, e.quest.zone, e.quest.status = 3, e.zone, "active"
  e.deck[#e.deck + 1] = { uid = 9900, id = "ritual_candles", up = false }
  local fire = e.map.start[1]
  e.map.nodes[fire].kind = "campfire"
  clickOption("path:" .. fire)
  H.settle()
  scr = UI().current
  local circle
  for _, b in ipairs(scr.extra) do if b:IsShown() and b.option and b.option.questClass then circle = b end end
  check("UQ6 feu de camp : réponse de quête (libellé des données), halo et sceau de la classe, aucun texte de plus",
    UI().step.kind == "campfire" and circle and circle.option.label == "Draw the circle" and circle.questGlow:IsShown()
      and vis(circle.questSeal) and tex(circle.questSeal.icon) == "classicon_warlock",
    circle and circle.option.label)
  local others = true
  for _, b in ipairs(scr.extra) do if b ~= circle and (b.questGlow:IsShown() or vis(b.questSeal)) then others = false end end
  check("UQ6 autres boutons du feu de camp sans habillage", others)
  snap("quest-feu", true)

  e = warlockRun(5)
  e.quest.chapter, e.quest.zone, e.quest.status, e.quest.progress, e.quest.stage = 2, e.zone, "active", 0, 0
  e.relics[#e.relics + 1] = "hollow_soulstone"
  local function stoneButton()
    ns.UI.refresh()
    H.advance(0.5)
    for _, b in ipairs(ns.UI.relicIcons) do
      if b:IsShown() and b.info and b.info.id == "hollow_soulstone" then return b end
    end
  end
  local st0 = stoneButton()
  local stages = Art.relics.hollow_soulstone.stages
  check("UQ6 pierre vide : icône éteinte (grisée, assombrie)", st0 and desat(st0.icon)
    and near(vc(st0.icon), { stages[1].grey, stages[1].grey, stages[1].grey }))
  snap("quest-pierre-vide", true)
  local t0 = tip(st0)
  check("UQ6 infobulle de la pierre : nom et texte seuls, aucun compteur", t0 == "Hollow Soulstone | It fills when enemies die slowly.",
    t0)
  e.quest.progress, e.quest.stage = 7, 1
  local st1 = stoneButton()
  check("UQ6 pierre à moitié pleine : éclat en couleur", st1 and not desat(st1.icon) and tex(st1.icon) == "inv_misc_gem_amethyst_02")
  check("UQ6 infobulle inchangée (pas de chiffre)", not tip(st1):find("%d"), tip(st1))
  snap("quest-pierre-moitie", true)
  e.quest.progress, e.quest.stage = 15, 2
  local st2 = stoneButton()
  check("UQ6 pierre pleine : pierre d'âme allumée", st2 and tex(st2.icon) == "spell_shadow_soulgem")
  snap("quest-pierre", true)

  -- Gakin : médaillon de repli (aucun modèle chargé) = portrait d'humain
  check("UQ6 Gakin : personnage du jeu avec affichages de repli, médaillon d'humain",
    Art.npcs.gakin and Art.npcs.gakin.icon.tga == "Achievement_Character_Human_Male" and #Art.npcs.gakin.display >= 1)

  -- Composants génériques : aucun nom de classe ni de quête dans les écrans
  local bad = {}
  for _, f in ipairs({ "UI/CombatView.lua", "UI/Screens.lua", "UI/Widgets.lua" }) do
    local fh = io.open(T.root .. "/" .. f)
    local src = fh and fh:read("*a") or ""
    if fh then fh:close() end
    for _, w in ipairs({ "gakin", "Gakin", "Darkbinder", "sealed_grimoire", "soulstone", "Soulstone", "everlasting",
      "Everlasting", "doomguard", "Doomguard", "candles", "Candles", "classicon_", "8788" }) do
      if src:find(w, 1, true) then bad[#bad + 1] = f .. " : " .. w end
    end
  end
  check("UQ composants génériques : aucun nom de PNJ, d'objet ni de carte de quête, ni couleur de classe dans CombatView,"
    .. " Screens, Widgets",
    #bad == 0, table.concat(bad, ", "))
end
