-- Écrans pilotés par les étapes génériques de UI/Controller.lua, sur la scène commune (UI/Scene.lua) :
--   start    : accueil (classe, clé mythique, départ, méta)
--   choice   : rencontre et bibelot de classe (docs/maquette/Rencontre.dc.html)
--   campfire : feu de camp (couchage = repos, grimoire = améliorer)
--   reward   : récompense et coffre (docs/maquette/Recompense.dc.html)
--   deck     : grille du deck (amélioration, retrait, sélection de rencontre)
--   shop     : marchand (étal : cartes, bibelots, fioles, retrait)
--   map      : carte de parcours (docs/maquette/Parcours.dc.html)
--   progress : bilan et journal des expéditions (« Log »)
-- Aucun écran ne connaît les règles : chaque clic devient UI.choose(idOption) ; ce qui est grisé, les
-- prix et les raisons viennent du contrôleur (donc de Core/Expedition.lua).
local _, ns = ...
if not CreateFrame then return end -- hors du jeu (Sim/load.lua) : pas d'interface

local W, Art, UI, Scene, Controller = ns.Widgets, ns.Art, ns.UI, ns.Scene, ns.Controller
local C = Art.C
local at = Scene.at
local max, min, floor = math.max, math.min, math.floor

-- Titre d'une classe après son nom (« Priest — Dragonslayer » : Nefarian vaincu avec la classe ; « Veteran » au
-- niveau 7) : règle ns.Blackrock.title (Core/ZoneRules/blackrock.lua), lue sur le compte ; nom seul sinon.
local function withTitle(name, cid)
  local BR = ns.Blackrock
  local db = ns.Persist and ns.Persist.db
  local t = BR and BR.title and cid and db and BR.title(db.meta, cid)
  return t and ((name or "") .. " — " .. t) or (name or "")
end

local function chooseOption(o)
  if not o then return end
  if o.disabled then UI.flash(o.reason or "Unavailable.") return end
  W.sound("click")
  UI.choose(o.id)
end

-- Textes du moteur (couleurs WoW vives) : lisibles tels quels sur l'ardoise.
local function inkText(t)
  return t or ""
end

-- Héros posé à gauche (récompense, rencontre, feu de camp, accueil).
local function heroFigure(f)
  local fig = Scene.figure(f, 170, 200)
  at(fig, f, 85, 146, 170, 200)
  fig:EnableMouse(false)
  return fig
end

