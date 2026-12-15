-- Carnet de classe. Les filtres et la page sont locaux à la vue. La découverte
-- appartient au compte et n'est jamais provoquée par l'affichage d'une carte.
local _, ns = ...
if not CreateFrame then return end
local UI, W, A, Q, Meta = ns.UI, ns.Widgets, ns.Art, ns.Quest, ns.Meta
local C, at = A.C, ns.Scene.at
local V = {}
local LEFT, TOP = 26, 105
UI.collectionView = V

local function label(f, x, y, size, color, kind)
  local l = W.label(f, kind or "bold", size, color)
  l:SetPoint("CENTER", f, "TOPLEFT", x, -y)
  l:SetWordWrap(false)
  return l
end

local function band(f, x, y, w, h, color, alpha)
  return at(W.rect(f, "BACKGROUND", 0, color, alpha), f, x, y, w, h)
end

local function tint(t, color)
  t:SetTextColor(color[1], color[2], color[3])
end

local function tab(f, x, y, w, text, callback)
  local b = W.button(f, text, w, 34, callback, "red", 13)
  return at(b, f, x, y, w, 34)
end

local function specName(st)
  for _, p in ipairs(ns.Classes[st.class].paths) do
    if p.id == st.spec then return p.name end
  end
  return st.spec
end

-- Le dos de carte ne dévoile pas le texte de la récompense. Les légendaires
-- gardent leur sceau et leur couleur, même avant le premier chapitre.
local function lock(f)
  local b = CreateFrame("Frame", nil, f)
  b:SetSize(W.CARD_W, W.CARD_H)
  b:EnableMouse(true)
  b.glow = W.skin(b, "card_glow", "BACKGROUND", -8)
  b.glow:SetSize(W.CARD_W * 1.43, W.CARD_H * 1.31)
  b.glow:SetPoint("CENTER")
  b.back = W.cardBack(b, W.CARD_H)
  b.back:SetPoint("CENTER")
  b.back:SetDesaturated(true)
  b.seal = W.medallion(b, 47)
  b.seal:SetPoint("CENTER")
  b.seal.icon:SetDesaturated(true)
  W.tooltip(b, function(tt, self)
    tt:AddLine(self.title, 1, 0.82, 0)
    tt:AddLine(self.note, 1, 1, 1, true)
  end)
  b:Hide()
  return b
end

local function setLock(b, id, note)
  local d = ns.Cards[id]
  local leg, epic = d.rarity == "legendary", d.rarity == "epic"
  local tint = leg and W.LEGENDARY_COLOR or epic and W.EPIC_COLOR or C.textSoft
  b.title, b.note = leg and d.name or "Undiscovered card", note
  b.back:SetVertexColor(tint[1] * 0.58, tint[2] * 0.58, tint[3] * 0.58, 1)
  b.glow:SetVertexColor(tint[1], tint[2], tint[3], 1)
  b.glow:SetAlpha(leg and 0.65 or 0.3)
  b.glow:SetShown(leg or epic)
  b.seal:SetShown(leg)
  if leg then W.setIcon(b.seal.icon, W.cardArt(id), "card:" .. id) end
end

-- Un seul lot de cartes par fenêtre, créé à la demande. Les commandes de
-- navigation restent sous le calque du survol des cartes.
local function slot(v, i, entry, x, y, scale)
  local f = v.frame
  local s = v.slots[i]
  if not s then
    s = { card = W.card(f), back = lock(f), caption = W.label(f, "bold", 12, C.textSoft) }
    s.caption:SetWordWrap(false)
    for _, widget in ipairs({ s.card, s.back }) do
      widget:EnableMouseWheel(true)
      widget:SetScript("OnMouseWheel", function(_, d)
        if v.library:IsShown() then v.move(d > 0 and -1 or 1) end
      end)
    end
    v.slots[i] = s
  end
  local level = f:GetFrameLevel()
  s.id, s.seen = entry.id, entry.seen
  if entry.seen then
    s.back:Hide()
    s.card:SetCard(entry.id, false, {})
    W.placeCard(s.card, v.stage, LEFT + x, TOP + y, scale, level + 8 + i, level + 60)
    s.card:Show()
  else
    W.hideCard(s.card)
    setLock(s.back, entry.id, entry.note)
    W.placeCenter(s.back, f, x, y, scale)
    s.back:Show()
  end
  local l = s.caption
  l:ClearAllPoints()
  l:SetPoint("CENTER", f, "TOPLEFT", x, -(y + W.CARD_H * scale / 2 + 24))
  W.fitText(l, entry.caption or "", scale >= 1 and 14 or 11.5, scale >= 1 and 260 or 119, 8.5)
  tint(l, entry.color or C.textSoft)
  l:Show()
end

local function clear(v)
  for _, s in ipairs(v.slots) do
    W.cardPreviewHide(s.card)
    W.hideCard(s.card)
    s.back:Hide()
    s.caption:Hide()
    s.id, s.seen = nil, nil
  end
end

local function displayStory(v)
  clear(v)
  local meta, st = ns.Persist.db.meta, ns.Quests[v.sid]
  local done = Q.doneIn(meta.quests, v.sid)
  for _, b in ipairs(v.stories) do b:SetSelected(b.sid == v.sid) end
  v.title:SetText(st.name)
  v.speaker:SetText(st.npc .. "   ·   " .. done .. " / " .. #st.chapters .. " chapters")
  local run = ns.Persist.db.current
  local q = run and run.quest
  for i, ch in ipairs(st.chapters) do
    local col = v.cols[i]
    local event = ns.Events[ch.event]
    local id = i == 3 and st.legendary or ch.reward[1][2]
    local earned, nextUp = i <= done, i == done + 1
    local status = earned and "Completed" or (nextUp and "Next chapter" or "Locked")
    if q and q.story == st.id and q.chapter == i and not earned then
      status = ({ active = "In progress", pending = "Available", declined = "Declined this run" })[q.status] or status
    end
    local color = earned and C.healGreen or (nextUp and C.wowGold or C.textDim)
    tint(col.state, color)
    col.state:SetText(status)
    col.line:SetColorTexture(color[1], color[2], color[3], 0.62)
    col.name:SetText(event.name)
    col.zone:SetText(("Chapter %s   ·   %s"):format(({ "I", "II", "III" })[i], ns.Zone.name(ch.zone)))
    local item = ch.item.card and ns.Cards[ch.item.card] or ns.Relics[ch.item.relic]
    local caption = earned and ("From " .. item.name) or ns.Cards[id].name
    if i == 3 and #st.legendaries > 1 then caption = ns.Cards[id].name .. "  +" .. (#st.legendaries - 1) end
    slot(v, i, {
      id = id, seen = earned, caption = caption, color = i == 3 and W.LEGENDARY_TEXT or C.text,
      note = ("Complete chapter %d of %s in %s or later."):format(i, st.name, ns.Zone.name(ch.zone)),
    }, col.x, 266, 1)
  end
  local ch = st.chapters[done + 1]
  if not ch then
    v.note:SetText(#st.legendaries == 1 and "Story complete. Choose your legendary at the start of an expedition."
      or "Story complete. Choose one of four legendary paths at the start of an expedition.")
  elseif q and q.story == v.sid and q.status == "active" then
    local item = ch.item.card and ns.Cards[ch.item.card] or ns.Relics[ch.item.relic]
    v.note:SetText("Read the clue on " .. item.name .. " to advance this chapter.")
  else
    v.note:SetText(("Look for %s in %s on a class quest."):format(st.npc, ns.Zone.name(ch.zone)))
  end
end

local function showStories(v, cid)
  local meta = ns.Persist.db.meta
  local ids = Q.stories(cid)
  local run = ns.Persist.db.current
  local current = run and run.quest and run.quest.story
  if not v.sid or ns.Quests[v.sid].class ~= cid then
    local cs = meta.classes[cid]
    v.sid = current and ns.Quests[current] and ns.Quests[current].class == cid and current
      or Q.pick(cid, meta.quests, cs and cs.spec) or ids[1]
  end
  for i, b in ipairs(v.stories) do
    local sid = ids[i]
    b.sid = sid
    if sid then
      local st = ns.Quests[sid]
      b:SetText(specName(st) .. "  " .. Q.doneIn(meta.quests, sid) .. "/" .. #st.chapters)
      at(b, v.storyFrame, 496 - 108 * #ids + 216 * (i - 1), 3, 206, 34)
      b:Show()
    else b:Hide() end
  end
  displayStory(v)
end

local function buildStories(v)
  local f = CreateFrame("Frame", nil, v.frame)
  f:SetAllPoints(v.frame)
  v.storyFrame, v.stories, v.cols = f, {}, {}
  for i = 1, 3 do
    v.stories[i] = tab(f, 0, 0, 206, "", function(b) v.sid = b.sid displayStory(v) end)
    local x = 491 + (i - 2) * 326
    local col = { x = x }
    band(f, x - 156, 100, 312, 324, C.black, 0.32)
    col.line = band(f, x - 156, 100, 312, 2, C.wowGold, 0.62)
    col.zone = label(f, x, 120, 13, C.textSoft)
    col.name = label(f, x, 142, 17, C.wowGold)
    col.state = label(f, x, 403, 13, C.text)
    v.cols[i] = col
  end
  v.title = label(f, 491, 58, 20, C.wowGold)
  v.speaker = label(f, 491, 82, 13, C.textSoft)
  v.note = label(f, 491, 446, 14, C.text)
  v.toCollection = tab(f, 385, 461, 212, "View legendary paths", function()
    v.filter, v.page = "legends", 1
    UI.choose("ptab:collection")
  end)
end

-- La collection de base exclut les jetons temporaires et les cartes de quête
-- injouables. Les variantes sont regroupées par carte qui les fournit.
local PAGE = 16
local function entries(meta, cid, filter)
  local list, count = {}, 0
  local function add(id, caption, note, seen)
    if seen == nil then seen = Meta.discovered(meta, id) end
    if seen then count = count + 1 end
    list[#list + 1] = { id = id, caption = caption, seen = seen, note = note }
  end
  if filter == "legends" then
    for _, leg in ipairs(Q.legendaries(meta, cid)) do
      local st = ns.Quests[leg.story]
      add(leg.id, ns.Cards[leg.id].name, "Complete " .. st.name .. " to unlock this path.", leg.unlocked)
    end
  elseif filter == "class" or filter == "neutral" then
    for id, d in pairs(ns.Cards) do
      local include = filter == "class" and d.class == cid or filter == "neutral" and d.neutral and not d.class
      if include and not d.variant and not d.token and not d.classSpell and not ns.Card.locked(d) then
        local note = "Add this card to your deck to discover it."
        if d.questUnlock then
          local sid, n = unpack(d.questUnlock)
          note = ("Complete chapter %d of %s."):format(n, ns.Quests[sid].name)
        end
        add(id, nil, note)
      end
    end
  else
    local owner = ns.Cards[filter]
    local active = Meta.discovered(meta, filter)
    if owner.spellOverride then
      add(owner.spellOverride, "Class spell", "Unlock " .. owner.name .. " to learn its spell.", active)
    end
    local function addMap(map)
      for original, alt in pairs(map or {}) do
        local source = ns.Cards[original].name
        local note = active and ("Discover " .. source .. " to reveal this variant.")
          or ("Discover " .. owner.name .. " to reveal its variants.")
        add(alt, source, note)
      end
    end
    addMap(owner.transforms)
    addMap(owner.alternates)
    addMap(owner.faces)
  end
  -- Les cartes connues sont groupées en tête et triées par nom, à clé égale
  -- l'identifiant garde la même page entre deux ouvertures.
  if filter ~= "legends" then
    table.sort(list, function(a, b)
      if a.seen ~= b.seen then return a.seen end
      local da, db = ns.Cards[a.id], ns.Cards[b.id]
      if (da.classSpell or false) ~= (db.classSpell or false) then return da.classSpell end
      if da.name ~= db.name then return da.name < db.name end
      return a.id < b.id
    end)
  end
  return list, count
end

local function displayPage(v)
  clear(v)
  local meta = ns.Persist.db.meta
  local list, count = entries(meta, v.cid, v.filter)
  v.pageCount = math.max(1, math.ceil(#list / PAGE))
  v.page = math.max(1, math.min(v.page, v.pageCount))
  v.prev:SetActive(v.page > 1)
  v.next:SetActive(v.page < v.pageCount)
  v.pages:SetShown(v.pageCount > 1)
  v.toStories:SetShown(v.filter == "legends")
  v.counter:SetText(v.page .. " / " .. v.pageCount)
  for _, b in ipairs(v.filters) do b:SetSelected(b.key == v.filter) end
  for _, b in ipairs(v.owners) do b.glow:SetShown(b.id == v.filter) end
  local leg = v.filter == "legends"
  local owner = ns.Cards[v.filter]
  local title = owner and owner.name or (leg and "Legendary paths" or (v.filter == "neutral" and "Neutral" or ns.Classes[v.cid].name) .. " cards")
  v.summary:SetText(("%s    ·    %d / %d discovered"):format(title, count, #list))
  v.hint:SetShown(not owner or v.pageCount == 1)
  if leg then
    v.hint:SetText("Complete class stories to unlock legendary paths. Select a seal above to browse its variants.")
  elseif owner then
    v.hint:SetText("The original card is named below each variant.")
  else
    v.hint:SetText("Add a card to your deck to discover it.")
  end
  local offset = (v.page - 1) * PAGE
  for i = 1, math.min(PAGE, #list - offset) do
    local e = list[offset + i]
    if leg then
      e.color = W.LEGENDARY_TEXT
      slot(v, i, e, 491 + 186 * (i - (#list + 1) / 2), 227, 1.15)
    else
      local row, col = math.floor((i - 1) / 8), (i - 1) % 8
      local cols = math.min(8, #list - offset - row * 8)
      local y = owner and #list <= 8 and 243 or (165 + row * 183)
      slot(v, i, e, 491 + (col - (cols - 1) / 2) * 121, y, owner and 0.75 or 0.8)
    end
  end
end

local function buildCollection(v)
  local f = CreateFrame("Frame", nil, v.frame)
  f:SetAllPoints(v.frame)
  f:EnableMouseWheel(true)
  v.library, v.filters, v.owners = f, {}, {}
  local function go(b)
    v.filter, v.page = b.key or b.id, 1
    displayPage(v)
  end
  for i, t in ipairs({ { "class", "Class cards" }, { "neutral", "Neutral" }, { "legends", "Legendaries" } }) do
    local b = tab(f, 9 + (i - 1) * 130, 4, 124, t[2], go)
    b.key = t[1]
    v.filters[i] = b
  end
  v.ownerLabel = label(f, 533, 21, 14, C.wowGold)
  v.ownerLabel:SetText("Variants")
  v.summary = label(f, 491, 58, 15, C.wowGold)
  v.hint = label(f, 491, 444, 13, C.textSoft)
  v.pages = CreateFrame("Frame", nil, f)
  v.pages:SetAllPoints(f)
  local function move(n)
    local p = v.page + n
    if p >= 1 and p <= v.pageCount then v.page = p displayPage(v) end
  end
  v.move = move
  f:SetScript("OnMouseWheel", function(_, d) move(d > 0 and -1 or 1) end)
  v.prev = tab(v.pages, 315, 461, 121, "Previous", function() move(-1) end)
  v.next = tab(v.pages, 546, 461, 121, "Next", function() move(1) end)
  v.counter = label(v.pages, 491, 478, 14, C.text)
  v.toStories = tab(f, 394, 461, 194, "View stories", function() UI.choose("ptab:stories") end)
end

local function showCollection(v)
  local owners = Q.legendaries(ns.Persist.db.meta, v.cid)
  -- Les épiques peuvent elles aussi transformer des cartes, notamment Lone Wolf.
  for id, d in pairs(ns.Cards) do
    if d.class == v.cid and d.transforms and d.rarity == "epic" then
      owners[#owners + 1] = { id = id, unlocked = Meta.discovered(ns.Persist.db.meta, id) }
    end
  end
  for i, o in ipairs(owners) do
    local b = v.owners[i]
    if not b then
      b = W.medallionOn(CreateFrame("Button", nil, v.library), 39)
      b.glow = W.skin(b, "glow_round", "BACKGROUND")
      b.glow:SetSize(58, 58)
      b.glow:SetPoint("CENTER")
      b.glow:SetVertexColor(1, 0.67, 0.1)
      b:SetScript("OnClick", function(self)
        v.filter, v.page = self.id, 1
        displayPage(v)
      end)
      W.tooltip(b, function(tt, self)
        local d = ns.Cards[self.id]
        tt:AddLine(d.name, 1, 0.82, 0)
        if self.story then tt:AddLine(ns.Quests[self.story].name, 1, 1, 1) end
        if not self.unlocked then tt:AddLine("Locked", 0.95, 0.54, 0.25) end
        tt:AddLine("Browse variants", 0.7, 1, 0.7)
      end)
      v.owners[i] = b
    end
    b.id, b.story, b.unlocked = o.id, o.story, o.unlocked
    at(b, v.library, 586 + 57 * (i - 1), 2, 39, 39)
    W.setIcon(b.icon, W.cardArt(o.id), "card:" .. o.id)
    b.icon:SetDesaturated(not o.unlocked)
    b:Show()
  end
  for i = #owners + 1, #v.owners do v.owners[i]:Hide() end
  displayPage(v)
end

function V.hide(scr)
  local v = scr.collection
  if v then clear(v) v.frame:Hide() end
end

function V.show(scr, step)
  if step.tab ~= "stories" and step.tab ~= "collection" then V.hide(scr) return end
  local v = scr.collection
  if not v then
    v = { slots = {}, stage = scr.frame, frame = CreateFrame("Frame", nil, scr.panel) }
    at(v.frame, scr.frame, LEFT, TOP, 982, 496)
    scr.collection = v
    buildStories(v)
    buildCollection(v)
  end
  if v.cid ~= step.class then
    v.cid, v.filter, v.page = step.class, "class", 1
  end
  v.frame:Show()
  v.storyFrame:SetShown(step.tab == "stories")
  v.library:SetShown(step.tab == "collection")
  if step.tab == "stories" then showStories(v, v.cid) else showCollection(v) end
end