-- Tas du deck sur la table : deux dos de carte, nombre dans un petit anneau doré ; infobulle = contenu ;
-- clic = consulter le deck. Bas à y 574 : rien ne déborde de la fenêtre.
local PILE_X, PILE_Y, PILE_H = 67, 519, 104
local function deckPile(f)
  local w = W.skinWidth("card_back", PILE_H)
  local under = CreateFrame("Frame", nil, f)
  at(under, f, PILE_X - w / 2 + 5, PILE_Y - PILE_H / 2 - 4, w, PILE_H)
  local ub = W.cardBack(under, PILE_H, "BACKGROUND", 0)
  ub:SetPoint("CENTER")
  ub:SetVertexColor(0.7, 0.7, 0.7, 1)
  local p = CreateFrame("Button", nil, f)
  at(p, f, PILE_X - w / 2, PILE_Y - PILE_H / 2, w, PILE_H)
  p:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local face = W.face(p)
  p.shadow = W.cardBack(face, PILE_H, "BACKGROUND", -1)
  p.shadow:SetPoint("CENTER", 2, -3)
  p.shadow:SetVertexColor(0, 0, 0, 0.5)
  p.back = W.cardBack(face, PILE_H, "BACKGROUND", 0)
  p.back:SetPoint("CENTER")
  -- surbrillance : copie additive du dos de carte (créée d'avance, éteinte)
  p.light = W.lightLayer(W.cardBack(face, PILE_H, "BACKGROUND", 1))
  p.light:SetPoint("CENTER")
  p.disc = W.disc(face, "ARTWORK", 0, C.black, 0.8)
  p.disc:SetSize(28, 28)
  p.disc:SetPoint("CENTER", 30, -46)
  p.ring = W.wow(face, "ring_small", "ARTWORK", 1)
  p.ring:SetSize(36, 36)
  p.ring:SetPoint("CENTER", p.disc, "CENTER", 0, 0)
  p.count = W.label(face, "heavy", 15, C.text, "OVERLAY")
  p.count:SetPoint("CENTER", p.disc, "CENTER", 0, 1)
  -- survol : le dos de carte s'éclaircit (le nombre ne bouge pas)
  W.hoverable(p, { paint = function(self, h) self.light:SetAlpha(W.LIGHT_ADD * h) end })
  p:SetScript("OnClick", function(_, button)
    if button == "RightButton" then return end
    W.sound("click")
    UI.toggleDeckView("deck")
  end)
  W.tooltip(p, function(tt)
    UI.fillDeckTooltip(tt)
    tt:AddLine("Click: view the cards.", 0.6, 0.6, 0.6)
  end, "ANCHOR_RIGHT")
  p.Sync = function(self)
    local r = Controller.runInfo()
    self.count:SetText(r and #r.deck or "")
  end
  return p
end

-- Défilement par rangées entières d'une grille de cartes (panneau des cartes UI.deckView, grille du deck) :
-- `rows` rangées de `perRow` cartes visibles ; molette = une rangée par cran. Les cartes hors de la fenêtre
-- sont cachées, jamais rognées : aucune carte à moitié visible ne capte la souris, et le halo et l'aperçu
-- au survol restent entiers. Indicateur : rail sombre et curseur doré sur le bord droit du panneau, montrés
-- seulement si tout ne tient pas. `layout()` repose la grille après un cran ; `cards` : la réserve de cartes
-- de la grille (celle qui est survolée au moment du cran change de contenu sous la souris : sortie puis
-- entrée rejouées, pour que l'aperçu et l'infobulle suivent la nouvelle carte).
local RowScroll = {}
RowScroll.__index = RowScroll

function RowScroll.new(panel, perRow, rows, cards, layout)
  local s = setmetatable({ offset = 0, count = 0, perRow = perRow, rows = rows, cards = cards,
    layout = layout }, RowScroll)
  s.track = W.rect(panel, "ARTWORK", 0, C.barTrack)
  s.thumb = W.rect(panel, "ARTWORK", 1, C.wowGold)
  s.track:Hide()
  s.thumb:Hide()
  s.wheel = function(_, delta) s:Scroll(-delta) end
  return s
end

-- La molette sur ce cadre fait défiler la grille.
function RowScroll:Hook(frame)
  frame:EnableMouseWheel(true)
  frame:SetScript("OnMouseWheel", self.wheel)
end

function RowScroll:Rows() return math.ceil(self.count / self.perRow) end
function RowScroll:MaxOffset() return max(0, self:Rows() - self.rows) end
-- Rang (base 0) de la première carte visible.
function RowScroll:First() return self.offset * self.perRow end

-- Nombre de cartes de la liste ; position bornée (gardée si elle tient encore). reset : retour en haut.
function RowScroll:SetCount(n, reset)
  self.count = n
  if reset then self.offset = 0 end
  self.offset = max(0, min(self.offset, self:MaxOffset()))
end

-- delta > 0 : vers le bas (une rangée par cran).
function RowScroll:Scroll(delta)
  local off = max(0, min(self:MaxOffset(), self.offset + (delta > 0 and 1 or -1)))
  if off == self.offset then return end
  local hovered = {}
  for _, c in ipairs(self.cards) do
    if c.hover and c:IsShown() then
      hovered[#hovered + 1] = c
      local leave = c:GetScript("OnLeave")
      if leave then leave(c) end
    end
  end
  self.offset = off
  self.layout()
  for _, c in ipairs(hovered) do
    local enter = c:GetScript("OnEnter")
    if enter and c:IsShown() then enter(c) end
  end
end

-- Indicateur : rail de hauteur h à (x, y) du panneau (coordonnées du panneau), curseur proportionnel.
function RowScroll:PlaceBar(panel, x, y, h)
  local maxOff = self:MaxOffset()
  if maxOff == 0 then
    self.track:Hide()
    self.thumb:Hide()
    return
  end
  local thumbH = max(24, h * self.rows / self:Rows())
  at(self.track, panel, x, y, 6, h)
  at(self.thumb, panel, x, y + (h - thumbH) * self.offset / maxOff, 6, thumbH)
  self.track:Show()
  self.thumb:Show()
end

-- Vitrine des déblocages (écran entre deux zones, bilan) : ce qu'une expédition vient de débloquer pour les
-- suivantes, montré tel quel. Titre court (« Unlocked for your next expeditions »), puis un groupe par
-- destinataire (la classe jouée, « All classes » pour le commun du compte), son nom dans une colonne à gauche
-- de sa première rangée ; dans le groupe : vraies cartes (épiques d'abord, plus grandes si la place le permet ;
-- survol = halo et aperçu à taille réelle, comme toute petite carte), puis bibelots et potions en cases
-- (infobulle de l'objet), en colonnes de 1 à 3 cases. Sous les rangées, une ligne par groupe pour ce qui
-- n'est ni carte ni objet (« All classes: 15 new encounters. »). groups = { { label, cards = {ids},
-- relics = {ids}, potions = {ids}, notes = {textes} } } (UI/Controller.lua).
-- Mise en page : la densité la plus aérée qui tient dans la hauteur donnée (SH_DENSITY : échelle des cartes,
-- de l'épique, taille et empilement des cases) ; si rien ne tient, la plus serrée, et les rangées défilent à
-- la molette (RowScroll, une rangée par cran, rangées entières seulement).
local Shelf = {}
Shelf.__index = Shelf
UI.Shelf = Shelf
-- colonne des noms : SH_LABEL_W, texte du nom dans SH_LABEL_TEXT_W (le ruban de la première carte, jusqu'à
-- 0,12 × sa largeur, déborde à gauche de la colonne des éléments) ; côte à côte : SH_LABEL_GAP après le nom
local SH_LABEL_W, SH_LABEL_TEXT_W, SH_LABEL_GAP, SH_HEAD, SH_ROW_GAP, SH_BAR_W = 96, 84, 14, 26, 8, 14
local SH_CARD_GAP, SH_SET_GAP, SH_ICON_GAPX, SH_ICON_GAPY, SH_GROUP_SEP = 10, 16, 6, 4, 30
local SH_NOTE_SIZE, SH_NOTE_GAP = 12.5, 6
local SH_DENSITY = {
  { scale = 0.5, epic = 0.72, icon = 44, stack = 1 },
  { scale = 0.5, epic = 0.72, icon = 44, stack = 2 },
  { scale = 0.5, epic = 0.5, icon = 44, stack = 2 },
  { scale = 0.5, epic = 0.5, icon = 32, stack = 3 },
  { scale = 0.42, epic = 0.42, icon = 28, stack = 3 },
}
UI.SH = { density = SH_DENSITY, labelW = SH_LABEL_W }

-- Hauteur visible d'une carte à l'échelle s (languette et plaque du bas comprises) et position de son
-- centre sous le haut de ce visuel.
local function shCardH(s)
  local pad = W.PREVIEW_PAD
  return (W.CARD_H + (pad.top + pad.bottom) * W.CARD_W) * s, (pad.top * W.CARD_W + W.CARD_H / 2) * s
end

-- Rangées d'un groupe à la densité d dans la largeur maxW (nom non compris) : { items, right, h } ;
-- item = { kind = "card" | "relic" | "potion", id, x, w, h, s (carte), top } (x depuis le début des éléments).
local function groupRows(g, d, maxW)
  local rows = {}
  local row, last
  local function newRow()
    row = { items = {}, right = 0, h = 0 }
    rows[#rows + 1] = row
    last = nil
  end
  -- place un élément de largeur w (écart selon le précédent) ; nouvelle rangée s'il ne tient pas
  local function put(kind, w)
    if not row then newRow() end
    local lead = 0
    if last then lead = (last == "card" and kind == "card") and SH_CARD_GAP or (last ~= kind and SH_SET_GAP or SH_ICON_GAPX) end
    if last and row.right + lead + w > maxW then
      newRow()
      lead = 0
    end
    local x = row.right + lead
    row.right = x + w
    last = kind
    return x
  end
  for _, id in ipairs(g.cards or {}) do
    local def = ns.Cards[id]
    local s = (def and def.rarity == "epic") and d.epic or d.scale
    local h, top = shCardH(s)
    local w = W.CARD_W * s
    local x = put("card", w)
    row.items[#row.items + 1] = { kind = "card", id = id, x = x, w = w, h = h, s = s, top = top }
    row.h = max(row.h, h)
  end
  local icons = {}
  for _, id in ipairs(g.relics or {}) do icons[#icons + 1] = { "relic", id } end
  for _, id in ipairs(g.potions or {}) do icons[#icons + 1] = { "potion", id } end
  local i = 1
  while i <= #icons do
    local n = min(d.stack, #icons - i + 1)
    local x = put("icon", d.icon)
    local colH = n * d.icon + (n - 1) * SH_ICON_GAPY
    for j = 0, n - 1 do
      local it = icons[i + j]
      row.items[#row.items + 1] = { kind = it[1], id = it[2], x = x, w = d.icon, h = colH,
        top = j * (d.icon + SH_ICON_GAPY) }
    end
    row.h = max(row.h, colH)
    i = i + n
  end
  return rows
end

-- Décale les éléments d'une rangée de dx.
local function shiftItems(row, dx)
  for _, it in ipairs(row.items) do it.x = it.x + dx end
end

-- Mise en page empilée : chaque groupe sur ses rangées, son nom dans la colonne de gauche (SH_LABEL_W).
-- Rangée = { items (x depuis le bord gauche de la vitrine), labels = { { group, x } }, right, h }.
local function shelfStacked(groups, d, maxW)
  local rows = {}
  for gi, g in ipairs(groups) do
    for _, r in ipairs(groupRows(g, d, maxW - SH_LABEL_W)) do
      shiftItems(r, SH_LABEL_W)
      r.right = r.right + SH_LABEL_W
      r.labels = { { group = gi, x = 0 } }
      rows[#rows + 1] = r
    end
  end
  return rows
end

-- Mise en page côte à côte : tous les groupes sur une seule rangée (chacun son nom, à sa largeur, devant ses
-- éléments) ; nil si ça ne tient pas dans maxW. labelW(texte) : largeur d'un nom.
local function shelfSideBySide(groups, d, maxW, labelW)
  local row = { items = {}, labels = {}, right = 0, h = 0 }
  local x = 0
  for gi, g in ipairs(groups) do
    local rs = groupRows(g, d, math.huge)
    if #rs > 1 then return nil end
    local r = rs[1]
    if r then
      if #row.labels > 0 then x = x + SH_GROUP_SEP end
      row.labels[#row.labels + 1] = { group = gi, x = x }
      x = x + labelW(g.label or "") + SH_LABEL_GAP
      shiftItems(r, x)
      for _, it in ipairs(r.items) do row.items[#row.items + 1] = it end
      x = x + r.right
      row.h = max(row.h, r.h)
    end
  end
  row.right = x
  if x > maxW then return nil end
  return { row }
end

local function rowsHeight(rows, from, to)
  local h = 0
  for i = from or 1, to or #rows do h = h + rows[i].h + (i > (from or 1) and SH_ROW_GAP or 0) end
  return h
end

-- Vrai si les groupes ont quelque chose à montrer (carte, objet ou note).
function Shelf.any(groups)
  for _, g in ipairs(groups or {}) do
    if #(g.cards or {}) + #(g.relics or {}) + #(g.potions or {}) + #(g.notes or {}) > 0 then return true end
  end
  return false
end

-- f : cadre de l'écran (coordonnées de la scène) ; panel : le panneau qui porte la vitrine.
function Shelf.new(f, panel)
  local s = setmetatable({ frame = f, panel = panel, cards = {}, icons = {}, labels = {}, notes = {}, items = {} }, Shelf)
  s.head = W.label(panel, "heavy", 15, C.wowGold)
  s.head:SetText("Unlocked for your next expeditions")
  s.head:Hide()
  -- mesure des noms (côte à côte : chaque nom à sa largeur), jamais montré
  s.measure = W.label(panel, "heavy", 13.5, C.wowGold)
  s.measure:Hide()
  s.scroll = RowScroll.new(panel, 1, 1, s.items, function() s:Place() end)
  s.scroll:Hook(panel)
  return s
end

-- Largeur d'un nom de groupe sur une ligne.
function Shelf:LabelWidth(t)
  self.measure:SetText(t)
  return tonumber(self.measure:GetStringWidth()) or 0
end

-- Carte n de la réserve (créée au besoin, hors de tout survol).
function Shelf:Card(n)
  local c = self.cards[n]
  if not c then
    c = W.card(self.frame)
    c:SetFrameLevel(self.panel:GetFrameLevel() + 5)
    self.scroll:Hook(c)
    c:Hide()
    self.cards[n] = c
    self.items[#self.items + 1] = c
  end
  return c
end

-- Case n de la réserve de cette taille (une case garde sa taille : une réserve par taille).
function Shelf:Icon(size, n)
  local pool = self.icons[size]
  if not pool then
    pool = {}
    self.icons[size] = pool
  end
  local b = pool[n]
  if not b then
    b = W.iconButton(self.frame, size, "square")
    b:SetFrameLevel(self.panel:GetFrameLevel() + 5)
    -- drapeau de survol (RowScroll rejoue la sortie puis l'entrée de l'élément survolé pendant un cran)
    local enter, leave = b:GetScript("OnEnter"), b:GetScript("OnLeave")
    b:SetScript("OnEnter", function(self, ...) self.hover = true if enter then enter(self, ...) end end)
    b:SetScript("OnLeave", function(self, ...) self.hover = false if leave then leave(self, ...) end end)
    self.scroll:Hook(b)
    b:Hide()
    pool[n] = b
    self.items[#self.items + 1] = b
  end
  return b
end

function Shelf:Label(pool, n, kind, size, color)
  local fs = pool[n]
  if not fs then
    fs = W.label(self.panel, kind, size, color)
    pool[n] = fs
  end
  return fs
end

-- Cartes et cases visibles (harnais) : listes de cadres.
function Shelf:Visible()
  local cards, icons = {}, {}
  for _, c in ipairs(self.cards) do if c:IsShown() then cards[#cards + 1] = c end end
  local pool = self.d and self.icons[self.d.icon] or {} -- une seule taille de case montrée à la fois
  for _, b in ipairs(pool) do if b:IsShown() then icons[#icons + 1] = b end end
  return cards, icons
end

function Shelf:Hide()
  self.rows = nil
  self.head:Hide()
  for _, fs in ipairs(self.labels) do fs:Hide() end
  for _, fs in ipairs(self.notes) do fs:Hide() end
  for _, c in ipairs(self.cards) do W.hideCard(c) end
  for _, pool in pairs(self.icons) do for _, b in ipairs(pool) do b:Hide() end end
  self.scroll:SetCount(0, true)
  self.scroll:PlaceBar(self.panel, 0, 0, 0)
end

-- Montre les groupes : o = { cx (centre), top (haut du titre), maxW, maxH (titre, rangées et lignes de
-- note compris), px, py (coin du panneau), reset (retour à la première rangée) }, coordonnées de la scène.
-- Renvoie la largeur et la hauteur occupées (0, 0 : rien à montrer, tout est caché).
function Shelf:Show(groups, o)
  if not Shelf.any(groups) then
    self:Hide()
    return 0, 0
  end
  self.o = o
  -- lignes de note sous les rangées (une par groupe qui en a)
  local noteH, noteW, nn = 0, 0, 0
  for _, g in ipairs(groups) do
    if g.notes and #g.notes > 0 then
      nn = nn + 1
      local fs = self:Label(self.notes, nn, "body", SH_NOTE_SIZE, C.textSoft)
      fs:SetWidth(o.maxW)
      fs:SetJustifyH("CENTER")
      fs:SetWordWrap(true)
      fs:SetText((g.label and (g.label .. ": ") or "") .. table.concat(g.notes, " "))
      fs:Show()
      noteH = noteH + SH_NOTE_GAP + (tonumber(fs:GetStringHeight()) or 15)
      noteW = max(noteW, min(o.maxW, tonumber(fs:GetStringWidth()) or 0))
    end
  end
  for i = nn + 1, #self.notes do self.notes[i]:Hide() end
  -- densité la plus aérée qui tient (groupes empilés, sinon côte à côte sur une rangée), sinon la plus
  -- serrée, empilée, et défilement
  local rowW = o.maxW - SH_BAR_W
  local winH = o.maxH - SH_HEAD - noteH
  local function labelW(t) return self:LabelWidth(t) end
  local rows, d
  for _, dd in ipairs(SH_DENSITY) do
    local r = shelfStacked(groups, dd, rowW)
    if rowsHeight(r) > winH then r = shelfSideBySide(groups, dd, rowW, labelW) end
    if r and rowsHeight(r) <= winH then rows, d = r, dd break end
  end
  local scrolling = rows == nil
  if scrolling then
    d = SH_DENSITY[#SH_DENSITY]
    rows = shelfStacked(groups, d, rowW)
  end
  self.groups, self.rows, self.d = groups, rows, d
  -- rangées visibles : toutes, ou celles qui tiennent depuis la fin (la dernière position montre la fin)
  local fit = #rows
  if scrolling then
    fit = 0
    for i = #rows, 1, -1 do
      if fit > 0 and rowsHeight(rows, i, #rows) > winH then break end
      fit = fit + 1
    end
  end
  self.scroll.rows = max(1, fit)
  self.scroll:SetCount(#rows, o.reset)
  -- fenêtre : la hauteur de la plus haute des positions (rangées entières), pas toute la place offerte
  local winShown = 0
  if scrolling then
    for first = 1, self.scroll:MaxOffset() + 1 do
      local last = first
      while last < #rows and rowsHeight(rows, first, last + 1) <= winH do last = last + 1 end
      winShown = max(winShown, rowsHeight(rows, first, last))
    end
  end
  self.winH = scrolling and winShown or rowsHeight(rows)
  local inner = 0
  for _, r in ipairs(rows) do inner = max(inner, r.right) end
  self.blockW = inner + (scrolling and SH_BAR_W or 0)
  self.noteH = noteH
  local headW = tonumber(self.head:GetStringWidth()) or 0
  self.w = max(self.blockW, headW, noteW)
  self.h = SH_HEAD + self.winH + noteH
  self:Place()
  return self.w, self.h
end

-- Recentre la vitrine (largeur du panneau connue après Show) et la repose.
function Shelf:SetCenter(cx, px)
  self.o.cx, self.o.px = cx, px or self.o.px
  self:Place()
end

-- Pose le titre, les rangées visibles (à partir de la position de défilement), les noms, les notes et
-- l'indicateur de défilement.
function Shelf:Place()
  local o, rows, d = self.o, self.rows, self.d
  if not rows then return end
  local f, lv = self.frame, self.panel:GetFrameLevel()
  self.head:ClearAllPoints()
  self.head:SetPoint("TOP", f, "TOPLEFT", o.cx, -o.top)
  self.head:Show()
  local x0, y0 = o.cx - self.blockW / 2, o.top + SH_HEAD
  local nc, ni, nl = 0, 0, 0
  local labelled = {}
  local y = y0
  for i = self.scroll:First() + 1, #rows do
    local r = rows[i]
    if y - y0 + r.h > self.winH + 0.5 then break end
    -- nom de chaque groupe sur sa première rangée visible
    for _, lab in ipairs(r.labels) do
      local g = self.groups[lab.group]
      if not labelled[lab.group] and g.label then
        labelled[lab.group] = true
        nl = nl + 1
        local fs = self:Label(self.labels, nl, "heavy", 13.5, C.wowGold)
        fs:SetWidth(#r.labels > 1 and (self:LabelWidth(g.label) + 2) or SH_LABEL_TEXT_W)
        fs:SetJustifyH("LEFT")
        fs:SetText(g.label)
        fs:ClearAllPoints()
        fs:SetPoint("LEFT", f, "TOPLEFT", x0 + lab.x, -(y + r.h / 2))
        fs:Show()
      end
    end
    for _, it in ipairs(r.items) do
      local x = x0 + it.x
      if it.kind == "card" then
        nc = nc + 1
        local c = self:Card(nc)
        c:SetCard(it.id, false, {})
        W.placeCard(c, f, x + it.w / 2, y + (r.h - it.h) / 2 + it.top, it.s, lv + 5 + nc, lv + 90)
        c:Show()
      else
        ni = ni + 1
        local b = self:Icon(d.icon, ni)
        at(b, f, x, y + (r.h - it.h) / 2 + it.top, d.icon, d.icon)
        b:SetItem(it.kind, it.id)
        b:Show()
      end
    end
    y = y + r.h + SH_ROW_GAP
  end
  for i = nc + 1, #self.cards do W.hideCard(self.cards[i]) end
  for size, pool in pairs(self.icons) do
    for i, b in ipairs(pool) do
      if size ~= d.icon or i > ni then b:Hide() end
    end
  end
  for i = nl + 1, #self.labels do self.labels[i]:Hide() end
  local ny = y0 + self.winH
  for _, fs in ipairs(self.notes) do
    if fs:IsShown() then
      fs:SetWidth(self.w) -- largeur de la vitrine (le texte a été coupé à maxW, au plus aussi large)
      fs:ClearAllPoints()
      fs:SetPoint("TOP", f, "TOPLEFT", o.cx, -(ny + SH_NOTE_GAP))
      ny = ny + SH_NOTE_GAP + (tonumber(fs:GetStringHeight()) or 15)
    end
  end
  self.scroll:PlaceBar(self.panel, x0 + self.blockW - 6 - o.px, y0 - o.py, self.winH)
end

-- Réponse (rencontre, bibelot, feu de camp) à la façon B : gros bouton rouge du jeu portant le libellé
-- (icône de l'objet dans une case à gauche), et sous le bouton ce que la réponse donne ou coûte (vert
-- pour un gain, rouge pour une perte ou la raison d'un refus). Survol : liseré d'or, bouton éclairci,
-- libellé blanchi, sans grossir ni bouger (texte stable) ; clic maintenu : assombri.
-- Mise en page : bouton de OPT_BTN de haut en haut de la zone ; libellé sur une ligne dans le bouton
-- moins ses bouts et OPT_MX (paliers OPT_LABEL, puis réduit) ; texte dessous, dans la largeur moins
-- OPT_MX, sur une ligne si possible (paliers OPT_SUB), sinon en lignes équilibrées ; mesures par le client.
local OPT_BTN, OPT_MX, OPT_GAP, OPT_ICON = 50, 14, 7, 34
local OPT_LABEL = { 19, 18, 17, 16, 15, 14 }
local OPT_SUB = { 15, 14, 13.5, 13, 12.5 }
UI.OPT = { btn = OPT_BTN, mx = OPT_MX, gap = OPT_GAP, icon = OPT_ICON, label = OPT_LABEL, sub = OPT_SUB }

-- Largeur d'un texte d'une ligne à la taille s (police du texte fs).
local function textWidth(fs, t, s)
  W.setSize(fs, s)
  fs:SetWordWrap(false)
  fs:SetWidth(0)
  fs:SetText(t)
  return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 0
end

-- Coupe t en n lignes équilibrées (la plus longue la plus courte possible) ; renvoie lignes, largeur.
local function balanced(fs, t, s, n)
  local words = {}
  for w in t:gmatch("%S+") do words[#words + 1] = w end
  if n <= 1 or #words < n then return { t }, textWidth(fs, t, s) end
  local best, bestW
  if n == 2 then
    for k = 1, #words - 1 do
      local a, b = table.concat(words, " ", 1, k), table.concat(words, " ", k + 1)
      local m = max(textWidth(fs, a, s), textWidth(fs, b, s))
      if not bestW or m < bestW then best, bestW = { a, b }, m end
    end
  else
    for i = 1, #words - 2 do
      for k = i + 1, #words - 1 do
        local a, b, c = table.concat(words, " ", 1, i), table.concat(words, " ", i + 1, k), table.concat(words, " ", k + 1)
        local m = max(textWidth(fs, a, s), textWidth(fs, b, s), textWidth(fs, c, s))
        if not bestW or m < bestW then best, bestW = { a, b, c }, m end
      end
    end
  end
  return best, bestW
end

-- Pose un texte : lignes explicites dans une boîte posée, bien plus large et plus haute que le texte
-- (W.looseBox : le client ne recoupe ni ne tronque jamais, à aucune échelle) ; renvoie sa hauteur mesurée
-- (nombre de lignes × hauteur d'une ligne : la hauteur du texte, pas celle de la boîte).
local function setLines(fs, lines, s, zw)
  W.setSize(fs, s)
  fs:SetWordWrap(#lines > 1)
  W.looseBox(fs, #lines, zw)
  fs:SetText(table.concat(lines, "\n"))
  return fs:GetStringHeight() or 0
end

-- (partagés avec UI/TalentView.lua)
UI.textWidth, UI.balancedLines, UI.setLines = textWidth, balanced, setLines

local function plaque(parent)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(300, 118)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local face = W.face(b)
  -- bouton : cadre d'ancrage seulement (aucune région), pièces posées sur le visuel
  b.btn = CreateFrame("Frame", nil, face)
  b.btn:SetPoint("TOPLEFT", face, "TOPLEFT", 0, 0)
  b.btn:SetPoint("TOPRIGHT", face, "TOPRIGHT", 0, 0)
  b.btn:SetHeight(OPT_BTN)
  b.base = W.threeSlice(b.btn, "btn_red", "BACKGROUND", -6, { parent = face })
  b.hot = W.hoverLayer(W.threeSlice(b.btn, "btn_goldred", "BACKGROUND", -5, { parent = face }))
  b.hot:SetAlpha(0)
  b.light = W.lightLayer(W.threeSlice(b.btn, "btn_goldred", "BACKGROUND", -4, { parent = face }))
  b.iconBox = CreateFrame("Frame", nil, face)
  b.iconBox:SetSize(OPT_ICON, OPT_ICON)
  b.slot = W.slotOn(b.iconBox, OPT_ICON, 0, face)
  b.icon = b.slot.icon
  b.label = W.label(face, "bold", OPT_LABEL[1], C.wowGold)
  b.label:SetJustifyH("CENTER")
  b.label:SetWordWrap(false)
  b.labelColor = C.wowGold
  b.sub = W.label(face, "bold", OPT_SUB[1], C.text)
  b.sub:SetJustifyH("CENTER")
  b.sub:SetJustifyV("TOP") -- ancré par le haut dans une boîte plus haute que lui (W.looseBox)
  b.sub:SetWordWrap(true)
  -- Libellé dans le bouton, texte dessous ; renvoie la mise en page retenue.
  b.Layout = function(self, label, sub, w, h, withIcon)
    local cap = self.base.cap or (OPT_BTN * 0.36)
    local iconW = withIcon and (OPT_ICON + 6) or 0
    local lw = w - 2 * cap - 2 * OPT_MX + 16 - iconW
    local fit = { ok = false }
    local ls
    for _, s in ipairs(OPT_LABEL) do
      if textWidth(self.label, label, s) * W.TEXT_SAFE <= lw then ls = s break end
    end
    if not ls then
      ls = OPT_LABEL[#OPT_LABEL]
      local tw = textWidth(self.label, label, ls) * W.TEXT_SAFE
      ls = max(10, floor(ls * lw / max(1, tw) * 10) / 10)
    end
    setLines(self.label, { label }, ls, lw)
    local labelW = textWidth(self.label, label, ls)
    setLines(self.label, { label }, ls, lw)
    -- texte sous le bouton
    local zw = w - 2 * OPT_MX
    local zh = h - OPT_BTN - OPT_GAP
    local sh, slines, ss = 0, {}, OPT_SUB[1]
    if sub ~= "" then
      local cands = {}
      for i = 1, 2 do cands[#cands + 1] = { OPT_SUB[i], 1 } end
      for _, s in ipairs(OPT_SUB) do cands[#cands + 1] = { s, 2 } end
      for _, s in ipairs(OPT_SUB) do cands[#cands + 1] = { s, 3 } end
      for _, c in ipairs(cands) do
        local lines, lwid = balanced(self.sub, sub, c[1], c[2])
        if #lines == c[2] and lwid * W.TEXT_SAFE <= zw then
          local hh = setLines(self.sub, lines, c[1], zw)
          if hh <= zh then sh, slines, ss, fit.ok = hh, lines, c[1], true break end
        end
      end
      if not fit.ok then
        slines = balanced(self.sub, sub, OPT_SUB[#OPT_SUB], 3)
        ss = OPT_SUB[#OPT_SUB]
        sh = setLines(self.sub, slines, ss, zw)
      end
    else
      fit.ok = true
    end
    self.sub:SetShown(sub ~= "")
    -- libellé (et icône) centrés dans le bouton
    local block = labelW + iconW
    self.label:ClearAllPoints()
    self.label:SetPoint("CENTER", self.btn, "CENTER", iconW / 2, 0.5)
    self.iconBox:ClearAllPoints()
    if withIcon then
      self.iconBox:SetPoint("CENTER", self.btn, "CENTER", -block / 2 + OPT_ICON / 2, 0)
    end
    self.sub:ClearAllPoints()
    self.sub:SetPoint("TOP", self.btn, "BOTTOM", 0, -OPT_GAP)
    fit.label, fit.sub, fit.subLines, fit.labelW, fit.lw, fit.zw, fit.zh, fit.subH =
      ls, ss, #slines, labelW, lw, zw, zh, sh
    self.optFit = fit
    return fit
  end
  b.SetOption = function(self, o, w, h)
    self.option = o
    self:SetSize(w, h)
    local sub = o.text or ""
    local col = C.text
    if o.disabled and o.reason then sub, col = o.reason, C.badText
    elseif sub:match("^%+") then col = C.healGreen
    elseif sub:match("^%-") then col = C.badText end
    self.sub:SetTextColor(col[1], col[2], col[3])
    local withIcon = o.item ~= nil
    if withIcon then
      W.setIcon(self.icon, W.itemEntry(o.item.kind, o.item.id), o.item.kind .. ":" .. tostring(o.item.id))
    end
    for _, t in ipairs({ self.slot.bg, self.slot.icon, self.slot.frame, self.slot.hot }) do t:SetShown(withIcon) end
    self.base:Layout(OPT_BTN)
    self.hot:Layout(OPT_BTN)
    self.light:Layout(OPT_BTN)
    self:Layout(o.label or o.id, sub, w, h, withIcon)
    self.base:SetDesaturated(o.disabled and true or false)
    self:SetAlpha(o.disabled and 0.6 or 1)
    -- une réponse impossible ne s'allume pas
    self:hoverPaint(W.animValue(self, "hover"))
    self:Show()
  end
  b:SetScript("OnClick", function(self) chooseOption(self.option) end)
  W.tooltip(b, function(tt, self)
    local o = self.option
    if o and o.item then W.fillItemTooltip(tt, o.item.kind, o.item.id, { reason = o.disabled and o.reason or nil }) end
  end, "ANCHOR_TOP")
  -- survol : le liseré d'or apparaît, le bouton s'éclaircit (comme W.button) ; une réponse impossible
  -- ne s'allume pas
  W.hoverable(b, { paint = function(self, h)
    if not (self.option and not self.option.disabled) then h = 0 end
    W.buttonPaint(self, h)
  end })
  W.pressable(b)
  return b
end

-- Étiquette de prix (ou d'état) : rail sombre du curseur minimal du jeu, pièce d'or et nombre ;
-- t:Set(texte, couleur, prix, trop cher) ; texte vide = cachée. « Trop cher » : nombre en rouge.
local function tagPill(parent)
  local t = CreateFrame("Frame", nil, parent)
  t:SetSize(58, 14)
  local l, m, r = W.wow(t, "slider_l", "BACKGROUND", 0), W.wow(t, "slider_m", "BACKGROUND", 0),
    W.wow(t, "slider_r", "BACKGROUND", 0)
  l:SetSize(9, 14) l:SetPoint("LEFT")
  r:SetSize(9, 14) r:SetPoint("RIGHT")
  m:SetPoint("TOPLEFT", l, "TOPRIGHT") m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT")
  t.coin = t:CreateTexture(nil, "ARTWORK")
  t.coin:SetSize(13, 13)
  t.coin:SetPoint("LEFT", 5, 0)
  W.roundMask(t, t.coin)
  W.setIcon(t.coin, Art.ui.gold, "ui:gold")
  t.text = W.label(t, "heavy", 12.5, C.goldText)
  t.text:SetPoint("CENTER", 0, 0.5)
  t:Hide()
  t.Set = function(self, text, color, isPrice, bad)
    if not text or text == "" then self:Hide() return end
    self.text:SetText(text)
    local c = color or C.goldText
    self.text:SetTextColor(c[1], c[2], c[3])
    self.text:ClearAllPoints()
    if isPrice then
      self.coin:Show()
      self.text:SetPoint("CENTER", 7, 0.5)
      self:SetWidth(max(56, (self.text:GetStringWidth() or 30) + 36))
    else
      self.coin:Hide()
      self.text:SetPoint("CENTER", 0, 0.5)
      self:SetWidth((self.text:GetStringWidth() or 40) + 24)
    end
    self.bad = bad
    self:Show()
  end
  return t
end

-- Objet cliquable (butin, articles du marchand, couchage et grimoire du feu, coffre) : case de barre
-- d'action du jeu (shape "square") ou icône ronde dans le grand anneau doré (shape "round") ; nombre en
-- bas à droite (b.big) ; étiquette dessous (prix : pièce + nombre, rouge si trop cher ; ou texte).
-- Survol : cadre doré (case) ou halo doré (anneau), sans grossir ni bouger (nombre et étiquette stables).
local function groundObject(parent, size, shape)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(size, size)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local face = W.face(b)
  if shape == "round" then
    b.glow = W.skin(face, "glow_round", "BACKGROUND", -8)
    b.glow:SetPoint("CENTER")
    b.glow:SetSize(size * 1.55, size * 1.55)
    b.glow:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1)
    b.glow:SetAlpha(0)
    W.medallionOn(face, size)
    b.icon, b.ring = face.icon, face.ring
  else
    b.slot = W.slotOn(face, size)
    b.icon = b.slot.icon
  end
  b.big = W.label(face, "heavy", 15, C.goldText, "OVERLAY")
  b.big:SetPoint("CENTER", face, "BOTTOMRIGHT", -6, 6)
  b.tag = tagPill(b)
  b.tag:SetPoint("TOP", b, "BOTTOM", 0, -5)
  b.SetTag = function(self, ...) self.tag:Set(...) end
  b.SetRim = function(self, c)
    if self.slot then c = c or Art.rim.silver self.slot.frame:SetVertexColor(c[1], c[2], c[3], 1) end
  end
  W.hoverable(b, { paint = function(self, h)
    if self.active == false then h = 0 end
    if self.glow then self.glow:SetAlpha(0.8 * h) end
    if self.slot then self.slot.hot:SetAlpha(h) end
  end })
  W.tooltip(b, function(tt, self)
    local info = self.info
    if not info then return end
    W.fillItemTooltip(tt, info.kind, info.id, info)
  end, "ANCHOR_TOP")
  return b
end

-- Texte d'une rencontre (direction B) : parchemin Dragonflight, titre et texte à l'encre sombre (sans
-- ombre), centrés ; edge = couleur du titre (rencontre rare : or sombre, histoire : violet sombre).
-- Habillage de quête (rencontre, feu de camp, voie de départ) : mesures dans une table (le fichier est au plafond de
-- 200 variables locales de Lua 5.1)
local QL = { bubbleSeal = 46, bubbleSealDy = 12, campSeal = 34 }
local function bubble(parent)
  local f = W.parchment(parent)
  f:SetSize(470, 96)
  f.title = W.label(f, "bold", 16, C.parchInk, "OVERLAY", false)
  f.title:SetPoint("TOP", 0, -18)
  f.text = W.label(f, "bold", 14, C.parchInk, "OVERLAY", false)
  f.text:SetJustifyH("CENTER")
  f.text:SetWordWrap(true)
  f.text:SetSpacing(3)
  -- rencontre d'une quête de classe (maquette rencontre-B) : aucun mot de plus ; halo de la couleur de la classe
  -- autour du parchemin, sceau de classe à cheval sur son bord haut, titre à l'encre de la classe (QL.bubbleSealDy plus
  -- bas, parchemin d'autant plus haut)
  f.glow = W.classGlow(f, 34, -15, "BACKGROUND", -7)
  f.seal = W.classSeal(f, QL.bubbleSeal)
  f.seal:SetPoint("CENTER", f, "TOP", 0, 4)
  -- questClass : classe de la quête (habillage) ou nil
  f.Set = function(self, title, text, edge, questClass)
    self.title:SetText(title or "")
    local tc = questClass and Art.classInk(questClass) or edge or C.parchInk
    self.title:SetTextColor(tc[1], tc[2], tc[3])
    self.title:ClearAllPoints()
    self.title:SetPoint("TOP", 0, questClass and -(18 + QL.bubbleSealDy) or -18)
    if questClass then
      self.glow:SetClass(questClass)
      self.seal:SetClass(questClass)
    else
      self.glow:Hide()
      self.seal:Hide()
    end
    self.text:SetWidth(self:GetWidth() - 64)
    self.text:ClearAllPoints()
    if title and title ~= "" then
      self.text:SetPoint("TOP", self.title, "BOTTOM", 0, -8)
    else
      self.text:SetPoint("TOP", 0, -20)
    end
    self.text:SetText(text or "")
    local h = (self.text.GetStringHeight and self.text:GetStringHeight()) or 60
    if type(h) ~= "number" or h <= 0 then h = 60 end
    self:SetHeight(h + ((title and title ~= "") and 70 or 42) + (questClass and QL.bubbleSealDy or 0))
  end
  return f
end

---------------------------------------------------------------------------
-- Accueil : classe, clé mythique, départ
---------------------------------------------------------------------------

local Start = { kinds = { "start" } }
UI.register("start", Start)

-- Page de gauche : personnage du joueur et trois cartes différentes du deck de départ.
-- La première et les deux dernières privilégient les cartes propres à la classe.
local function buildProfile(scr, f)
  local paper = W.parchment(f)
  paper:EnableMouse(false)
  at(paper, f, 20, 54, 406, 108)
  scr.identity = W.label(paper, "heavy", 19, C.parchInk, "OVERLAY", false)
  scr.identity:SetPoint("TOP", 0, -16)
  scr.intro = W.label(paper, "bold", 14, C.inkSoft, "OVERLAY", false)
  scr.intro:SetPoint("TOP", 0, -47)
  scr.intro:SetJustifyH("CENTER")
  scr.samples = {}
  for i = 1, 3 do
    local card = W.card(f)
    card:Hide()
    scr.samples[i] = card
  end
end

local function showProfile(scr, chosen)
  local cid, o = chosen.cid, chosen.option
  local cls = ns.Classes[cid]
  scr.identity:SetText(o.label .. "   ·   Level " .. o.level .. "   ·   " .. cls.hp .. " HP")
  local legend = scr.step.path and ns.Cards[scr.step.path]
  scr.intro:SetText(Art.legendIntro[scr.step.path] or Art.classIntro[cid] or o.text or "")
  local unique, seen = {}, {}
  for _, id in ipairs(cls.deck or {}) do
    if not seen[id] then
      unique[#unique + 1], seen[id] = id, true
    end
  end
  local n = min(3, #unique)
  for i, card in ipairs(scr.samples) do
    if i <= n then
      local id = unique[i == 1 and 1 or #unique - n + i]
      id = legend and legend.transforms and legend.transforms[id] or id
      if id ~= card.cardId then card:SetCard(id, false) end
      W.placeCard(card, scr.frame, 223 + (i - (n + 1) / 2) * 124, i == 2 and 446 or 460,
        0.84, scr.frame:GetFrameLevel() + 6, scr.frame:GetFrameLevel() + 12)
      card:Show()
    else
      W.hideCard(card)
    end
  end
end

-- Rangée des classes centrée au-dessus de la difficulté et du départ.
local START_ICON, START_STEP, START_ROW_W, START_TOP = 64, 92, 520, 56
local START_MODE, START_PANEL_Y, START_PANEL_H = 164, 100, 342
UI.START = { icon = START_ICON, step = START_STEP, rowW = START_ROW_W, top = START_TOP, mode = START_MODE,
  panelY = START_PANEL_Y, panelH = START_PANEL_H }

-- Infobulle d'une classe : nom, PV et cartes (accueil), niveau de classe.
local function fillClassTooltip(tt, o)
  tt:AddLine(o.label or "", 1, 0.82, 0)
  if o.text and o.text ~= "" then tt:AddLine(o.text, 1, 1, 1, true) end
  if o.level then tt:AddLine("Level " .. o.level, 1, 1, 1) end
  if not o.selected and o.id and o.id:match("^class:") then tt:AddLine("Click: play this class.", 0.6, 0.6, 0.6) end
end

-- Icône de classe : grand anneau doré, icône ronde, halo doré créé d'avance (éteint) ; choisie : halo
-- tenu, anneau et icône pleins ; sinon assombrie, éclairée au survol (halo en fondu, sans grossir).
local CLASS_DIM = 0.5
local function classIcon(parent)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(START_ICON, START_ICON)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local face = W.face(b)
  b.glow = W.skin(face, "glow_round", "BACKGROUND", -8)
  b.glow:SetPoint("CENTER")
  b.glow:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1)
  b.glow:SetAlpha(0)
  W.medallionOn(face, START_ICON)
  b.icon, b.ring = face.icon, face.ring
  b.Resize = function(self, s)
    self:SetSize(s, s)
    self.face:Resize(s)
    self.glow:SetSize(s * 1.6, s * 1.6)
  end
  b:Resize(START_ICON)
  W.hoverable(b, { paint = function(self, h)
    local sel = self.selected
    local k = sel and 1 or (CLASS_DIM + (1 - CLASS_DIM) * h)
    self.icon:SetVertexColor(k, k, k, 1)
    local rk = sel and 1 or (0.62 + 0.38 * h)
    self.ring:SetVertexColor(rk, rk, rk, 1)
    self.glow:SetAlpha(sel and 0.85 or 0.45 * h)
  end })
  b:SetScript("OnClick", function(btn) chooseOption(btn.option) end)
  W.tooltip(b, function(tt, btn) if btn.option then fillClassTooltip(tt, btn.option) end end, "ANCHOR_TOP")
  b.SetSelected = function(self, on)
    self.selected = on and true or false
    self:hoverPaint(W.animValue(self, "hover"))
  end
  b:Hide()
  return b
end

-- Voie de départ (docs/quetes.md ; maquette path-B2 du 15/12/2026) : sans titre, médaillons ronds de QL.path.size
-- au pas QL.path.dx, centrés dans le panneau, à QL.path.top sous son haut (sous le nom de la classe) ; un anneau
-- vide (aucune légendaire) puis une légendaire par histoire de la classe. Débloquée : icône en couleur ; choisie : halo
-- orange et anneau orangé ; verrouillée : son icône désaturée et assombrie, anneau gris, ni clic ni surbrillance.
-- La hauteur du panneau augmente du même décalage que la difficulté.
QL.path = { top = 151, size = 32, dx = 44, shift = 50, lockedK = 0.5, ringLocked = 0.55, ringNone = 0.75 }
UI.START.path = QL.path

function QL.pathPaint(b, h)
  local o = b.option
  if not o then return end
  local leg = W.LEGENDARY_COLOR
  if o.locked then
    b.glow:SetAlpha(0)
  elseif o.selected then
    b.glow:SetAlpha(o.card and 0.95 or 0.7)
  else
    b.glow:SetAlpha(0.45 * h)
  end
  local gc = o.card and leg or C.gold
  b.glow:SetVertexColor(gc[1], gc[2], gc[3], 1)
end

function QL.pathIcon(parent)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(QL.path.size, QL.path.size)
  local face = W.face(b)
  b.glow = W.skin(face, "glow_round", "BACKGROUND", -8)
  b.glow:SetSize(QL.path.size * 2, QL.path.size * 2)
  b.glow:SetPoint("CENTER")
  b.glow:SetAlpha(0)
  W.medallionOn(face, QL.path.size)
  b.icon, b.ring = face.icon, face.ring
  W.hoverable(b, { paint = QL.pathPaint })
  -- verrouillée : aucun effet (ni clic ni message)
  b:SetScript("OnClick", function(btn)
    if btn.option and not btn.option.locked then chooseOption(btn.option) end
  end)
  W.tooltip(b, function(tt, btn)
    local o = btn.option
    if not o then return end
    if o.locked then tt:AddLine("Locked", 0.6, 0.6, 0.6)
    elseif o.card then
      tt:AddLine(o.label, W.LEGENDARY_TEXT[1], W.LEGENDARY_TEXT[2], W.LEGENDARY_TEXT[3])
      local leg = ns.Cards[o.card]
      tt:AddLine((leg.text:gsub("^Legendary%.\n", "")), 1, 1, 1, true)
      if leg.deckRule then tt:AddLine(leg.deckRule, 0.7, 1, 0.7, true) end
      local d = ns.Cards[leg.spellOverride]
      if d then
        tt:AddLine(" ")
        tt:AddLine(d.name .. "  ·  " .. d.cost .. " mana", 1, 0.8, 0.35)
        tt:AddLine(d.spellRule or d.text, 1, 1, 1, true)
      end
    else tt:AddLine(o.label, 1, 0.82, 0) end
  end, "ANCHOR_TOP")
  b.Paint = function(self, o)
    self.option, self.selected = o, o.selected
    local leg = W.LEGENDARY_COLOR
    if o.card then
      W.setIcon(self.icon, W.cardArt(o.card), "card:" .. o.card)
      self.icon:Show()
      self.icon:SetDesaturated(o.locked and true or false)
      local k = o.locked and QL.path.lockedK or 1
      self.icon:SetVertexColor(k, k, k, 1)
    else
      self.icon:Hide()
    end
    if o.locked then
      self.ring:SetDesaturated(true)
      self.ring:SetVertexColor(QL.path.ringLocked, QL.path.ringLocked, QL.path.ringLocked, 1)
    elseif o.card and o.selected then
      self.ring:SetDesaturated(true)
      self.ring:SetVertexColor(leg[1], 0.62, 0.2, 1)
    else
      self.ring:SetDesaturated(false)
      local k = (o.card or o.selected) and 1 or QL.path.ringNone
      self.ring:SetVertexColor(k, k, k, 1)
    end
    self:hoverPaint(W.animValue(self, "hover"))
  end
  b:Hide()
  return b
end

function Start:Build(f)
  self.hero = heroFigure(f)
  at(self.hero, f, 138, 158, 170, 200)
  buildProfile(self, f)
  local panel = W.dialog(f, "Choose a class", 18)
  at(panel, f, 450, START_PANEL_Y, 560, START_PANEL_H)
  self.panel = panel
  self.title = panel.title
  -- Classes : une rangée d'icônes de classe dans le grand anneau doré, sans texte ; nom, PV, cartes et
  -- niveau dans l'infobulle ; la classe choisie a son halo doré, les autres sont assombries, et son
  -- nom est centré sous la rangée. Autant d'icônes que de classes jouables (Start:Show).
  self.classIcons = {}
  self.className = W.label(panel, "heavy", 17, C.wowGold)
  self.className:Hide()
  -- voie de départ : médaillons (aucune légendaire, une par spécialisation qui en a une ; Start:Show)
  self.pathIcons = {}
  self.modeLabel = W.label(panel, "bold", 15, C.wowGold)
  self.modeLabel:SetText("Difficulty")
  self.modeButtons = {}
  for i = 1, 3 do
    local b = W.button(panel, "", 150, 46, nil, "red", 16)
    b:SetScript("OnClick", function(btn) chooseOption(btn.option) end)
    W.tooltip(b, function(tt, btn)
      local o = btn.option
      if not o then return end
      tt:AddLine(o.label, 1, 0.82, 0)
      tt:AddLine(o.text, 1, 1, 1, true)
      if o.disabled then tt:AddLine(o.reason, 1, 0.45, 0.3, true) end
    end, "ANCHOR_TOP")
    self.modeButtons[i] = b
  end
  -- Uniquement les alertes de sauvegarde et les points de talent après migration.
  self.note = W.label(f, "bold", 15, C.textSoft, "OVERLAY")
  self.note:SetPoint("TOP", panel, "BOTTOM", 0, -10)
  self.note:SetWidth(550)
  self.note:SetJustifyH("CENTER")
  self.note:SetWordWrap(true)
  self.go = W.button(panel, "Start expedition", 230, 50, nil, "gold", 18)
  self.go:SetPoint("BOTTOM", panel, "BOTTOM", 0, 25)
  self.go:SetScript("OnClick", function(btn) chooseOption(btn.option) end)
  self.meta = W.button(f, "Progress", 210, 44, nil, "red", 15)
  at(self.meta, f, 118, 550, 210, 44)
  self.meta:SetScript("OnClick", function(btn) chooseOption(btn.option) end)
  UI.talentView.badgeOn(self.meta, nil) -- pastille des points de talent (créée éteinte)
  self.optionButtons = {}
end

function Start:Show(step)
  self.step = step
  local heroic = ns.Meta.isHeroic(step.mode)
  UI.setStage({ scene = heroic and "night" or "road", board = true, veil = heroic and 0.15 or 0.2 })
  Scene.playerFigure(self.hero)
  self.optionButtons = {}
  local classes, modes, paths, others = {}, {}, {}, {}
  for _, o in ipairs(step.options) do
    if o.group == "class" then classes[#classes + 1] = o
    elseif o.group == "mode" then modes[#modes + 1] = o
    elseif o.group == "path" then paths[#paths + 1] = o
    else others[#others + 1] = o end
  end
  -- voie de départ : médaillons centrés sous le nom de la classe ; le reste descend de dy
  local np = #paths
  for i = #self.pathIcons + 1, np do self.pathIcons[i] = QL.pathIcon(self.panel) end
  local dy = np > 0 and QL.path.shift or 0
  for i, b in ipairs(self.pathIcons) do
    local o = paths[i]
    if o and i <= np then
      b:ClearAllPoints()
      b:SetPoint("TOP", self.panel, "TOP", (i - (np + 1) / 2) * QL.path.dx, -QL.path.top)
      b:Paint(o)
      b:Show()
      self.optionButtons[o.id] = b
    else
      b.option = nil
      b:Hide()
    end
  end
  -- rangée d'icônes de classe, centrée ; pas et taille réduits si les classes ne tiennent pas
  local nc = #classes
  local pitch = min(START_STEP, START_ROW_W / max(nc, 1))
  local size = min(START_ICON, floor(pitch - 20))
  local chosen
  for i = #self.classIcons + 1, nc do self.classIcons[i] = classIcon(self.panel) end
  for i, b in ipairs(self.classIcons) do
    local o = classes[i]
    if o then
      local cid = o.id:match("^class:(.+)$")
      if b.cid ~= cid then
        b.cid = cid
        W.setIcon(b.icon, Art.class(cid), "class:" .. tostring(cid))
      end
      if b.size ~= size then b.size = size b:Resize(size) end
      b:ClearAllPoints()
      b.x = (i - (nc + 1) / 2) * pitch
      b:SetPoint("TOP", self.panel, "TOP", b.x, -START_TOP - (START_ICON - size) / 2)
      b.option = o
      b:SetSelected(o.selected)
      if o.selected then chosen = b end
      b:Show()
      self.optionButtons[o.id] = b
    else
      b.option = nil
      b:Hide()
    end
  end
  -- Titre centré même aux extrémités, y compris avec le titre de vétéran.
  self.className:ClearAllPoints()
  if chosen then
    showProfile(self, chosen)
    local tint = Art.classTint(chosen.cid, 1.25)
    self.className:SetTextColor(tint[1], tint[2], tint[3])
    self.className:SetPoint("TOP", self.panel, "TOP", 0, -START_TOP - START_ICON)
    self.className:SetText(withTitle(chosen.option.label, chosen.cid))
    self.className:Show()
  else
    self.className:Hide()
  end
  self.panel:SetHeight(START_PANEL_H + dy)
  self.modeLabel:ClearAllPoints()
  self.modeLabel:SetPoint("TOP", 0, -START_MODE - dy)
  for i, b in ipairs(self.modeButtons) do
    local o = modes[i]
    b:ClearAllPoints()
    b:SetPoint("TOP", self.panel, "TOP", (i - 2) * 166, -START_MODE - 32 - dy)
    b.option = o
    b:SetText(o.label)
    b.active = not o.disabled
    b:SetSelected(o.selected)
    b.base:SetDesaturated(o.disabled or false)
    b:SetAlpha(o.disabled and 0.45 or o.selected and 1 or 0.8)
    self.optionButtons[o.id] = b
  end
  self.note:SetText(step.text or "")
  self.note:SetShown(step.text ~= nil and step.text ~= "")
  for _, o in ipairs(others) do
    if o.id == "go" then
      self.go.option = o
      self.go:SetText(o.label)
      self.optionButtons[o.id] = self.go
    else
      self.meta.option = o
      self.meta:SetText(o.label)
      -- points de talent à dépenser par la classe choisie : pastille du nombre (UI/TalentView.lua)
      UI.talentView.badgeOn(self.meta, o.badge, o.badgeText)
      self.optionButtons[o.id] = self.meta
    end
  end
end

---------------------------------------------------------------------------
-- Rencontre (et bibelot de classe) : bulle, personnage, plaques de réponses
---------------------------------------------------------------------------

local Choice = { kinds = { "choice", "startRelic", "event" } }
UI.register("choice", Choice)

-- couleur du titre d'une rencontre rare (or sombre) ou d'histoire (violet sombre), sur le parchemin
local RARITY_EDGE = { weather = Art.hex("#204c76"), rare = Art.hex("#7a5200"), story = Art.hex("#55237d"), journey = Art.hex("#10504a") }

function Choice:Build(f)
  self.hero = heroFigure(f)
  self.npc = Scene.figure(f, 170, 200)
  at(self.npc, f, 765, 146, 170, 200)
  self.npc:EnableMouse(false)
  -- nom du PNJ : au-dessus de sa tête, sur l'étage d'interface du personnage (au-dessus des modèles)
  self.speaker = Scene.setName(self.npc, "")
  self.bubble = bubble(f)
  at(self.bubble, f, 397, 68)
  self.buttons = {}
  for i = 1, 4 do
    local b = plaque(f)
    b:Hide()
    self.buttons[i] = b
  end
  self.optionButtons = {}
end

function Choice:Show(step)
  self.step = step
  -- personnage : apparaît quand son modèle est chargé (médaillon si aucun candidat ne charge) ; le
  -- texte et les réponses ne l'attendent pas
  local npcShown = step.kind == "event" and Scene.npcFigure(self.npc, step.npc) or false
  if not npcShown then Scene.npcFigure(self.npc, nil) end
  if step.kind == "event" then
    -- combats que les réponses peuvent lancer : leurs ennemis se chargent pendant la lecture
    local exp = Controller.exp()
    local ev = exp and exp.event and exp.event.id and ns.Events[exp.event.id]
    if ev then Scene.preload(Scene.nextNeeds(nil, Scene.eventFightNeeds(ev, exp))) end
  end
  UI.setStage({ scene = step.scene or Controller.scene(), board = true })
  Scene.playerFigure(self.hero)
  Scene.setName(self.npc, step.kind == "event" and (step.speaker or "") or "")
  local edge = RARITY_EDGE[step.weather and "weather" or step.journey and "journey" or step.rarity or ""]
  self.bubble:SetWidth(npcShown and 440 or 480)
  self.bubble:Set(step.title, step.text, edge, step.questClass)
  at(self.bubble, self.frame, npcShown and 297 or 277, 62)
  self.optionButtons = {}
  local opts = step.options or {}
  local n = min(#opts, #self.buttons)
  local span = n <= 2 and 668 or (n == 3 and 900 or 980)
  local gap = n <= 2 and 28 or 22
  local w = (span - (n - 1) * gap) / max(n, 1)
  local h = n >= 4 and 112 or 118
  local x0 = (Scene.W - span) / 2
  for i, b in ipairs(self.buttons) do
    local o = opts[i]
    if o and i <= n then
      at(b, self.frame, x0 + (i - 1) * (w + gap), 462)
      b:SetOption(o, w, h)
      self.optionButtons[o.id] = b
    else
      b.option = nil
      b:Hide()
    end
  end
end

---------------------------------------------------------------------------
-- Feu de camp : un feu, un couchage (repos), un grimoire (améliorer)
---------------------------------------------------------------------------

local Camp = { kinds = { "campfire" } }
UI.register("campfire", Camp)

-- Feu : centre x, ligne des pieds, taille du cadre du modèle. 140 de large : le halo doré de survol du
-- couchage et du grimoire (1,55 × 74) s'arrête juste avant (x 444 et 599).
local FIRE_X, FIRE_FEET, FIRE_W, FIRE_H = 517, 346, 140, 130

function Camp:Build(f)
  self.hero = heroFigure(f)
  -- Le feu : modèle 3D d'un feu de camp du jeu (Art.campfire, essais et repli : Scene.campfire), posé
  -- au sol sur la ligne des pieds du héros (y 346), entre le couchage et le grimoire, lueur chaude
  -- dessous. 140 × 130 : environ les deux tiers de la hauteur du héros, flammes comprises.
  self.fire = Scene.campfire(f, FIRE_W, FIRE_H)
  at(self.fire, f, FIRE_X - FIRE_W / 2, FIRE_FEET - FIRE_H, FIRE_W, FIRE_H)

  -- couchage et grimoire : médaillons au sol ; leurs plaques sur le plateau (planche ecran_feu.jpg)
  self.rest = groundObject(f, 74, "round")
  at(self.rest, f, 387 - 37, 347 - 37, 74, 74)
  W.setIcon(self.rest.icon, Art.ui.bedroll, "ui:bedroll")
  self.rest:SetScript("OnClick", function(b) chooseOption(b.option) end)
  self.book = groundObject(f, 74, "round")
  at(self.book, f, 657 - 37, 347 - 37, 74, 74)
  W.setIcon(self.book.icon, Art.ui.grimoire, "ui:grimoire")
  self.book:SetScript("OnClick", function(b) chooseOption(b.option) end)
  -- couchage et grimoire au-dessus du feu (modèle et médaillon) : rien d'interface sous un modèle
  for _, obj in ipairs({ self.rest, self.book }) do obj:SetFrameLevel(self.fire.fallback:GetFrameLevel() + 1) end
  self.restPlaque = plaque(f)
  self.bookPlaque = plaque(f)
  -- la plaque et le médaillon s'allument ensemble
  for _, pair in ipairs({ { self.rest, self.restPlaque }, { self.book, self.bookPlaque } }) do
    local obj, pl = pair[1], pair[2]
    obj.onEnterExtra = function() W.hoverEnter(pl) end
    obj.onLeaveExtra = function() W.hoverLeave(pl) end
    pl.onEnterExtra = function() W.hoverEnter(obj) end
    pl.onLeaveExtra = function() W.hoverLeave(obj) end
  end
  self.pile = deckPile(f)
  self.leave = W.button(f, "Back on the road", 210, 44, nil, "red", 15)
  at(self.leave, f, 800, 497, 210, 44)
  self.leave:SetScript("OnClick", function(b) chooseOption(b.option) end)
  -- actions de feu de camp des zones (« campAction:<id> », ns.ZoneRules[zone].campfire) : boutons
  -- au-dessus de « Back on the road », texte et raison en infobulle
  self.extra = {}
  for k = 1, 2 do
    local b = W.button(f, "", 210, 44, nil, "gold", 15)
    at(b, f, 800, 497 - 52 * k, 210, 44)
    b:SetScript("OnClick", function(btn) chooseOption(btn.option) end)
    W.tooltip(b, function(tt, btn)
      local o = btn.option
      if not o then return end
      tt:AddLine(o.label or "", 1, 0.82, 0)
      if o.text then tt:AddLine(o.text, 1, 1, 1, true) end
      if o.disabled and o.reason then tt:AddLine(o.reason, 1, 0.3, 0.3, true) end
    end, "ANCHOR_LEFT")
    -- réponse d'une quête de classe (option questClass) : même habillage discret que la rencontre, sans texte :
    -- halo de la couleur de la classe autour du bouton, sceau de classe sur son bout gauche (cadres de l'écran,
    -- jamais sous le visuel du bouton)
    b.questGlow = W.classGlow(b, 20, -9, "BACKGROUND", -7, f)
    b.questSeal = W.classSeal(f, QL.campSeal, b:GetFrameLevel() + 8)
    b.questSeal:SetPoint("CENTER", b, "LEFT", 4, 0)
    b:Hide()
    self.extra[k] = b
  end
  self.optionButtons = {}
end

function Camp:Show(step)
  self.step = step
  UI.setStage({ scene = "night", board = true })
  Scene.playerFigure(self.hero)
  Scene.showCampfire(self.fire)
  self.pile:Sync()
  self.optionButtons = {}
  local nExtra = 0
  for _, b in ipairs(self.extra) do
    b.option = nil
    b:Hide()
    b.questGlow:Hide()
    b.questSeal:Hide()
  end
  for _, o in ipairs(step.options) do
    if tostring(o.id):match("^campAction:") and nExtra < #self.extra then
      nExtra = nExtra + 1
      local b = self.extra[nExtra]
      b.option = o
      b:SetText(o.label or "")
      if b.SetActive then b:SetActive(not o.disabled) end
      b:Show()
      if o.questClass then
        b.questGlow:SetClass(o.questClass)
        b.questSeal:SetClass(o.questClass)
      end
      self.optionButtons[o.id] = b
    end
    if o.id == "rest" then
      self.rest.option = o
      local heal = (o.text or ""):match("(%d+)")
      self.rest.info = { title = o.label, text = o.text, reason = o.disabled and o.reason or nil }
      self.rest.active = not o.disabled
      self.rest:SetAlpha(o.disabled and 0.5 or 1)
      at(self.restPlaque, self.frame, 385 - 120, 469)
      self.restPlaque:SetOption({ id = o.id, label = o.label, text = heal and ("+" .. heal .. " HP") or o.text,
        disabled = o.disabled, reason = o.reason }, 240, 104)
      self.restPlaque.option = o
      self.optionButtons[o.id] = self.rest
    elseif o.id == "ui:upgrade" then
      self.book.option = o
      self.book.info = { title = o.label, reason = o.disabled and o.reason or nil }
      self.book.active = not o.disabled
      self.book.icon:SetDesaturated(o.disabled and true or false)
      self.book:SetAlpha(o.disabled and 0.5 or 1)
      at(self.bookPlaque, self.frame, 662 - 120, 469)
      self.bookPlaque:SetOption({ id = o.id, label = "Train", text = "Upgrade a card",
        disabled = o.disabled, reason = o.reason }, 240, 104)
      self.bookPlaque.option = o
      self.optionButtons[o.id] = self.book
    elseif o.id == "leave" then
      self.leave.option = o
      self.optionButtons[o.id] = self.leave
    end
  end
end

---------------------------------------------------------------------------
-- Récompense : 3 cartes en grand, butin au sol, deck, « Reprendre la route » ; coffre à ouvrir
---------------------------------------------------------------------------

local Reward = { kinds = { "reward" } }
UI.register("reward", Reward)

-- Planche ecran_recompense.jpg : trois cartes ×1,08 (centres x 407 / 552 / 697, haut du corps y 147),
-- butin à droite, consigne au centre du plateau.
local REWARD_SCALE = 1.08
local REWARD_TOP = 147
local REWARD_CARDS = { 407, 552, 697 }
-- choix « Epic » : titre au-dessus des languettes de coût, consigne décalée à gauche du bouton « Skip »
local REWARD_EPIC_TITLE_Y, REWARD_HINT_X, REWARD_HINT_EPIC_X = 98, 552, 470
-- « Skip » : à gauche de « Back on the road »
local REWARD_SKIP_X, REWARD_SKIP_Y = 810 - 14 - 150, 497

function Reward:Build(f)
  self.hero = heroFigure(f)
  self.bubble = bubble(f)
  self.bubble:SetWidth(480)
  at(self.bubble, f, 277, 44)
  self.epilogue = bubble(f)
  self.epilogue:SetWidth(604)
  at(self.epilogue, f, 215, 58)
  self.epilogue:Hide()
  self.cards = {}
  for i = 1, 4 do
    local c = W.card(f)
    c:SetScript("OnClick", function(card) Reward:Pick(card) end)
    W.setLift(c, W.CARD_LIFT / REWARD_SCALE) -- carte lisible : levée et halo au survol
    c:Hide()
    self.cards[i] = c
  end
  -- butin au sol : bourse (montant), bibelot, fiole
  self.goldBag = groundObject(f, 44, "square")
  at(self.goldBag, f, 878 - 22, 327 - 22, 44, 44)
  W.setIcon(self.goldBag.icon, Art.ui.bag, "ui:bag")
  self.goldBag:SetScript("OnClick", function() Reward:Collect("gold") end)
  self.flask = groundObject(f, 44, "square")
  at(self.flask, f, 934 - 22, 335 - 22, 44, 44)
  self.flask:SetScript("OnClick", function() Reward:Collect("potion") end)
  self.relic = groundObject(f, 44, "square")
  at(self.relic, f, 906 - 22, 273 - 22, 44, 44)
  self.relic:SetScript("OnClick", function() Reward:Collect("relic") end)
  -- coffre fermé
  self.chest = groundObject(f, 110, "round")
  at(self.chest, f, 462, 195, 110, 110)
  W.setIcon(self.chest.icon, Art.ui.chest, "ui:chest")
  self.chest:SetScript("OnClick", function() Reward:OpenChest() end)
  self.loot = CreateFrame("Frame", nil, f) -- compatibilité harnais : butin affiché
  self.loot:SetSize(1, 1)
  self.pile = deckPile(f)
  self.hint = W.label(f, "bold", 15, C.textSoft)
  self.hint:SetPoint("CENTER", f, "TOPLEFT", 552, -519)
  self.hint:SetText("Choose one card, or none.")
  self.leave = W.button(f, "Back on the road", 206, 50, nil, "gold", 18)
  at(self.leave, f, 913 - 103, 519 - 25, 206, 50)
  self.leave:SetScript("OnClick", function() Reward:Leave() end)
  -- choix « Epic » (épique tombée sur un élite) : titre violet au-dessus des cartes, « Skip » à gauche du départ
  self.epicTitle = W.label(f, "heavy", 20, W.EPIC_TEXT, "OVERLAY")
  self.epicTitle:SetPoint("CENTER", f, "TOPLEFT", 552, -REWARD_EPIC_TITLE_Y)
  self.epicTitle:SetText("Epic card")
  self.epicTitle:Hide()
  self.skip = W.button(f, "Skip", 150, 44, nil, "red", 15)
  at(self.skip, f, REWARD_SKIP_X, REWARD_SKIP_Y, 150, 44)
  self.skip:SetScript("OnClick", function(b) chooseOption(b.option) end)
  self.skip:Hide()
  self.optionButtons = {}
end

-- Pose au repos (zone de clic fixe) ; le survol anime le visuel (W.card).
function Reward:PlaceCard(card)
  if not card.cx then return end
  local base = self.frame:GetFrameLevel() + 10 + card.slot
  W.placeCard(card, self.frame, card.cx, card.cy, REWARD_SCALE, base, base + 30)
  card:SetHot(card.hover and true or false)
end

function Reward:Show(step)
  self.step = step
  local exp = Controller.exp()
  local r = exp and exp.reward
  UI.setStage({ scene = Controller.scene(), board = true })
  Scene.playerFigure(self.hero)
  -- Nouveau butin : on le retient au sol tant qu'il n'est pas ramassé (cosmétique).
  if r ~= self.rewardRef then
    self.rewardRef = r
    self.leaving = false
    self.opened = not (r and r.kind == "chest")
    UI.hold = {}
    if r then
      UI.hold.gold = (r.goldGained or 0) > 0 and r.goldGained or nil
      UI.hold.relic = r.relic
      if r.potion and r.potionTaken then
        UI.hold.potion = r.potion
        local pots = Controller.potions() or {}
        for i = #pots, 1, -1 do if pots[i] == r.potion then UI.hold.potionSlot = i break end end
      end
    end
  end
  self.pile:Sync()
  self.optionButtons = {}
  self.cardOptions = {}
  local closed = not self.opened
  if closed then
    self.chest:Show()
    self.chest.info = { title = "Chest" }
  else
    self.chest:Hide()
  end
  -- bulle : texte « après coup » d'une rencontre
  if step.epilogue then
    self.epilogue:Set(nil, step.epilogue)
    self.epilogue:Show()
  else
    self.epilogue:Hide()
  end
  if step.after and not closed then
    self.bubble:Set(step.title, step.after)
    self.bubble:Show()
  else
    self.bubble:Hide()
  end
  local k = 0
  self.leave.option = nil
  self.leave:Hide()
  -- choix « Epic » de une ou deux cartes : centré sous son titre
  local nCards = 0
  for _, o in ipairs(step.options) do if o.card then nCards = nCards + 1 end end
  for _, o in ipairs(step.options) do
    if o.card then
      k = k + 1
      self.cardOptions[k] = o
      local card = self.cards[k]
      if card and not closed then
        card.option, card.slot = o, k
        card.cx = REWARD_CARDS[k] or (407 + (k - 1) * 145)
        if step.epicMode and nCards < 3 then card.cx = REWARD_CARDS[2] + (k - (nCards + 1) / 2) * 145 end
        card.cy = REWARD_TOP + W.CARD_H * REWARD_SCALE / 2
        card:SetCard(o.card.id, o.card.up, { playable = not o.disabled, reason = o.disabled and o.reason or nil })
        self:PlaceCard(card)
        card:SetAlpha(1)
        card:Show()
        self.optionButtons[o.id] = card
      end
    elseif o.id == "takePotion" then
      self.optionButtons[o.id] = self.flask
    elseif o.id == "skipEpic" then
      self.skip.option = o
      self.optionButtons[o.id] = self.skip
    elseif o.id == "leave" then
      self.leave.option = o
      self.leave:Show()
      self.optionButtons[o.id] = self.leave
    end
  end
  for i = k + 1, #self.cards do
    self.cards[i].option, self.cards[i].cx = nil, nil
    W.hideCard(self.cards[i])
  end
  if closed then for i = 1, #self.cards do W.hideCard(self.cards[i]) end end
  -- butin
  local loot = {}
  local hold = UI.hold
  local r2 = r or {}
  self.goldBag.info = r2.goldGained and { title = "Purse", text = "+" .. r2.goldGained .. "g" } or nil
  local anyCard = false
  for _, o in ipairs(step.options) do if o.card then anyCard = true end end
  if anyCard and not closed then self.hint:Show() else self.hint:Hide() end
  -- choix « Epic » (épique tombée sur un élite) : consigne, titre violet, « Skip » à gauche du départ
  local epic = step.epicMode and not closed
  local hint = "Choose one card, or none."
  if epic then
    local full = exp and ns.Expedition.epicIndex(exp) and ns.Expedition.epicFull(exp)
    hint = not full and "Take this epic card, or skip it."
      or ns.Expedition.epicMax() <= 1 and "Replace your epic card, or skip it."
      or "Replace your oldest epic card, or skip it."
  end
  self.hint:SetText(hint)
  self.hint:ClearAllPoints()
  self.hint:SetPoint("CENTER", self.frame, "TOPLEFT", epic and REWARD_HINT_EPIC_X or REWARD_HINT_X, -519)
  if epic then self.epicTitle:Show() self.skip:Show() else self.epicTitle:Hide() self.skip:Hide() end
  if hold.gold and not closed then
    self.goldBag.big:SetText(tostring(hold.gold))
    self.goldBag:Show()
    loot[#loot + 1] = "gold"
  else
    self.goldBag:Hide()
  end
  if r2.relic and hold.relic and not closed then
    self.relic.info = { kind = "relic", id = r2.relic }
    W.setIcon(self.relic.icon, Art.relic(r2.relic), "relic:" .. r2.relic)
    local rel = ns.Relics[r2.relic]
    self.relic:SetRim(Art.rarityRim[rel and rel.rarity or "common"] or Art.rim.silver)
    self.relic:Show()
    loot[#loot + 1] = "relic"
  else
    self.relic:Hide()
  end
  local pendingPotion = r2.potion and not r2.potionTaken
  if r2.potion and (hold.potion or pendingPotion) and not closed then
    self.flask.info = { kind = "potion", id = r2.potion,
      hint = pendingPotion and "Potions full: right-click a potion to discard it." or nil }
    W.setIcon(self.flask.icon, Art.potion(r2.potion), "potion:" .. r2.potion)
    self.flask.icon:SetDesaturated(pendingPotion and true or false)
    self.flask:SetTag(pendingPotion and "No room" or nil, C.badText, false, true)
    self.flask:Show()
    loot[#loot + 1] = "potion"
  else
    self.flask:Hide()
  end
  step.loot = step.loot or {}
  if #step.loot > 0 then self.loot:Show() else self.loot:Hide() end
end

function Reward:OpenChest()
  if self.opened then return end
  self.opened = true
  W.sound("coin")
  local chest = self.chest
  W.tween(0.35, function(p) chest:SetAlpha(1 - p) chest:SetScale(1 + 0.3 * p) end, function()
    chest:Hide() chest:SetAlpha(1) chest:SetScale(1)
  end, chest, "open")
  self:Show(self.step)
end

-- Prend une carte : elle file vers le tas du deck, les autres s'effacent.
function Reward:Pick(card)
  local o = card.option
  if not o then return end
  if o.disabled then UI.flash(o.reason or "Unavailable.") return end
  local g = W.ghostCard(self.frame)
  g:SetFrameLevel(self.frame:GetFrameLevel() + 60)
  g:SetCard(card.cardId, card.cardUp, {})
  local x, y = card.cx, card.cy
  W.sound("pick")
  if UI.choose(o.id) then
    W.fly(g, self.frame, x, y, 67, 519, REWARD_SCALE, 0.4, 1, 0.3, 0.45, function() W.releaseGhost(g) end, 60)
  else
    W.releaseGhost(g)
  end
end

-- Ramasse un objet du butin : il file vers le bandeau.
function Reward:Collect(kind, silent)
  local hold = UI.hold
  local obj = kind == "gold" and self.goldBag or (kind == "relic" and self.relic or self.flask)
  local exp = Controller.exp()
  local r = exp and exp.reward
  if kind == "potion" and r and r.potion and not r.potionTaken then
    local o
    for _, op in ipairs(self.step.options) do if op.id == "takePotion" then o = op end end
    if not o or o.disabled then
      if not silent then UI.flash(o and o.reason or "Potion slots full.") end
      return
    end
    UI.choose("takePotion")
    return
  end
  if not obj:IsShown() or not hold[kind] then return end
  hold[kind] = nil
  if kind == "gold" and not silent and Controller.db().tutorial.phase == "gold" then
    ns.Tutorial.advance(Controller.db())
    ns.TutorialOverlay.refresh()
  end
  if kind == "potion" then hold.potionSlot = nil end
  W.sound(kind == "gold" and "coin" or "pick")
  local x, y = obj.cx or 0, obj.cy or 0
  local tx, ty = UI.bandTarget(kind)
  local p, rel, rp, ox, oy = obj:GetPoint(1)
  local bx, by = (ox or 0) + obj:GetWidth() / 2, -(oy or 0) + obj:GetHeight() / 2
  if p ~= "TOPLEFT" then bx, by = x, y end
  -- en vol, l'objet passe sur la couche du dessus (au-dessus de la barre de titre et du bandeau, rognée
  -- au contenu) ; il reste ancré à l'écran (self.frame couvre le contenu) : coordonnées inchangées
  if obj.landHome then obj.landHome() end
  obj.landHome = W.lift(obj, UI.overlay, UI.overlay:GetFrameLevel() + 20)
  W.tween(0.45, function(t)
    obj:ClearAllPoints()
    obj:SetPoint("CENTER", self.frame, "TOPLEFT", bx + (tx - bx) * t, -(by + (ty - by) * t - 60 * 4 * t * (1 - t)))
    obj:SetAlpha(1 - 0.6 * t)
  end, function()
    obj:Hide()
    if obj.landHome then obj.landHome() obj.landHome = nil end
    obj:SetAlpha(1)
    obj:ClearAllPoints()
    if p then obj:SetPoint(p, rel, rp, ox, oy) end
    UI.refreshInfo()
  end, obj, "collect", W.ease.inOut)
end

function Reward:Leave()
  if self.leaving then return end
  local o = self.leave.option
  if not o then return end
  if o.disabled then UI.flash(o.reason or "Unavailable.") return end
  self.leaving = true
  local any = false
  for _, k in ipairs({ "gold", "relic", "potion" }) do
    if UI.hold[k] then any = true self:Collect(k, true) end
  end
  W.delay((any and 0.5 or 0) * W.pace(), function()
    self.leaving = false
    UI.hold = {}
    if UI.current == self then UI.choose("leave") end
  end)
end

function Reward:OnHide()
  UI.hold = {}
end

---------------------------------------------------------------------------
-- Grille du deck : amélioration, retrait, sélection de rencontre
---------------------------------------------------------------------------

-- « talentEpic » : épiques au départ du talent Veteran's Arsenal (grille des épiques proposables, « Skip »)
local Deck = { kinds = { "deck", "select", "talentEpic" } }
UI.register("deck", Deck)

-- 8 cartes par rangée, 2 rangées visibles ; au-delà, la grille défile à la molette (RowScroll, comme le
-- panneau des cartes) : 16 cartes ou moins, rien ne défile.
local PER_ROW, GRID_ROWS, GRID_SCALE = 8, 2, 0.75
local GRID_SLOTS = PER_ROW * GRID_ROWS
local GRID_TOP, GRID_GAPY = 100, 28 -- haut du corps de la 1re rangée ; écart (languette et plaque du bas)
local GRID_X, GRID_Y, GRID_W, GRID_H = 16, 58, 1002, 358 -- panneau

function Deck:Build(f)
  local panel = W.dialog(f, "", 16)
  at(panel, f, GRID_X, GRID_Y, GRID_W, GRID_H)
  self.panel = panel
  self.title = panel.title
  self.cards = {}
  self.scroll = RowScroll.new(panel, PER_ROW, GRID_ROWS, self.cards, function() self:Layout() end)
  self.scroll:Hook(f)
  self.scroll:Hook(panel)
  for i = 1, GRID_SLOTS do
    local c = W.card(f)
    c:SetFrameLevel(panel:GetFrameLevel() + 5)
    c:SetScript("OnClick", function(card) chooseOption(card.option) end)
    self.scroll:Hook(c)
    -- survol : halo et aperçu à taille réelle (petite carte, W.cardPreviewShow) + aperçu de l'amélioration
    local enter, leave = c.onEnterExtra, c.onLeaveExtra
    c.onEnterExtra = function(card) enter(card) Deck:Preview(card) end
    c.onLeaveExtra = function(card) leave(card) Deck:Preview(card) end
    c:Hide()
    self.cards[i] = c
  end
  self.pile = deckPile(f)
  -- consigne sous la rangée (épiques au départ : une rangée de 7 au plus)
  self.hint = W.label(panel, "bold", 14, C.textSoft, "OVERLAY")
  self.hint:SetWordWrap(false)
  self.hint:Hide()
  self.buttons = {}
  for i = 1, 2 do
    local b = W.button(f, "", 206, i == 1 and 50 or 44, nil, i == 1 and "gold" or "red", i == 1 and 18 or 15)
    b:SetScript("OnClick", function(btn) chooseOption(btn.option) end)
    b:Hide()
    self.buttons[i] = b
  end
  self.optionButtons = {}
end

function Deck:PlaceCard(card)
  if not card.cx then return end
  local base = self.panel:GetFrameLevel() + 5 + card.slot
  W.placeCard(card, self.frame, card.cx, card.cy, GRID_SCALE, base, base + 40)
  self:Preview(card)
end

-- Aperçu de l'amélioration au survol.
function Deck:Preview(card)
  local up = card.hover and true or false
  if card.option and card.option.preview then
    card:SetCard(card.option.card.id, card.option.card.up, { preview = true, showUp = up,
      playable = not card.option.disabled, reason = card.option.disabled and card.option.reason or nil })
  end
  card:SetHot(up)
end

-- Position de défilement gardée tant que l'étape reste la même (rafraîchissement, fenêtre fermée puis
-- rouverte) ; en haut pour une nouvelle étape (autre titre ou autre sorte, ou écran quitté entre-temps).
function Deck:Show(step)
  local fresh = not self.step or self.step.title ~= step.title or self.step.kind ~= step.kind
  self.step = step
  UI.setStage({ scene = Controller.scene(), board = true, veil = 0.35 })
  self.panel:SetTitle(step.title or "")
  self.pile:Sync()
  self.cardOptions, self.otherOptions = {}, {}
  for i = 1, #step.options do
    local o = step.options[i]
    if o.card then self.cardOptions[#self.cardOptions + 1] = o else self.otherOptions[#self.otherOptions + 1] = o end
  end
  self.scroll:SetCount(#self.cardOptions, fresh)
  self:Layout()
  -- épiques au départ (Veteran's Arsenal) : consigne sous la rangée de cartes (une seule rangée)
  if step.kind == "talentEpic" and step.text and #self.cardOptions <= PER_ROW then
    local y = GRID_TOP + W.CARD_H * GRID_SCALE + GRID_GAPY + 18
    local s = 14
    while s > 10 and textWidth(self.hint, step.text, s) * W.TEXT_SAFE > GRID_W - 60 do s = s - 0.5 end
    setLines(self.hint, { step.text }, s, GRID_W - 60)
    self.hint:SetJustifyH("CENTER")
    self.hint:ClearAllPoints()
    self.hint:SetPoint("CENTER", self.frame, "TOPLEFT", GRID_X + GRID_W / 2, -y)
    self.hint:Show()
  else
    self.hint:Hide()
  end
end

-- Écran quitté pour un autre (son cadre caché ; pas la fenêtre seule) : la prochaine étape repart en haut.
function Deck:OnHide()
  if not self.frame:IsShown() then self.step = nil end
end

function Deck:Layout()
  local list = self.cardOptions
  local first = self.scroll:First()
  local cw, ch = W.CARD_W * GRID_SCALE, W.CARD_H * GRID_SCALE
  local gapX = 16
  local rowW = min(PER_ROW, #list) * (cw + gapX) - gapX -- une seule rangée incomplète : centrée
  local x0 = (Scene.W - rowW) / 2
  self.optionButtons = {}
  for i = 1, GRID_SLOTS do
    local card = self.cards[i]
    local o = list[first + i]
    if o then
      local col, row = (i - 1) % PER_ROW, floor((i - 1) / PER_ROW)
      card.cx = x0 + col * (cw + gapX) + cw / 2
      card.cy = GRID_TOP + row * (ch + GRID_GAPY) + ch / 2
      card.option, card.slot = o, i
      card:SetCard(o.card.id, o.card.up, { preview = o.preview, playable = not o.disabled,
        reason = o.disabled and o.reason or nil })
      self:PlaceCard(card)
      card:Show()
      self.optionButtons[o.id] = card
    else
      card.option, card.cx = nil, nil
      W.hideCard(card)
    end
  end
  for i = 1, #self.buttons do
    local b, o = self.buttons[i], self.otherOptions[#self.otherOptions - i + 1]
    if o then
      b.option = o
      b:SetText(o.label or o.id)
      at(b, self.frame, 810 - (i - 1) * 222, i == 1 and 494 or 497, 206, i == 1 and 50 or 44)
      b:SetAlpha(o.disabled and 0.5 or 1)
      b:Show()
      self.optionButtons[o.id] = b
    else
      b.option = nil
      b:Hide()
    end
  end
  self.scroll:PlaceBar(self.panel, GRID_W - 22, GRID_TOP - GRID_Y, GRID_ROWS * (ch + GRID_GAPY) - GRID_GAPY)
end

---------------------------------------------------------------------------
-- Marchand : étal (cartes, bibelots, fioles avec étiquettes de prix), retrait de carte
---------------------------------------------------------------------------

local Shop = { kinds = { "merchant" } }
UI.register("shop", Shop)

-- Planche ecran_marchand.jpg : rangée de cartes ×0,92 (prix en pastille dessous), puis « Bibelots »,
-- « Potions » et « Service » (plaque « Retirer une carte ») ; plateau : deck, or, « Reprendre la route ».
local SHOP_SCALE = 0.92
local SHOP_TOP, SHOP_DX = 81, 150
local SHOP_MARGIN, SHOP_GAP = 16, 2
local SHOP_ITEM_Y, SHOP_ITEM_DX = 365, 104

-- Rangée de cartes de l'étal (1 à 7 : cinq de classe, la neutre, l'épique) : échelle, pas et centre de la
-- première carte. Rangée centrée sur la scène ; échelle SHOP_SCALE et pas SHOP_DX tant que les halos (et
-- l'aura de l'épique, pièce card_glow) tiennent à SHOP_MARGIN des bords (jusqu'à 6 cartes) ; au-delà, le
-- pas se resserre, jusqu'à SHOP_GAP entre les visuels (corps et débords W.PREVIEW_PAD.side), puis
-- l'échelle baisse (arrondie au centième inférieur). La place ne dépend que du nombre de cartes à l'étal,
-- vendues comprises : un achat ne déplace rien.
function Shop.rowLayout(n)
  local CW, side = W.CARD_W, W.PREVIEW_PAD.side
  local g = ns.Skin.card.pieces.card_glow
  local haloW = g[3] * CW                   -- largeur du halo (symétrique autour du corps)
  local cardW = (1 + 2 * side) * CW         -- largeur du visuel
  local avail = Scene.W - 2 * SHOP_MARGIN
  local s, dx = SHOP_SCALE, SHOP_DX
  if n > 1 and (n - 1) * dx + haloW * s > avail then
    dx = (avail - haloW * s) / (n - 1)
    if dx < cardW * s + SHOP_GAP then
      s = floor(100 * (avail - (n - 1) * SHOP_GAP) / ((n - 1) * cardW + haloW)) / 100
      dx = min(SHOP_DX, (avail - haloW * s) / (n - 1))
    end
  end
  return s, dx, Scene.W / 2 - (n - 1) * dx / 2
end

-- Service (retrait de carte) : bouton rouge du jeu, icône dans une case à gauche, libellé doré ;
-- étiquette de prix dessous. Survol : liseré d'or, bouton éclairci, libellé blanchi, sans bouger.
local function serviceButton(parent)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(230, 46)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local face = W.face(b)
  b.base = W.threeSlice(face, "btn_red", "BACKGROUND", -6)
  b.hot = W.hoverLayer(W.threeSlice(face, "btn_goldred", "BACKGROUND", -5))
  b.hot:SetAlpha(0)
  b.light = W.lightLayer(W.threeSlice(face, "btn_goldred", "BACKGROUND", -4))
  b.iconBox = CreateFrame("Frame", nil, face)
  b.iconBox:SetSize(30, 30)
  b.iconBox:SetPoint("CENTER", face, "LEFT", 34, 0)
  b.slot = W.slotOn(b.iconBox, 30, 0, face)
  b.icon = b.slot.icon
  W.setIcon(b.icon, Art.ui.remove, "ui:remove")
  b.label = W.label(face, "bold", 15, C.wowGold)
  b.label:SetPoint("LEFT", face, "LEFT", 58, 0.5)
  b.labelColor = C.wowGold
  b.tag = tagPill(b)
  b.tag:SetPoint("TOP", b, "BOTTOM", 0, -6)
  W.hoverable(b, { paint = function(self, h)
    if self.option and self.option.disabled then h = 0 end
    W.buttonPaint(self, h)
  end })
  W.pressable(b)
  b:hoverPaint(0)
  b:SetScript("OnClick", function(self) chooseOption(self.option) end)
  W.tooltip(b, function(tt, self)
    local o = self.option
    if o and o.disabled and o.reason then tt:AddLine(o.reason, 1, 0.3, 0.3, true) end
  end, "ANCHOR_TOP")
  return b
end

function Shop:Build(f)
  self.discount = W.label(f, "heavy", 18, C.goldText)
  self.discount:SetPoint("TOP", f, "TOP", 0, -551)
  self.cards = {}
  for i = 1, 7 do
    local c = W.card(f)
    c:SetScript("OnClick", function(card) chooseOption(card.option) end)
    W.setLift(c, W.CARD_LIFT / SHOP_SCALE) -- carte lisible : levée et halo au survol (Show : selon l'échelle)
    c:Hide()
    self.cards[i] = c
  end
  self.sections = {}
  for i, t in ipairs({ { "Relics", 57 }, { "Potions", 417 }, { "Service", 757 } }) do
    local l = W.label(f, "bold", 14, C.wowGold)
    l:SetPoint("LEFT", f, "TOPLEFT", t[2], -319)
    l:SetText(t[1])
    self.sections[i] = l
  end
  self.items = {}
  for i = 1, 8 do
    local b = groundObject(f, 46, "square")
    b:SetScript("OnClick", function(btn) chooseOption(btn.option) end)
    b:Hide()
    self.items[i] = b
  end
  -- service : retrait de carte
  self.remove = serviceButton(f)
  at(self.remove, f, 869 - 115, 369 - 23, 230, 46)
  self.remove:Hide()
  self.pile = deckPile(f)
  self.coin = f:CreateTexture(nil, "ARTWORK")
  self.coin:SetSize(34, 34)
  self.coin:SetPoint("CENTER", f, "TOPLEFT", 467, -519)
  W.roundMask(f, self.coin)
  W.setIcon(self.coin, Art.ui.gold, "ui:gold")
  self.gold = W.label(f, "heavy", 30, C.goldText)
  self.gold:SetPoint("LEFT", f, "TOPLEFT", 491, -517)
  self.leave = W.button(f, "Back on the road", 206, 50, nil, "gold", 18)
  at(self.leave, f, 913 - 103, 519 - 25, 206, 50)
  self.leave:SetScript("OnClick", function(b) chooseOption(b.option) end)
  self.optionButtons = {}
end

function Shop:PlaceCard(card)
  if not card.cx then return end
  local base = self.frame:GetFrameLevel() + 10 + card.slot
  W.placeCard(card, self.frame, card.cx, card.cy, self.scale or SHOP_SCALE, base, base + 30)
  card:SetHot(card.hover and true or false)
end

function Shop:Show(step)
  self.step = step
  self.discount:SetText(step.discount and step.title or "")
  self.discount:SetShown(step.discount ~= nil)
  UI.setStage({ scene = "shop", board = true, veil = 0.4 })
  self.pile:Sync()
  local r = Controller.runInfo()
  self.gold:SetText(r and tostring(r.gold) or "")
  local cards, relics, potions, services = {}, {}, {}, {}
  for _, o in ipairs(step.options) do
    if o.card then cards[#cards + 1] = o
    elseif o.item and o.item.kind == "relic" then relics[#relics + 1] = o
    elseif o.item then potions[#potions + 1] = o
    else services[#services + 1] = o end
  end
  self.cardOptions = cards
  self.serviceOptions = services
  self.optionButtons = {}
  local n = min(#cards, #self.cards)
  local sc, dx, x0 = Shop.rowLayout(n)
  self.scale = sc
  -- sous W.PREVIEW_BELOW, petite carte : immobile, aperçu à taille réelle au survol
  local lift = sc >= W.PREVIEW_BELOW and W.CARD_LIFT / sc or 0
  for i = 1, #self.cards do
    local card, o = self.cards[i], cards[i]
    if o and i <= n then
      card.option, card.slot = o, i
      card.cx = x0 + (i - 1) * dx
      card.cy = SHOP_TOP + W.CARD_H * sc / 2
      if card.hoverLift ~= lift then W.setLift(card, lift) end
      card:SetCard(o.card.id, o.card.up, { price = o.price, sold = o.sold, tooPoor = o.disabled and not o.sold,
        playable = true })
      self:PlaceCard(card)
      card:Show()
      self.optionButtons[o.id] = card
    else
      card.option, card.cx = nil, nil
      W.hideCard(card)
    end
  end
  -- Bibelots puis potions : cases sous leur titre, prix en pastille (rouge si trop cher).
  local k = 0
  local function place(list, x0)
    local step = #list > 3 and (SHOP_ITEM_DX * 3 / #list) or SHOP_ITEM_DX
    for i, o in ipairs(list) do
      k = k + 1
      local b = self.items[k]
      if b then
        local x = x0 + (i - 1) * step
        b.cx, b.cy = x, SHOP_ITEM_Y
        at(b, self.frame, x - 23, SHOP_ITEM_Y - 23, 46, 46)
        b.option = o
        b.info = { kind = o.item.kind, id = o.item.id, price = o.price, reason = o.disabled and o.reason or nil }
        W.setIcon(b.icon, W.itemEntry(o.item.kind, o.item.id), o.item.kind .. ":" .. tostring(o.item.id))
        b.icon:SetDesaturated(o.sold and true or false)
        b:SetRim(o.item.kind == "relic" and Art.rarityRim[(ns.Relics[o.item.id] or {}).rarity or "common"]
          or Art.rim.silver)
        if o.sold then b:SetTag("Sold", { 0.6, 0.6, 0.6 })
        else b:SetTag(tostring(o.price), o.disabled and C.badText or C.goldText, true, o.disabled) end
        b.active = not o.disabled
        b:SetAlpha(o.sold and 0.45 or 1)
        b:Show()
        self.optionButtons[o.id] = b
      end
    end
  end
  place(relics, 81)
  place(potions, 441)
  for i = k + 1, #self.items do self.items[i].option = nil self.items[i]:Hide() end
  self.remove:Hide()
  for _, o in ipairs(services) do
    if o.id == "leave" then
      self.leave.option = o
      self.optionButtons[o.id] = self.leave
    else
      local rm = self.remove
      rm.option = o
      rm.label:SetText(o.label or o.id)
      rm.tag:Set(o.price and tostring(o.price) or "", o.disabled and C.badText or C.goldText, true, o.disabled)
      rm:SetAlpha(o.disabled and 0.6 or 1)
      rm:Show()
      self.optionButtons[o.id] = rm
    end
  end
end

---------------------------------------------------------------------------
-- Carte de parcours : façon carte de vol (direction C) dans la fenêtre au cadre métal
---------------------------------------------------------------------------
-- Parchemin (UI-Frame-Neutral-CardParchmentWider) ; étapes : icône ronde dans le petit anneau doré
-- (élite : marqueur de vignette d'élite) ; accessibles en couleur, franchies et hors de portée grisées
-- (hors de portée aussi estompées) ; position : botte ailée de la carte de vol au-dessus de l'étape ;
-- boss : portrait dans le grand anneau, dragon d'or, ruban à son nom ; liens : traits de trajet de taxi
-- (chemin parcouru et départs possibles pleins, le reste estompé). Aucune légende ; infobulle = nom du type.
do
local Map = { kinds = { "map" } }
UI.register("map", Map)

local MAP_X0, MAP_X1, BOSS_X = 110, 790, 910
local MAP_Y0, MAP_Y1 = 150, 450
local NODE = 44            -- étape (élite : 54 ; boss : 78)

function Map:Build(f)
  local sheet = W.parchment(f, "map")
  at(sheet, f, 16, 42, 1002, 562)
  sheet:EnableMouse(false)
  self.parch = sheet
  self.canvas = CreateFrame("Frame", nil, f)
  self.canvas:SetAllPoints()
  self.canvas:SetFrameLevel(sheet:GetFrameLevel() + 2)
  local function line(y, width)
    local rule = W.rect(self.canvas, "BORDER", 1, C.mapEdge, 0.48)
    rule:SetPoint("TOP", self.canvas, "TOP", 0, -y)
    rule:SetSize(width, 1)
  end
  self.title = W.label(self.canvas, "heavy", 27, C.parchInk, "OVERLAY", false)
  self.title:SetPoint("TOP", 0, -80)
  line(125, 320)
  line(480, 650)
  self.caption = W.label(self.canvas, "bold", 16, C.parchInk, "OVERLAY", false)
  self.caption:SetPoint("TOP", 0, -494)
  self.hint = W.label(self.canvas, "bold", 16, C.inkSoft, "OVERLAY", false)
  self.hint:SetPoint("TOP", 0, -522)
  self.nodes = {}
  self.lines = {}
  self.optionButtons = {}
end

local function nodeButton(self, i)
  local b = CreateFrame("Button", nil, self.canvas)
  b:SetSize(NODE, NODE)
  b:SetFrameLevel(self.canvas:GetFrameLevel() + 5)
  local face = W.face(b)
  -- halo (accessibles) : lueur douce, fixe
  b.halo = W.skin(face, "glow_round", "BACKGROUND", 0)
  b.halo:SetPoint("CENTER")
  b.halo:Hide()
  b.icon = W.noSnap(face:CreateTexture(nil, "ARTWORK", nil, 0))
  W.roundMask(face, b.icon)
  b.ring = W.wow(face, "ring_small", "ARTWORK", 1)
  b.ring:SetPoint("CENTER")
  b.big = W.wow(face, "ring_large", "ARTWORK", 1)
  b.big:SetPoint("CENTER")
  b.big:Hide()
  b.elite = W.wow(face, "elite_node", "ARTWORK", 2)
  b.elite:SetPoint("CENTER")
  b.elite:Hide()
  b.dragon = W.wow(face, "elite_dragon", "ARTWORK", 3)
  b.dragon:Hide()
  b.boot = W.wow(face, "boot", "OVERLAY", 0)
  b.boot:SetSize(40, 40)
  b.boot:SetPoint("BOTTOM", face, "TOP", 4, -12)
  b.boot:Hide()
  b.ribbon = W.wow(face, "ribbon", "ARTWORK", 4)
  b.ribbon:SetSize(186, 56)
  b.ribbon:SetPoint("TOP", face, "BOTTOM", 0, 12)
  b.ribbon:Hide()
  b.bossName = W.label(face, "bold", 14, C.parchInk, "OVERLAY", false)
  b.bossName:SetPoint("CENTER", b.ribbon, "CENTER", 0, 2)
  -- surbrillance : lueur dorée (créée d'avance, éteinte), plus vive sur une étape accessible
  b.hl = W.hoverLayer(W.skin(face, "glow_round", "BACKGROUND", 1))
  b.hl:SetPoint("CENTER")
  b.hl:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1)
  b.hl:SetAlpha(0)
  -- survol : la lueur s'allume, l'étape ne grossit pas (le nom du boss reste stable)
  W.hoverable(b, { paint = function(self, h)
    local st = self.node and self.node.state
    self.hl:SetAlpha(h * ((st == "available" or (self.node and self.node.kind == "boss")) and 0.8 or 0.35))
  end })
  b:SetScript("OnClick", function(btn)
    local node = btn.node
    if node and node.state == "available" then W.sound("click") UI.choose(node.id)
    elseif node then UI.flash("Stage out of reach.") end
  end)
  W.tooltip(b, function(tt, btn)
    local node = btn.node
    if node and node.kind == "boss" then
      tt:AddLine(self.step.bossName or node.label, 1, 0.82, 0)
      if self.step.bossTip then tt:AddLine(self.step.bossTip, 1, 1, 1, true) end
    elseif node and node.kind ~= "event" then tt:AddLine(node.label or node.kind, 1, 0.82, 0) end
    if node and node.secret then
      local guardian = ns.Enemies[node.secret.group[1]]
      tt:AddLine("Secret path · " .. guardian.name, 1, 0.52, 0.15)
      tt:AddLine(guardian.roadHint, 1, 1, 1, true)
      if self.step.mode == "mythic" then
        tt:AddLine("Mythic escort: " .. ns.Enemies[node.secret.escort].name, 0.82, 0.6, 1, true)
      end
      tt:AddLine("Win a legendary relic or keep the original fight.", 1, 0.82, 0, true)
    end
    local rule = self.step.heroic
    if node and node.kind == "boss" and rule then
      tt:AddLine(rule.name, 1, 0.52, 0.15)
      tt:AddLine(rule.text, 1, 1, 1, true)
    end
    if self.step.mode == "mythic" and node and (node.kind == "boss" or node.kind == "elite" or node.secret) then
      tt:AddLine(ns.ZoneView.wardTitle(self.step.zone, self.step.bossId, self.step.legacyBalance), 0.82, 0.6, 1, true)
      tt:AddLine(ns.Mythic.wardText(self.step.legacyBalance), 1, 1, 1, true)
    end
  end, "ANCHOR_TOP")
  b.onEnterExtra = function(btn)
    if btn.node and btn.node.state == "available" then self:Preview(btn.node) end
  end
  b.onLeaveExtra = function(btn)
    if btn.node and self.previewNode == btn.node then self:Preview(nil) end
  end
  self.nodes[i] = b
  return b
end

-- Ensemble des étapes encore joignables depuis une ou plusieurs entrées.
-- Les options du contrôleur tiennent déjà compte des raccourcis.
local function routes(nodes, entries)
  local seen = {}
  local function visit(id)
    local n = nodes[id]
    if not n or seen[id] then return end
    seen[id] = true
    for _, to in ipairs(n.links) do visit(to) end
  end
  for _, e in ipairs(entries) do visit(e.id) end
  return seen
end

function Map:Preview(node)
  self.previewNode = node
  local path = node and routes(self.index, { node })
  local nextNames = {}
  for _, n in ipairs(self.step.nodes) do
    local b = self.optionButtons[n.id]
    local mute = path and n.state ~= "done" and n.state ~= "current" and not path[n.id]
    b.face:SetAlpha(mute and 0.32 or 1)
  end
  for k = 1, self.linkCount do
    local edge = self.lines[k]
    local on = path and path[edge.source] and path[edge.target]
    edge:SetAlpha(on and 1 or (path and 0.18 or edge.baseAlpha))
    edge:SetVertexColor(on and 0.85 or 1, on and 0.46 or 1, on and 0.12 or 1)
  end
  if node then
    for _, to in ipairs(node.links) do
      local n = self.index[to]
      nextNames[#nextNames + 1] = n.kind == "boss" and self.step.bossName or n.label
    end
  end
  local stage = node or self.step.options[1] and self.index[self.step.options[1].id]
  local event = self.step.phenomenon
  local tip = self.step.secret and "Secret path revealed   ·   Follow the crown to challenge the guardian."
    or self.step.clue and "A hidden path lies ahead. Watch for a crown after stage two."
  self.caption:SetText(("Stage %d of %d   ·   %s"):format(stage and stage.floor or self.step.floors,
    self.step.floors, node and node.label or event and event.name or "Choose your route"))
  local rule = self.step.heroic
  local warning = self.step.bossName and (self.step.bossName .. (rule and ("   ·   " .. rule.name) or "")
    .. "   ·   Hover over the boss for tactics.")
  self.hint:SetText(#nextNames > 0 and ("Then   " .. table.concat(nextNames, "   /   "))
    or tip or event and event.text or warning or node and self.step.bossName or "Hover over a glowing stage to preview the route.")
end

local function nodePos(node, floors)
  if node.kind == "boss" then return BOSS_X, (MAP_Y0 + MAP_Y1) / 2 end
  local f = node.floor or 1
  local x = MAP_X0 + (f - 1) / max(1, floors - 2) * (MAP_X1 - MAP_X0)
  local y = MAP_Y0 + (node.y or 0.5) * (MAP_Y1 - MAP_Y0)
  return x, y
end

-- step : étape « map » (bossName ; zone : icône du boss de la zone, Art.ui.mapBoss, repli Art.ui.map.boss).
local function paintNode(b, node, step, reachable)
  local st, kind = node.state, node.kind
  local bossName = step.bossName
  local boss = kind == "boss"
  local elite = kind == "elite" and not node.secret
  local cur = st == "current"
  -- case de quête de classe (genre « quest ») : taille d'élite, icône de la classe, anneau et halo à la couleur de la
  -- classe tant que la quête est encore joignable.
  local quest = kind == "quest" and (reachable or cur) and step.class or nil
  local size = node.secret and 56 or boss and 78 or (elite and 54 or kind == "quest" and 48 or NODE)
  b:SetSize(size, size)
  b.hl:SetSize(size * 1.6, size * 1.6)
  b.icon:ClearAllPoints()
  local inset = boss and size * 0.12 or size * 0.16
  b.icon:SetPoint("TOPLEFT", inset, -inset)
  b.icon:SetPoint("BOTTOMRIGHT", -inset, inset)
  local chief = boss and Art.enemies[step.bossId]
  local zoneBoss = chief and chief.icon or boss and step.zone and Art.ui.mapBoss[step.zone]
  if node.secret then
    W.setIcon(b.icon, Art.relics.crown_of_the_fallen, "map:secret")
  elseif kind == "quest" and step.class then
    W.setIcon(b.icon, Art.class(step.class), "class:" .. tostring(step.class))
  else
    W.setIcon(b.icon, zoneBoss or Art.ui.map[kind] or Art.ui.map.event, "map:" .. tostring(kind))
  end
  b.ring:SetSize(size * 1.04, size * 1.04)
  b.big:SetSize(size, size)
  b.elite:SetSize(size, size * W.Wow.pieces.elite_node.ph / W.Wow.pieces.elite_node.pw)
  b.ring:SetShown(not boss and not elite)
  b.big:SetShown(boss)
  b.elite:SetShown(elite)
  b.icon:SetShown(not elite)
  -- Distinguer une étape à venir d'une branche définitivement écartée.
  local live = cur or st == "available" or boss
  local grey = not (live or reachable)
  for _, t in ipairs({ b.icon, b.ring, b.elite }) do
    t:SetDesaturated(grey)
    t:SetAlpha(live and 1 or (reachable and 0.78 or st == "done" and 0.85 or 0.28))
  end
  if st == "done" then b.icon:SetVertexColor(0.8, 0.8, 0.8, 1) else b.icon:SetVertexColor(1, 1, 1, 1) end
  b.ring:SetVertexColor(1, 1, 1, 1)
  if node.secret then
    b.ring:SetVertexColor(1, 0.67, 0.28, 1)
    b.halo:SetSize(size * 2.2, size * 2.2)
    b.halo:SetVertexColor(1, 0.38, 0.05, 1)
    b.halo:SetAlpha(1)
    b.halo:Show()
  elseif quest then
    local reach = st == "available" or cur
    b.icon:SetDesaturated(false)
    b.icon:SetAlpha(reach and 1 or 0.9)
    local r = Art.classTint(quest, 1.15)
    b.ring:SetDesaturated(true)
    b.ring:SetVertexColor(r[1], r[2], r[3], 1)
    b.ring:SetAlpha(1)
    local c = Art.classColor(quest)
    b.halo:SetSize(size * 1.9, size * 1.9)
    b.halo:SetVertexColor(c[1], c[2], c[3], 1)
    b.halo:SetAlpha(reach and 0.95 or 0.6)
    b.halo:Show()
  -- halo léger des étapes accessibles
  elseif st == "available" then
    b.halo:SetSize(size * 2, size * 2)
    b.halo:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1)
    b.halo:SetAlpha(0.95)
    b.halo:Show()
  else
    b.halo:Hide()
  end
  if cur then b.boot:Show() else b.boot:Hide() end
  if boss then
    b.dragon:SetSize(54, 54)
    b.dragon:ClearAllPoints()
    b.dragon:SetPoint("CENTER", b.face, "TOPRIGHT", -6, -8)
    b.dragon:Show()
    b.ribbon:Show()
    b.bossName:SetText(bossName or "")
  else
    b.dragon:Hide()
    b.ribbon:Hide()
    b.bossName:SetText("")
  end
end

-- Trait de trajet de taxi (UI-Taxi-Line) entre deux points : texture couchée, étirée et pivotée (pool).
function Map:Line(k, x1, y1, x2, y2, thick, alpha)
  local t = self.lines[k]
  if not t then
    t = W.wow(self.canvas, "taxi_line", "BACKGROUND", 0)
    self.lines[k] = t
  end
  local dx, dy = x2 - x1, y2 - y1
  local len = math.sqrt(dx * dx + dy * dy)
  t:ClearAllPoints()
  t:SetSize(len, thick)
  t:SetPoint("CENTER", self.frame, "TOPLEFT", (x1 + x2) / 2, -(y1 + y2) / 2)
  t:SetRotation(math.atan2(-dy, dx))
  t.baseAlpha = alpha
  t:Show()
end

function Map:Show(step)
  self.step = step
  local exp = Controller.exp()
  ns.PartyView.map(self, exp and exp.party, exp and exp.zone, exp and not exp.progression)
  UI.setStage({ scene = false, board = false })
  -- étapes accessibles connues : préchargement des modèles de la prochaine scène possible
  Scene.preload(Scene.nextNeeds(Controller.exp()))
  local nodes = step.nodes or {}
  local floors = step.floors or 8
  self.title:SetText((step.heroic and (ns.Meta.modeName(step.mode) .. "   ·   ") or "") .. ns.Zone.name(step.zone))
  self.index = {}
  for _, node in ipairs(nodes) do self.index[node.id] = node end
  local reachable = routes(self.index, step.options)
  local byId, stateOf, pos = {}, {}, {}
  self.optionButtons = {}
  for i = 1, max(#nodes, #self.nodes) do
    local node = nodes[i]
    local b = self.nodes[i] or (node and nodeButton(self, i))
    if node then
      b.node = node
      byId[node.id] = b
      stateOf[node.id] = node.state
      local x, y = nodePos(node, floors)
      pos[node.id] = { x, y }
      paintNode(b, node, step, reachable[node.id])
      b:ClearAllPoints()
      b:SetPoint("CENTER", self.frame, "TOPLEFT", x, -y)
      b:Show()
      self.optionButtons[node.id] = b
    elseif b then
      b.node = nil
      b:Hide()
    end
  end
  -- Traits de trajet : chemin parcouru et départs possibles pleins, le reste estompé.
  local k = 0
  self.linkCount = 0
  for i = 1, #nodes do
    local from = nodes[i]
    for j = 1, #(from.links or {}) do
      local to = from.links[j]
      local p1, p2 = pos[from.id], pos[to]
      if p1 and p2 then
        self.linkCount = self.linkCount + 1
        local s1, s2 = from.state, stateOf[to]
        local walked = (s1 == "done" or s1 == "current") and (s2 == "done" or s2 == "current")
        local nextUp = s1 == "current" and s2 == "available" or (s1 == nil and s2 == "available")
        k = k + 1
        if walked then self:Line(k, p1[1], p1[2], p2[1], p2[2], 27, 1)
        elseif nextUp then self:Line(k, p1[1], p1[2], p2[1], p2[2], 27, 0.95)
        else self:Line(k, p1[1], p1[2], p2[1], p2[2], 22, reachable[from.id] and 0.64 or 0.2) end
        self.lines[k].source, self.lines[k].target = from.id, to
      end
    end
  end
  for i = k + 1, #self.lines do self.lines[i]:Hide() end
  self:Preview(nil)
  self.options = step.options or {}
  for _, o in ipairs(self.options) do
    if not self.optionButtons[o.id] then self.optionButtons[o.id] = byId[o.id] end
  end
end
end -- Map

---------------------------------------------------------------------------
-- Entre deux zones : le décor de la zone suivante, le héros, un panneau (nom de la zone, sa place dans la
-- campagne en pastilles de carte de vol, soin du passage, déblocages du boss vaincu), « Continue »
---------------------------------------------------------------------------
-- Pastilles : zones franchies vertes, zone suivante jaune (plus grande), à venir grises (mêmes pièces que le
-- bandeau). Abandon : bouton Menu du bandeau, comme ailleurs.
-- Déblocages du boss vaincu (step.unlocks, vitrine partagée avec le bilan : Shelf) : le panneau monte
-- (TR_UY), s'élargit vers la droite (le héros est à gauche) de TR_W à TR_UW_MAX selon la vitrine et grandit
-- vers le bas sans descendre sous TR_BOTTOM (bouton « Continue » à y 494) ; nom, pastilles et texte resserrés
-- en haut. Rien de débloqué : panneau et textes comme avant.

local Transit = { kinds = { "transit" } }
UI.register("transit", Transit)

local TR_X, TR_Y, TR_W, TR_H = 280, 70, 560, 250
local TR_PIP, TR_PIP_CUR, TR_PIP_DX = 16, 20, 34
local TR_UY, TR_UW_MAX, TR_BOTTOM, TR_PAD, TR_PAD_B = 44, 700, 486, 24, 20
UI.TR = { x = TR_X, y = TR_Y, w = TR_W, h = TR_H, uy = TR_UY, uwMax = TR_UW_MAX, bottom = TR_BOTTOM }

function Transit:Build(f)
  self.hero = heroFigure(f)
  local panel = W.dialog(f, nil)
  at(panel, f, TR_X, TR_Y, TR_W, TR_H)
  self.panel = panel
  self.title = W.label(panel, "heavy", 28, C.wowGold)
  self.pips = {}
  for i = 1, #ns.Zone.ORDER do
    local d = W.wow(panel, "pip_gray", "ARTWORK", 1)
    d:Hide()
    self.pips[i] = d
  end
  self.text = W.label(panel, "bold", 14, C.textSoft)
  self.text:SetWidth(TR_W - 60)
  self.text:SetJustifyH("CENTER")
  self.text:SetWordWrap(true)
  self.shelf = Shelf.new(f, panel)
  self.shelf.scroll:Hook(f)
  self.go = W.button(f, "Continue", 230, 50, nil, "gold", 18)
  at(self.go, f, 790, 494, 230, 50)
  self.go:SetScript("OnClick", function(btn) chooseOption(btn.option) end)
  self.optionButtons = {}
end

function Transit:OnHide()
  for _, c in ipairs(self.shelf.cards) do W.hideCard(c) end
  if not self.frame:IsShown() then self.shelfKey = nil end
end

function Transit:Show(step)
  self.step = step
  -- décor de la zone suivante (la zone de l'expédition est déjà la nouvelle : Controller.zoneScene)
  UI.setStage({ scene = Controller.scene(), board = true, veil = 0.2 })
  Scene.playerFigure(self.hero)
  self.title:SetText(step.title or "")
  self.text:SetText(inkText(step.text))
  -- avec des déblocages : haut resserré (nom, pastilles, texte), vitrine dessous
  local groups = step.unlocks
  local tight = Shelf.any(groups)
  local titleY, pipY = tight and -18 or -24, tight and -66 or -82
  self.title:ClearAllPoints()
  self.title:SetPoint("TOP", self.panel, "TOP", 0, titleY)
  self.text:ClearAllPoints()
  if tight then
    self.text:SetPoint("TOP", self.panel, "TOP", 0, pipY - 20)
  else
    self.text:SetPoint("TOP", self.title, "BOTTOM", 0, -52)
  end
  local px, py, pw, ph = TR_X, TR_Y, TR_W, TR_H
  local sw, sh = 0, 0
  if tight then
    py = TR_UY
    local textH = tonumber(self.text:GetStringHeight()) or 36
    local top = -pipY + 20 + textH + 14
    local key = tostring(step.from) .. "|" .. tostring(step.title)
    sw, sh = self.shelf:Show(groups, { cx = TR_X + TR_UW_MAX / 2, top = py + top, maxW = TR_UW_MAX - 2 * TR_PAD,
      maxH = TR_BOTTOM - py - top - TR_PAD_B, px = px, py = py, reset = key ~= self.shelfKey })
    self.shelfKey = key
    if sh > 0 then
      pw = max(TR_W, min(TR_UW_MAX, sw + 2 * TR_PAD))
      ph = top + sh + TR_PAD_B
      self.shelf:SetCenter(px + pw / 2, px)
    end
  else
    self.shelf:Hide()
    self.shelfKey = nil
  end
  at(self.panel, self.frame, px, py, pw, ph)
  local n, total = step.pos or 1, step.count or #self.pips
  for i, d in ipairs(self.pips) do
    if i <= total then
      local size = i == n and TR_PIP_CUR or TR_PIP
      W.setWow(d, i < n and "pip_green" or (i == n and "pip_yellow" or "pip_gray"))
      d:SetSize(size, size)
      d:ClearAllPoints()
      d:SetPoint("CENTER", self.panel, "TOP", (i - (total + 1) / 2) * TR_PIP_DX, pipY)
      d:Show()
    else
      d:Hide()
    end
  end
  self.optionButtons = {}
  for _, o in ipairs(step.options or {}) do
    if o.id == "continue" then
      self.go.option = o
      self.go:SetText(o.label or "Continue")
      self.optionButtons[o.id] = self.go
    end
  end
end

---------------------------------------------------------------------------
-- Bilan et journal : panneau d'ardoise, barre de niveau de la classe, journal
---------------------------------------------------------------------------
-- Bilan : sous les barres, ce que l'expédition vient de débloquer (vitrine partagée avec l'écran entre deux
-- zones : Shelf ; step.unlocks), montré tel quel (vraies cartes, cases des bibelots et potions, groupes de la
-- classe et du compte). Le panneau monte et grandit pour l'accueillir (jamais sur les boutons du bas) ; si
-- tout ne tient pas, les rangées défilent.

local Progress = { kinds = { "end", "meta" } }
UI.register("progress", Progress)

-- Panneau : PG_X, PG_Y, PG_W × PG_H au moins ; monté à PG_UP_Y avec des déblocages, son bas jamais sous
-- PG_BOTTOM (boutons du bas à y 494). Barres sous le texte (au moins à PG_BARS de son haut, la méta à
-- PG_BARS_META), vitrine des déblocages sous les barres (PG_SHELF sous le haut de la dernière barre).
local PG_X, PG_W, PG_Y, PG_H, PG_UP_Y, PG_BOTTOM = 167, 700, 64, 352, 40, 488
local PG_BARS, PG_BARS_META, PG_BAR_DY, PG_SHELF, PG_PAD, PG_PAD_B = 170, 110, 54, 40, 30, 22
UI.PG = { bottom = PG_BOTTOM }

function Progress:Build(f)
  local panel = W.dialog(f, nil)
  at(panel, f, 167, 64, 700, 352)
  self.panel = panel
  self.title = W.label(panel, "heavy", 28, C.wowGold)
  self.title:SetPoint("TOP", 0, -20)
  self.text = W.label(panel, "bold", 13.5, C.textSoft)
  self.text:SetPoint("TOP", self.title, "BOTTOM", 0, -10)
  self.text:SetWidth(620)
  self.text:SetJustifyH("CENTER")
  self.text:SetWordWrap(true)
  self.bars = {}
  for i = 1, 5 do
    local b = W.repBar(panel, 440)
    b:Hide()
    self.bars[i] = b
  end
  -- Sous les boutons, hors de la zone défilante des déblocages.
  self.recap = W.label(f, "bold", 15, C.cream)
  self.recap:SetPoint("TOP", f, "TOP", 0, -560)
  self.completed = W.label(f, "bold", 14, W.LEGENDARY_TEXT)
  self.completed:SetPoint("TOP", f, "TOP", 0, -583)
  self.journal = {}
  for i = 1, 8 do
    local fs = W.label(panel, "body", 12, C.textSoft)
    fs:SetWidth(600)
    fs:SetJustifyH("LEFT")
    self.journal[i] = fs
  end
  self.buttons = {}
  for i = 1, 4 do
    local b = W.button(f, "", 220, i == 1 and 50 or 44, nil, i == 1 and "gold" or "red", i == 1 and 18 or 15)
    b:SetScript("OnClick", function(btn) chooseOption(btn.option) end)
    UI.talentView.badgeOn(b, nil) -- pastille des points de talent (« Spend talent points »), créée éteinte
    b:Hide()
    self.buttons[i] = b
  end
  -- déblocages du bilan (vitrine partagée)
  self.shelf = Shelf.new(f, panel)
  self.shelf.scroll:Hook(f)
  self.optionButtons = {}
end

function Progress:OnHide()
  for _, c in ipairs(self.shelf.cards) do W.hideCard(c) end
  if not self.frame:IsShown() then self.shelfKey = nil end
end

function Progress:Show(step)
  self.step = step
  UI.setStage({ scene = step.kind == "end" and Controller.scene() or "road", board = true, veil = 0.45 })
  local up = step.kind == "end" and Shelf.any(step.unlocks)
  local stats = {}
  for _, stat in ipairs(step.recap or {}) do
    stats[#stats + 1] = stat.label .. "  |cffffd660" .. stat.value .. "|r"
  end
  self.recap:SetText(table.concat(stats, "      ·      "))
  self.completed:SetText(step.completed or "")
  self.title:SetText(step.title or "")
  local tc = C.wowGold
  if step.kind == "end" then tc = step.won and C.healGreen or C.badText end
  self.title:SetTextColor(tc[1], tc[2], tc[3])
  self.text:SetText(inkText(step.text))
  local bars = step.bars or {}
  -- barres sous le texte (libellé de la barre au-dessus d'elle : 34 de marge)
  local textH = tonumber(self.text:GetStringHeight()) or 0
  local titleH = tonumber(self.title:GetStringHeight()) or 34
  local y0 = -max(step.kind == "end" and PG_BARS or PG_BARS_META, 20 + titleH + 10 + textH + 34)
  -- panneau : monté et agrandi pour la vitrine des déblocages (sous la dernière barre et son détail)
  local panelY, panelH = PG_Y, PG_H
  if up then
    panelY = PG_UP_Y
    local top = -y0 + (max(#bars, 1) - 1) * PG_BAR_DY + PG_SHELF
    local key = tostring(step.title) .. "|" .. tostring(step.text)
    local _, sh = self.shelf:Show(step.unlocks, { cx = PG_X + PG_W / 2, top = panelY + top, maxW = PG_W - 2 * PG_PAD,
      maxH = PG_BOTTOM - panelY - top - PG_PAD_B, px = PG_X, py = panelY, reset = key ~= self.shelfKey })
    self.shelfKey = key
    panelH = min(PG_BOTTOM - PG_UP_Y, max(PG_H, top + sh + PG_PAD_B))
  else
    self.shelf:Hide()
    self.shelfKey = nil
    -- journal : le panneau s'allonge vers le bas sous la dernière barre et le journal
    local need = -y0 + (max(#bars, 1) - 1) * PG_BAR_DY + 40 + 16 * #(step.journal or {}) + 16
    panelH = min(PG_BOTTOM - PG_Y, max(PG_H, need))
  end
  at(self.panel, self.frame, PG_X, panelY, PG_W, panelH)
  for i, b in ipairs(self.bars) do
    local data = bars[i]
    if data then
      b:ClearAllPoints()
      b:SetPoint("TOP", self.panel, "TOP", 0, y0 - (i - 1) * PG_BAR_DY)
      b:Set(data)
      b:Show()
    else
      b:Hide()
    end
  end
  local jy = y0 - #bars * PG_BAR_DY - 4
  local lines = step.journal or {}
  for i, fs in ipairs(self.journal) do
    local l = lines[i]
    fs:ClearAllPoints()
    fs:SetPoint("TOP", self.panel, "TOP", 0, jy - (i - 1) * 16)
    if l then
      fs:SetText(l.text)
      local c = l.won and C.healGreen or C.textSoft
      fs:SetTextColor(c[1], c[2], c[3])
      fs:Show()
    else
      fs:SetText("")
      fs:Hide()
    end
  end
  self.optionButtons = {}
  local opts = step.options or {}
  for i, b in ipairs(self.buttons) do
    local o = opts[i]
    if o then
      b.option = o
      b:SetText(o.label)
      if i == 1 then at(b, self.frame, 790, 494, 220, 50) else at(b, self.frame, 24 + (i - 2) * 236, 497, 220, 44) end
      -- « Spend talent points » (bilan) : pastille des points à dépenser
      UI.talentView.badgeOn(b, o.badge, o.badgeText)
      b:Show()
      self.optionButtons[o.id] = b
    else
      b.option = nil
      b:Hide()
    end
  end
end

---------------------------------------------------------------------------
-- Progression d'une classe : niveau, expérience, 34 cartes (35 au Rogue) par voie, 6 bibelots
---------------------------------------------------------------------------
-- Une boîte DiamondMetal sur toute la scène. En-tête : icônes des classes (mêmes que l'accueil, la classe
-- affichée au halo d'or ; infobulle = nom et niveau), barre d'expérience (« Level 3 · 20 / 150 »),
-- onglet « Zones » / « Cards », « Log » et « Back ». Dessous, une rangée par voie (départ, puis les trois voies), les cartes
-- dans l'ordre de leur niveau ; les bibelots à droite des cartes de départ. Débloqué : la vraie carte (W.card)
-- ou la case du bibelot, avec son infobulle, agrandie au survol. Verrouillé : dos de carte assombri et
-- désaturé, ou case grisée au point d'interrogation ; l'infobulle ne dit que la condition (« Priest level 4 »).
-- Aucun texte permanent hors des noms de voies. Onglet « Zones » : une colonne par zone de la campagne (nom,
-- état, clés ouvertes et meilleure clé, carte de zone, bibelots de clé +1 / +3 / +5), mêmes règles de verrou
-- (« Win Westfall to unlock », « Win Westfall +3 to unlock »).

local ClassProgress = { kinds = { "classProgress" } }
UI.register("classProgress", ClassProgress)

-- Mise en page (coordonnées de la scène) : cartes à CP_SCALE, CP_PITCH entre deux centres, colonne des
-- voies à gauche (noms à partir de CP_LABEL_X, réduits pour tenir dans CP_LABEL_W), rangées de CP_ROW_H à
-- partir de CP_ROW_TOP ;
-- bibelots en cases de CP_RELIC, pas CP_RELIC_DX, à partir de CP_RELIC_X.
local CP_SCALE, CP_PITCH, CP_X0, CP_LABEL_X, CP_LABEL_W = 0.6, 84, 190, 18, 128
local CP_ROW_TOP, CP_ROW_H = 112, 122
local CP_RELIC, CP_RELIC_DX, CP_RELIC_X, CP_RELIC_LABEL_R = 46, 62, 612, 574
-- L'en-tête conserve la même hauteur dans les cinq vues. Laisser de la place
-- entre Talents et Stories pour la pastille des points.
local CP_TAB, CP_TAB_DX, CP_TAB_X, CP_TAB_Y = 40, 48, 41, 76
local CP_BAR_X, CP_BAR_W = 303, 147
local CP_TABB_H, CP_TABB_Y = 40, 54
local CP_LOG_X, CP_LOG_W, CP_BACK_X, CP_BACK_W = 878, 55, 938, 74
local CP_TABS = {
  { "cards", "Cards", 461, 70 }, { "zones", "Zones", 534, 70 }, { "talents", "Talents", 607, 80 },
  { "stories", "Stories", 699, 76 }, { "collection", "Collection", 778, 96 },
}
-- 36 emplacements : 34 de la grille commune, plus les cartes hors grille (Rogue : Nightblade). Une rangée
-- de plus de CP_ROW_MAX cartes resserre son pas pour garder le même bord droit.
local CP_SLOTS, CP_ROWS, CP_ROW_MAX = 36, 4, 10
-- Onglet « Zones » : colonnes de CP_ZONE_DX à partir de CP_ZONE_TOP (nom, état, clés), carte de zone à
-- CP_ZONE_SCALE, bibelots de clé en cases de CP_ZONE_RELIC au pas CP_ZONE_RELIC_DX.
local CP_ZONE_DX, CP_ZONE_TOP, CP_ZONE_SCALE, CP_ZONE_RELIC, CP_ZONE_RELIC_DX = 140, 162, 0.85, 36, 40
UI.CP = { scale = CP_SCALE, pitch = CP_PITCH, x0 = CP_X0, rowTop = CP_ROW_TOP, rowH = CP_ROW_H,
  relic = CP_RELIC, relicDx = CP_RELIC_DX, relicX = CP_RELIC_X, zoneDx = CP_ZONE_DX, zoneTop = CP_ZONE_TOP,
  zoneScale = CP_ZONE_SCALE, zoneRelic = CP_ZONE_RELIC }

-- Infobulle d'un élément verrouillé : la condition seule.
local function fillLocked(tt, cond)
  if cond then tt:AddLine(cond, 1, 0.3, 0.3) end
end

-- Carte verrouillée : dos de carte du pack, assombri et désaturé, à la taille d'une carte ; rien d'autre.
local function lockedCard(parent)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(W.CARD_W, W.CARD_H)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local face = W.face(b)
  b.isLock = true
  b.back = W.cardBack(face, W.CARD_H, "ARTWORK", 0)
  b.back:SetPoint("CENTER")
  b.back:SetDesaturated(true)
  b.back:SetVertexColor(0.42, 0.42, 0.42, 1)
  -- emplacement d'une carte épique (onglet Zones) : aura violette tenue, dos teinté de violet (SetEpic)
  b.epicGlow = W.skin(face, "card_glow", "BACKGROUND", -8)
  b.epicGlow:SetSize(W.CARD_W * 1.43, W.CARD_H * 1.31)
  b.epicGlow:SetPoint("CENTER")
  b.epicGlow:SetVertexColor(W.EPIC_COLOR[1], W.EPIC_COLOR[2], W.EPIC_COLOR[3], 1)
  b.epicGlow:SetAlpha(W.EPIC_GLOW_ALPHA * 0.8)
  b.epicGlow:Hide()
  b.tint = { 1, 1, 1 }
  b.SetEpic = function(self, on)
    self.epic = on and true or false
    self.tint = on and { 0.85, 0.55, 1 } or { 1, 1, 1 }
    if on then self.epicGlow:Show() else self.epicGlow:Hide() end
    self:hoverPaint(W.animValue(self, "hover"))
  end
  W.hoverable(b, { paint = function(self, h)
    local k = 0.42 + 0.12 * h
    local t = self.tint
    self.back:SetVertexColor(k * t[1], k * t[2], k * t[3], 1)
  end })
  W.tooltip(b, function(tt, self) fillLocked(tt, self.condition) end, "ANCHOR_RIGHT")
  b:Hide()
  return b
end

function ClassProgress:Build(f)
  local panel = W.dialog(f, nil)
  at(panel, f, 6, 40, 1022, 570)
  self.panel = panel
  local lv = panel:GetFrameLevel()
  -- onglets : icônes des classes
  self.tabs = {}
  -- barre d'expérience (W.repBar)
  self.bar = W.repBar(panel, CP_BAR_W)
  at(self.bar, f, CP_BAR_X, 72, CP_BAR_W, 14)
  self.tabBtns, self.tabById = {}, {}
  for i, t in ipairs(CP_TABS) do
    local b = W.button(f, t[2], t[4], CP_TABB_H, nil, "red", 13)
    at(b, f, t[3], CP_TABB_Y, t[4], CP_TABB_H)
    b:SetFrameLevel(lv + 4)
    self.tabById["ptab:" .. t[1]] = b
    b:SetScript("OnClick", function(btn) chooseOption(btn.option) end)
    self.tabBtns[i] = b
  end
  self.tabBtn = self.tabBtns[2] -- (compatibilité)
  self.metaBtn = W.button(f, "Log", CP_LOG_W, CP_TABB_H, nil, "red", 14)
  at(self.metaBtn, f, CP_LOG_X, CP_TABB_Y, CP_LOG_W, CP_TABB_H)
  self.metaBtn:SetScript("OnClick", function(btn) chooseOption(btn.option) end)
  self.back = W.button(f, "Back", CP_BACK_W, 46, nil, "gold", 18)
  at(self.back, f, CP_BACK_X, 51, CP_BACK_W, 46)
  self.back:SetScript("OnClick", function(btn) chooseOption(btn.option) end)
  for _, b in ipairs({ self.metaBtn, self.back }) do
    b:SetFrameLevel(lv + 4)
  end
  UI.talentView.badgeOn(self.tabBtns[3], nil)
  -- noms des voies (colonne de gauche) et titre des bibelots
  self.rowLabels = {}
  for i = 1, CP_ROWS do
    local l = W.label(panel, "bold", 14, C.wowGold, "OVERLAY")
    l:SetJustifyH("LEFT")
    l:SetWordWrap(false)
    self.rowLabels[i] = l
  end
  self.relicLabel = W.label(panel, "bold", 14, C.wowGold, "OVERLAY")
  self.relicLabel:SetJustifyH("RIGHT")
  -- cartes : une vraie carte et une silhouette par emplacement (l'une ou l'autre est montrée)
  self.cards, self.locks = {}, {}
  for i = 1, CP_SLOTS do
    local c = W.card(f)
    c:SetFrameLevel(lv + 5)
    c:Hide()
    self.cards[i] = c
    local k = lockedCard(f)
    k:SetFrameLevel(lv + 5)
    self.locks[i] = k
  end
  -- bibelots : case du jeu (débloqué : icône et infobulle du bibelot ; verrouillé : point d'interrogation grisé)
  self.relics = {}
  for i = 1, 6 do
    local b = W.iconButton(f, CP_RELIC, "square")
    b:SetFrameLevel(lv + 5)
    b:Hide()
    self.relics[i] = b
  end
  -- onglet « Zones » : une colonne par zone (nom, état, clés, carte de zone, bibelots de clé +1 / +3 / +5)
  self.campaign = W.label(panel, "bold", 16, C.wowGold, "OVERLAY")
  self.campaign:SetPoint("TOP", f, "TOP", 0, -118)
  self.zoneCols = {}
  for i = 1, #ns.Zone.ORDER do
    local col = {}
    col.name = W.label(panel, "bold", 14, C.wowGold, "OVERLAY")
    col.name:SetWordWrap(false)
    col.status = W.label(panel, "bold", 14, C.text, "OVERLAY")
    col.status:SetWordWrap(false)
    col.keys = W.label(panel, "bold", 13, C.textSoft, "OVERLAY")
    col.keys:SetWordWrap(false)
    col.card = W.card(f)
    col.card:SetFrameLevel(lv + 5)
    col.card:Hide()
    col.lock = lockedCard(f)
    col.lock:SetFrameLevel(lv + 5)
    col.relics, col.relicLabels = {}, {}
    for k = 1, #ns.Meta.KEY_RELIC_LEVELS do
      local b = W.iconButton(f, CP_ZONE_RELIC, "square")
      b:SetFrameLevel(lv + 5)
      b:Hide()
      col.relics[k] = b
      col.relicLabels[k] = W.label(panel, "bold", 11, C.textSoft, "OVERLAY")
    end
    self.zoneCols[i] = col
  end
  -- onglet « Talents » (UI/TalentView.lua)
  UI.talentView.build(self, f, panel)
  self.optionButtons = {}
end

-- Case de bibelot de l'écran de progression : débloqué (icône et infobulle du bibelot) ou verrouillé
-- (point d'interrogation grisé, infobulle = la condition seule).
local function paintRelicSlot(b, e)
  b.entry = e
  if e.unlocked then
    b:SetItem("relic", e.id)
    b.icon:SetVertexColor(1, 1, 1, 1)
  else
    b.info = { kind = "locked", condition = e.condition }
    W.setIcon(b.icon, Art.ui.locked, "ui:locked")
    b.icon:SetDesaturated(true)
    b.icon:SetVertexColor(0.45, 0.45, 0.45, 1)
    b.icon:Show()
    b.case.frame:SetVertexColor(0.5, 0.5, 0.5, 1)
  end
end

-- Vue « Zones » : colonnes de CP_ZONE_DX centrées dans le panneau ; carte de zone à CP_ZONE_SCALE.
function ClassProgress:ShowZones(zones, shown)
  local n = #ns.Zone.ORDER
  local x0 = 6 + (1022 - n * CP_ZONE_DX) / 2 + CP_ZONE_DX / 2
  local cardH = W.CARD_H * CP_ZONE_SCALE
  local cardCy = CP_ZONE_TOP + 80 + cardH / 2
  local relicY = CP_ZONE_TOP + 80 + cardH + 20
  local STATUS_COLOR = { won = C.healGreen, reached = C.text, ahead = C.textDim, later = C.textDim }
  for i, col in ipairs(self.zoneCols) do
    local z = shown and zones and zones[i]
    if z then
      local cx = x0 + (i - 1) * CP_ZONE_DX
      local function place(fs, y, text, size)
        fs:ClearAllPoints()
        fs:SetPoint("TOP", self.frame, "TOPLEFT", cx, -y)
        fs:SetWidth(CP_ZONE_DX - 8)
        fs:SetJustifyH("CENTER")
        local s = size
        while s > 9 and textWidth(fs, text, s) * W.TEXT_SAFE > CP_ZONE_DX - 8 do s = s - 0.5 end
        setLines(fs, { text }, s, CP_ZONE_DX - 8)
        fs:Show()
      end
      place(col.name, CP_ZONE_TOP, z.name, 14)
      place(col.status, CP_ZONE_TOP + 20, z.statusLabel or "", 14)
      local sc = STATUS_COLOR[z.status] or C.text
      col.status:SetTextColor(sc[1], sc[2], sc[3])
      -- victoires héroïques sur le boss de la zone pour cette classe
      local keyText = ""
      if z.heroicWins > 0 then keyText = "Heroic wins: " .. z.heroicWins end
      if (z.mythicWins or 0) > 0 then keyText = "Heroic " .. z.heroicWins .. " · Mythic " .. z.mythicWins end
      place(col.keys, CP_ZONE_TOP + 42, keyText, 13)
      local e = z.card
      col.card.entry, col.lock.entry = e, e
      if e.unlocked then
        W.hideCard(col.lock)
        col.lock:Hide()
        col.card:SetCard(e.id, false, {})
        col.card.cx, col.card.cy = cx, cardCy
        W.placeCard(col.card, self.frame, cx, cardCy, CP_ZONE_SCALE, self.panel:GetFrameLevel() + 45 + i,
          self.panel:GetFrameLevel() + 80)
        col.card:Show()
      else
        W.hideCard(col.card)
        col.lock.condition = e.condition
        col.lock:SetEpic(e.epic)
        W.placeCenter(col.lock, self.frame, cx, cardCy, CP_ZONE_SCALE)
        W.setLevel(col.lock, self.panel:GetFrameLevel() + 45 + i)
        col.lock:Show()
      end
      local nk = #z.keys
      for k, b in ipairs(col.relics) do
        local ke = z.keys[k]
        local lbl = col.relicLabels[k]
        if ke then
          local rx = cx + (k - (nk + 1) / 2) * CP_ZONE_RELIC_DX
          at(b, self.frame, rx - CP_ZONE_RELIC / 2, relicY, CP_ZONE_RELIC, CP_ZONE_RELIC)
          paintRelicSlot(b, ke)
          b:Show()
          lbl:ClearAllPoints()
          lbl:SetPoint("TOP", self.frame, "TOPLEFT", rx, -(relicY + CP_ZONE_RELIC + 3))
          lbl:SetText(({ "I", "II", "III" })[ke.level])
          lbl:Show()
        else
          b:Hide()
          lbl:Hide()
        end
      end
    else
      col.name:Hide(); col.status:Hide(); col.keys:Hide()
      W.hideCard(col.card)
      col.lock:Hide()
      for k, b in ipairs(col.relics) do b:Hide() col.relicLabels[k]:Hide() end
    end
  end
end

-- Pose une carte (vraie ou silhouette) au repos ; au survol : halo et aperçu à taille réelle à côté
-- (petite carte, W.cardPreviewShow) ; silhouette : son infobulle de condition seulement.
local function placeCP(self, card, slot, cx, cy)
  local lv = self.panel:GetFrameLevel()
  if not card.isLock then
    W.placeCard(card, self.frame, cx, cy, CP_SCALE, lv + 5 + slot, lv + 80)
  else
    W.placeCenter(card, self.frame, cx, cy, CP_SCALE)
    W.setLevel(card, lv + 5 + slot)
  end
  card.cx, card.cy = cx, cy
end

function ClassProgress:Show(step)
  self.step = step
  UI.setStage({ scene = "road", board = true, veil = 0.45 })
  self.optionButtons = {}
  local tabs, others = {}, {}
  for _, o in ipairs(step.options or {}) do
    if o.group == "class" then tabs[#tabs + 1] = o else others[#others + 1] = o end
  end
  for i = #self.tabs + 1, #tabs do
    local b = classIcon(self.panel)
    b:Resize(CP_TAB)
    b:SetFrameLevel(self.panel:GetFrameLevel() + 4)
    self.tabs[i] = b
  end
  local pitch = min(CP_TAB_DX, (CP_BAR_X - CP_TAB_X - 10) / max(1, #tabs - 0.5))
  local size = min(CP_TAB, floor(pitch - 4))
  for i, b in ipairs(self.tabs) do
    local o = tabs[i]
    if o then
      local cid = o.id:match("^pclass:(.+)$")
      if b.cid ~= cid then
        b.cid = cid
        W.setIcon(b.icon, Art.class(cid), "class:" .. tostring(cid))
      end
      b:Resize(size)
      at(b, self.frame, CP_TAB_X + (i - 1) * pitch - size / 2, CP_TAB_Y - size / 2, size, size)
      b.option = o
      b:SetSelected(o.selected)
      b:Show()
      self.optionButtons[o.id] = b
    else
      b.option = nil
      b:Hide()
    end
  end
  self.bar:Set(step.bar)
  -- titre de la classe sous la barre de niveau (« Priest — Dragonslayer »)
  local named = withTitle(step.bar and step.bar.label, step.class)
  if named ~= (step.bar and step.bar.label or "") then self.bar.detail:SetText(named) end
  self.metaBtn.option = nil
  self.metaBtn:Hide() -- (pendant une expédition : pas de journal)
  for _, b in ipairs(self.tabBtns) do b.option = nil b:Hide() end
  for _, o in ipairs(others) do
    local b = o.group == "tab" and self.tabById[o.id] or (o.id == "ui:meta" and self.metaBtn or self.back)
    b.option = o
    b:SetText(o.label)
    if o.group == "tab" then
      b:SetSelected(o.selected)
      if o.id == "ptab:talents" then UI.talentView.badgeOn(b, o.badge, o.badgeText) end
    end
    b:Show()
    self.optionButtons[o.id] = b
  end
  local zonesTab = step.tab == "zones"
  local cardsTab = step.tab == "cards" or not step.tab
  self.campaign:SetText(step.campaign or "")
  self.campaign:SetShown(zonesTab)
  self:ShowZones(step.zones, zonesTab)
  if step.tab == "talents" then UI.talentView.show(self, step) else UI.talentView.hide(self) end
  UI.collectionView.show(self, step)
  -- Rangées de cartes de progression par niveau.
  local slot = 0
  for r = 1, CP_ROWS do
    local row = cardsTab and step.rows and step.rows[r]
    local l = self.rowLabels[r]
    local cy = CP_ROW_TOP + (r - 1) * CP_ROW_H + W.CARD_H * CP_SCALE / 2
    if row then
      -- nom de la voie : 14, réduit s'il ne tient pas dans la colonne
      local name = row.name or ""
      local size = 14
      while size > 10 and textWidth(l, name, size) * W.TEXT_SAFE > CP_LABEL_W do size = size - 0.5 end
      setLines(l, { name }, size, CP_LABEL_W)
      l:ClearAllPoints()
      l:SetPoint("LEFT", self.frame, "TOPLEFT", CP_LABEL_X, -cy)
      l:Show()
      local pitch = #row.cards > CP_ROW_MAX and CP_PITCH * (CP_ROW_MAX - 1) / (#row.cards - 1) or CP_PITCH
      for i, e in ipairs(row.cards) do
        slot = slot + 1
        local card, lock = self.cards[slot], self.locks[slot]
        if card and lock then
          local cx = CP_X0 + (i - 1) * pitch
          card.entry, lock.entry = e, e
          if e.unlocked then
            W.hideCard(lock)
            lock:Hide()
            card:SetCard(e.id, false, {})
            placeCP(self, card, slot, cx, cy)
            card:Show()
          else
            W.hideCard(card)
            lock.condition = e.condition
            placeCP(self, lock, slot, cx, cy)
            lock:Show()
          end
        end
      end
    else
      l:Hide()
    end
  end
  for i = slot + 1, CP_SLOTS do
    W.hideCard(self.cards[i])
    self.locks[i]:Hide()
  end
  -- bibelots, à droite des cartes de départ
  local cy = CP_ROW_TOP + W.CARD_H * CP_SCALE / 2
  self.relicLabel:SetText("Relics")
  W.looseBox(self.relicLabel, 1, 120)
  self.relicLabel:ClearAllPoints()
  self.relicLabel:SetPoint("RIGHT", self.frame, "TOPLEFT", CP_RELIC_LABEL_R, -cy)
  if not cardsTab then self.relicLabel:Hide() else self.relicLabel:Show() end
  for i, b in ipairs(self.relics) do
    local e = cardsTab and step.relics and step.relics[i]
    if e then
      at(b, self.frame, CP_RELIC_X + (i - 1) * CP_RELIC_DX - CP_RELIC / 2, cy - CP_RELIC / 2, CP_RELIC, CP_RELIC)
      paintRelicSlot(b, e)
      b:Show()
    else
      b.entry = nil
      b:Hide()
    end
  end
end

function ClassProgress:OnHide()
  UI.collectionView.hide(self)
  for i = 1, CP_SLOTS do W.hideCard(self.cards[i]) end
  for _, col in ipairs(self.zoneCols) do W.hideCard(col.card) end
end

---------------------------------------------------------------------------
-- Consultation des cartes (par-dessus l'écran) : deck complet, pioche, défausse, consumées
---------------------------------------------------------------------------
-- Grille de vraies cartes (W.card), triées par type, coût puis nom ; la pioche n'est jamais montrée
-- dans l'ordre de tirage. Défilement à la molette ; fermeture par clic hors du panneau, « Fermer », ou
-- avec la fenêtre (Échap). Aucune règle : ne fait que lire l'état.

local DV = { kind = nil, list = {} }
UI.deckView = DV

local DV_X, DV_Y, DV_W, DV_H = 52, 58, 930, 540
local DV_SCALE, DV_ROW, DV_ROWS = 0.72, 8, 3
local DV_GAPX, DV_GAPY = 14, 28 -- (languette de coût et plaque du bas entre deux rangées)
local DV_TOP = DV_Y + 58
local DV_TITLE = { deck = "Deck", draw = "Draw pile", discard = "Discard pile", exhaust = "Exhausted" }
local TYPE_ORDER = { attack = 1, skill = 2, power = 3 }

-- Copie triée : la légendaire, l'épique, puis type, coût, nom, puis non améliorée avant améliorée (l'ordre réel est
-- perdu).
function DV.sorted(list)
  local out = {}
  for i = 1, #(list or {}) do
    local inst = list[i]
    local d = ns.Card.defById(inst.id, inst.up)
    -- l'épique en tête (règle de l'expédition, docs/expedition.md, « Cartes épiques »)
    out[i] = { inst = inst, t = (d.rarity == "legendary" and -1) or (d.rarity == "epic" and 0) or TYPE_ORDER[d.type] or 9, cost = d.cost or 99,
      name = d.name or inst.id,
      up = ns.Card.level(inst), uid = tostring(inst.uid or "") }
  end
  table.sort(out, function(a, b)
    if a.t ~= b.t then return a.t < b.t end
    if a.cost ~= b.cost then return a.cost < b.cost end
    if a.name ~= b.name then return a.name < b.name end
    if a.up ~= b.up then return a.up < b.up end
    return a.uid < b.uid
  end)
  for i = 1, #out do out[i] = out[i].inst end
  return out
end

-- Cartes de la source demandée (nil si indisponible : pas d'expédition, ou pile hors combat).
function DV.source(kind)
  if kind == "deck" then
    local r = Controller.runInfo()
    return r and r.deck
  end
  local c = Controller.combat()
  return c and c[kind]
end

function DV:Build()
  local content = UI.content
  local base = content:GetFrameLevel() + 110
  -- voile cliquable sous le bandeau : un clic hors du panneau ferme
  local veil = CreateFrame("Button", nil, content)
  at(veil, content, 0, Scene.TOP, Scene.W, Scene.H - Scene.TOP)
  veil:SetFrameLevel(base)
  veil:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local shade = W.rect(veil, "BACKGROUND", 0, C.black, 0.5)
  shade:SetAllPoints()
  veil:SetScript("OnClick", function() DV:Close() end)
  veil:Hide()
  self.frame = veil

  local panel = W.dialog(veil, "", 16)
  at(panel, content, DV_X, DV_Y, DV_W, DV_H)
  panel:SetFrameLevel(base + 2)
  self.panel = panel
  -- défilement par rangées et son indicateur (RowScroll, partagé avec la grille du deck)
  self.cards = {}
  self.scroll = RowScroll.new(panel, DV_ROW, DV_ROWS, self.cards, function() DV:Layout() end)
  self.scroll:Hook(veil)
  self.scroll:Hook(panel)
  self.title = panel.title
  self.empty = W.label(panel, "body", 14, C.textSoft)
  self.empty:SetPoint("CENTER", 0, 10)
  self.empty:SetText("No cards.")
  self.close = W.button(panel, "Close", 120, 34, function() DV:Close() end, "red", 14)
  self.close:SetPoint("BOTTOMRIGHT", -16, 14)
  -- talents de l'expédition (lecture seule), en bas à gauche (UI/TalentView.lua)
  self.talents = UI.talentView.deckLine(panel)

  for i = 1, DV_ROW * DV_ROWS do
    local c = W.card(veil)
    self.scroll:Hook(c)
    c:SetScript("OnClick", function(_, button) if button == "RightButton" then DV:Close() end end)
    c:Hide()
    self.cards[i] = c
  end
end

function DV:MaxOffset() return self.scroll:MaxOffset() end

function DV:Layout()
  local cw, ch = W.CARD_W * DV_SCALE, W.CARD_H * DV_SCALE
  local perRow = max(1, min(DV_ROW, #self.list)) -- une seule rangée incomplète : centrée
  local rowW = perRow * (cw + DV_GAPX) - DV_GAPX
  local x0 = DV_X + (DV_W - rowW) / 2
  local first = self.scroll:First()
  local level = self.panel:GetFrameLevel() + 5
  for i, card in ipairs(self.cards) do
    local inst = self.list[first + i]
    if inst then
      local col, row = (i - 1) % DV_ROW, floor((i - 1) / DV_ROW)
      card:SetCard(inst.id, inst.up, inst.from and { from = inst.from } or {})
      W.placeCard(card, UI.content, x0 + col * (cw + DV_GAPX) + cw / 2,
        DV_TOP + row * (ch + DV_GAPY) + ch / 2, DV_SCALE, level + i, level + 60)
      card:SetHot(card.hover and true or false)
      card:Show()
    else
      W.hideCard(card)
    end
  end
  if #self.list == 0 then self.empty:Show() else self.empty:Hide() end
  self.scroll:PlaceBar(self.panel, DV_W - 22, DV_TOP - DV_Y, DV_ROWS * (ch + DV_GAPY) - DV_GAPY)
end

-- Relit la source (l'état a pu changer : potion bue, combat fini…).
function DV:Refresh()
  if not self:IsShown() then return end
  local src = DV.source(self.kind)
  if not src then self:Close() return end
  self.list = DV.sorted(src)
  local n = #self.list
  self.panel:SetTitle((DV_TITLE[self.kind] or "Cards") .. " · " .. n .. " card" .. (n ~= 1 and "s" or ""))
  self.scroll:SetCount(n, self.reset)
  self.reset = false
  UI.talentView.fillDeckLine(self.talents, self.kind == "deck" and Controller.activeTalents() or nil)
  self:Layout()
end

function DV:Open(kind)
  if not UI.content or not DV.source(kind) then return false end
  if not self.frame then self:Build() end
  if GameTooltip then GameTooltip:Hide() end
  self.kind = kind
  self.reset = true
  self.frame:Show()
  ns.TutorialOverlay.hide()
  self:Refresh()
  W.sound("card")
  return true
end

function DV:Close()
  if not self:IsShown() then return end
  for _, card in ipairs(self.cards) do W.hideCard(card) end
  self.frame:Hide()
  self.kind = nil
  ns.TutorialOverlay.helping = nil
  if UI.isShown() and UI.current.frame:IsShown() then ns.TutorialOverlay.refresh() end
  if GameTooltip then GameTooltip:Hide() end
end

function DV:IsShown() return self.frame ~= nil and self.frame:IsShown() and true or false end

-- delta > 0 : vers le bas (une rangée par cran de molette).
function DV:Scroll(delta) self.scroll:Scroll(delta) end

-- Ouvre la source demandée, ou ferme si elle est déjà affichée.
function UI.toggleDeckView(kind)
  if DV:IsShown() and DV.kind == kind then DV:Close() return end
  if not DV:Open(kind) then UI.flash("No cards to show.") end
end

---------------------------------------------------------------------------
-- Remplacement d'une carte épique (une seule par expédition) : confirmation
---------------------------------------------------------------------------
-- Une option qui ferait partir l'épique du deck pour une autre (Controller.epicSwap : récompense « Epic »,
-- épique du marchand, rencontre) ouvre ce panneau par-dessus l'écran : les deux cartes côte à côte (l'actuelle
-- telle qu'elle est, améliorée ou non, à gauche ; la nouvelle, non améliorée, à droite), la question
-- « Replace A with B? » et deux boutons : « Replace » (l'action part) et « Keep A » (rien ne change). Cartes à
-- EC_SCALE, sans levée ni aperçu au survol (halo seulement) ; clic hors du panneau = « Keep ». Construit au
-- premier usage (comme le panneau du deck), jamais pendant un survol.

local EC = { pending = nil }
UI.epicConfirm = EC

local EC_W, EC_H, EC_SCALE = 520, 372, 0.9

function EC:Build()
  local content = UI.content
  local base = content:GetFrameLevel() + 130
  local veil = CreateFrame("Button", nil, content)
  at(veil, content, 0, Scene.TOP, Scene.W, Scene.H - Scene.TOP)
  veil:SetFrameLevel(base)
  veil:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local shade = W.rect(veil, "BACKGROUND", 0, C.black, 0.55)
  shade:SetAllPoints()
  veil:SetScript("OnClick", function() EC:Answer(false) end)
  veil:Hide()
  self.frame = veil
  local x, y = (Scene.W - EC_W) / 2, Scene.TOP + (Scene.H - Scene.TOP - EC_H) / 2
  self.x, self.y = x, y
  local panel = W.dialog(veil, "Epic card", 16)
  at(panel, content, x, y, EC_W, EC_H)
  panel:SetFrameLevel(base + 2)
  self.panel = panel
  self.question = W.label(panel, "heavy", 18, C.wowGold, "OVERLAY")
  self.question:SetPoint("TOP", 0, -26)
  self.question:SetWidth(EC_W - 40)
  self.question:SetJustifyH("CENTER")
  self.question:SetWordWrap(true)
  self.note = W.label(panel, "body", 12.5, C.textSoft, "OVERLAY")
  self.note:SetPoint("TOP", self.question, "BOTTOM", 0, -6)
  self.note:SetWidth(EC_W - 40)
  self.note:SetJustifyH("CENTER")
  local m = ns.Expedition.epicMax()
  self.note:SetText(m <= 1 and "Only one epic card per expedition: the current one leaves the deck."
    or ("Up to %d epic cards per expedition: the oldest leaves the deck."):format(m))
  self.arrow = W.label(panel, "heavy", 30, C.wowGold, "OVERLAY")
  self.arrow:SetText(">")
  self.cards = {}
  for i = 1, 2 do
    local c = W.card(veil)
    c:SetFrameLevel(base + 6)
    c:SetScript("OnClick", function() end)
    c:Hide()
    self.cards[i] = c
  end
  self.oldLabel = W.label(panel, "bold", 12, C.badText, "OVERLAY")
  self.newLabel = W.label(panel, "bold", 12, C.healGreen, "OVERLAY")
  self.oldLabel:SetText("Leaves the deck")
  self.newLabel:SetText("Joins the deck")
  -- l'épique actuelle est améliorée : l'amélioration ne passe pas à la nouvelle (une ligne sous « Leaves »)
  self.lost = W.label(panel, "body", 12, C.textSoft, "OVERLAY")
  self.lost:SetText("The upgrade is lost.")
  self.lost:Hide()
  self.replace = W.button(panel, "Replace", 200, 44, function() EC:Answer(true) end, "gold", 16)
  self.replace:SetPoint("BOTTOMRIGHT", panel, "BOTTOM", -8, 16)
  self.keep = W.button(panel, "Keep", 200, 40, function() EC:Answer(false) end, "red", 14)
  self.keep:SetPoint("BOTTOMLEFT", panel, "BOTTOM", 8, 18)
end

function EC:IsShown() return self.frame ~= nil and self.frame:IsShown() and true or false end

-- Ouvre la confirmation pour l'option id (swap = Controller.epicSwap(id)).
function EC:Open(id, swap)
  if not UI.content then return false end
  if not self.frame then self:Build() end
  if GameTooltip then GameTooltip:Hide() end
  self.pending = id
  local function name(c) return ns.Card.defById(c.id, c.up).name end
  self.question:SetText("Replace " .. name(swap.old) .. " with " .. name(swap.new) .. "?")
  self.keep:SetText("Keep " .. name(swap.old))
  local cw = W.CARD_W * EC_SCALE
  local cy = self.y + 104 + W.CARD_H * EC_SCALE / 2
  local cx = { Scene.W / 2 - cw / 2 - 46, Scene.W / 2 + cw / 2 + 46 }
  local lv = self.panel:GetFrameLevel()
  for i, c in ipairs(self.cards) do
    local e = i == 1 and swap.old or swap.new
    c:SetCard(e.id, e.up, {})
    W.placeCard(c, UI.content, cx[i], cy, EC_SCALE, lv + 4 + i, lv + 8)
    c:Show()
  end
  self.arrow:ClearAllPoints()
  self.arrow:SetPoint("CENTER", UI.content, "TOPLEFT", Scene.W / 2, -cy)
  local ly = cy + W.CARD_H * EC_SCALE / 2 + 12
  self.oldLabel:ClearAllPoints()
  self.oldLabel:SetPoint("TOP", UI.content, "TOPLEFT", cx[1], -ly)
  self.newLabel:ClearAllPoints()
  self.newLabel:SetPoint("TOP", UI.content, "TOPLEFT", cx[2], -ly)
  self.lost:ClearAllPoints()
  self.lost:SetPoint("TOP", self.oldLabel, "BOTTOM", 0, -2)
  -- épique améliorée (palier 1 à 3) : ses améliorations ne passent pas à la nouvelle
  self.lost:SetText(ns.Card.level(swap.old.up) > 1 and "The upgrades are lost." or "The upgrade is lost.")
  if swap.old.up then self.lost:Show() else self.lost:Hide() end
  ns.TutorialOverlay.hide()
  self.frame:Show()
  W.sound("card")
  return true
end

function EC:Close()
  if not self:IsShown() then return end
  for _, c in ipairs(self.cards) do W.hideCard(c) end
  self.frame:Hide()
  if UI.isShown() and UI.current.frame:IsShown() then ns.TutorialOverlay.refresh() end
  if GameTooltip then GameTooltip:Hide() end
end

-- Réponse : vrai = l'action part (l'épique est remplacée), faux = rien ne change.
function EC:Answer(yes)
  local id = self.pending
  self.pending = nil
  self:Close()
  if yes and id then
    W.sound("pick")
    UI.choose(id, true)
  end
end

-- Appelé par UI.choose : vrai si l'option id remplacerait l'épique du deck (la confirmation s'ouvre, l'action
-- attend la réponse).
function UI.confirmEpic(id)
  local swap = Controller.epicSwap and Controller.epicSwap(id)
  if not swap then return false end
  return EC:Open(id, swap)
end
