-- Quatre voiles sans souris autour d'une découpe mobile. Les vrais boutons et
-- les cartes gardent leurs scripts, leur ciblage et leurs infobulles.
local _, ns = ...
local T, G, W, A = ns.Tutorial, ns.TutorialGuide, ns.Widgets, ns.Art
local UI, C, at = ns.UI, ns.Controller, ns.Scene.at
local O = {}
ns.TutorialOverlay = O
local width, height = UI.CONTENT_W, UI.CONTENT_H
local gold, pale = A.hex("#f3ab33"), A.hex("#ffe399")
local min, max = math.min, math.max

-- Conversion d'une région à sa propre échelle vers le repère du plateau.
local function bounds(f)
  if not f or not f:IsVisible() then return end
  local base = UI.content
  local l, b, w, h = f:GetLeft(), f:GetBottom(), f:GetWidth(), f:GetHeight()
  if not l or not b or not w or not h or not base:GetLeft() or not base:GetBottom() then return end
  local k = (f.GetEffectiveScale and f:GetEffectiveScale() or f:GetParent():GetEffectiveScale()) / base:GetEffectiveScale()
  if w == 0 and f.GetStringWidth then w = f:GetStringWidth() end
  if h == 0 and f.GetStringHeight then h = f:GetStringHeight() end
  local x, y = l*k-base:GetLeft(), height+base:GetBottom()-(b+h)*k
  return {x, y, x+w*k, y+h*k}
end
local function union(list)
  local r
  for _, f in pairs(list or {}) do
    local b = bounds(f)
    if b then
      if not r then r = b else
        r = {min(b[1], r[1]), min(b[2], r[2]), max(b[3], r[3]), max(b[4], r[4])}
      end
    end
  end
  return r
end
local function visibleEnemy(v)
  if not v.c then return end
  for _, e in ipairs(v.c.enemies) do
    if not e.dead and v.slotOf[e.uid] then return v.slotOf[e.uid] end
  end
end
local function target(p, v, step, ctx)
  local k = p.focus
  if k == "classes" then return union(v.classIcons)
  elseif k == "profile" then return bounds(v.optionButtons["class:" .. ctx.class])
  elseif k == "map" then
    local r = union(v.nodes)
    if r then return {45, 70, 989, r[4]+2} end
  elseif k == "paths" then
    local list = {}
    for _, o in ipairs(step.options) do list[#list+1] = v.optionButtons[o.id] end
    return union(list)
  elseif k == "difficulty" then return bounds(v.title)
  elseif k == "weather" then return bounds(UI.phenomenon)
  elseif k == "quest" then return bounds(ctx.quest) or bounds(v.bubble)
  elseif k == "secret" then return bounds(ctx.secret) or bounds(v.bubble)
  elseif k == "enemy" or k == "intent" then
    local slot = visibleEnemy(v)
    if slot then return k == "intent" and bounds(slot.intent) or union({slot.fig, slot.tag}) end
  elseif k == "health" then return bounds(v.heroFrame)
  elseif k == "resource" then return union({v.mana, v.resPips, v.resource, v.spellBtn})
  elseif k == "card" then
    local info = C.handInfo(p.index)
    if info and v.selected == p.index and info.needsTarget then
      local slot = visibleEnemy(v)
      if slot then
        p.text = "Now click the enemy to play " .. info.def.name .. ". Right-click to cancel targeting."
        p.aim = true
        return union({slot.fig, slot.tag})
      end
    end
    return bounds(v.cards[p.index])
  elseif k == "turn" then return bounds(v.endTurn)
  elseif k == "gold" then return bounds(v.goldBag) or bounds(UI.goldText)
  elseif k == "offers" then return union(v.cards) or bounds(v.leave)
  elseif k == "camp" then return union({v.book, v.rest})
  elseif k == "merchant" then return bounds(v.remove) or union(v.items)
  elseif k == "potion" then return bounds(ctx.potion)
  elseif k == "legendary" then return union(v.pathIcons) or bounds(v.completed) or bounds(v.spellBtn) or bounds(UI.info)
  elseif k == "choices" then return union(v.buttons)
  elseif k == "result" then return bounds(v.title)
  elseif k == "xp" then return bounds(v.text)
  elseif k == "level" then return v.bars and bounds(v.bars[1])
  elseif k == "point" then return bounds(v.optionButtons and (v.optionButtons["ui:talents"] or v.optionButtons["ui:progress"]))
  elseif k == "center" then return {120, 75, 920, 345}
  else return bounds(v[k]) end
end

local function context(step, v)
  local ctx = { kind = step.kind, over = C.over() or step.over, class = C.exp() and C.exp().class }
  if step.kind == "start" then
    local info = C.startInfo()
    ctx.class = info.class
    for _, o in ipairs(step.options) do
      if o.group == "path" and o.card and not o.locked then ctx.legend = true break end
    end
  elseif step.kind == "map" then
    for i, n in ipairs(step.nodes) do
      if n.secret then ctx.secret = v.nodes[i] end
      if n.kind == "quest" and n.state == "available" then ctx.quest = v.nodes[i] end
    end
  elseif step.kind == "event" then
    ctx.quest = step.questClass and v.bubble
  elseif step.kind == "end" then
    ctx.points = v.optionButtons["ui:talents"]
    local q = C.ending and C.ending.summary.quest
    ctx.legend = q and q.unlocks and q.unlocks.legendary
  end
  if v.flask and v.flask:IsVisible() then ctx.potion = v.flask end
  for i, id in ipairs(C.potions() or {}) do
    if id then ctx.potion = ctx.potion or UI.potionSlots[i] end
  end
  return ctx
end

local function box(f, host, x, y, w, h)
  if w <= 0 or h <= 0 then f:Hide() return end
  at(f, host, x, y, w, h)
  f:Show()
end
local function outline(t, f, x, y, w, h, k)
  box(t[1], f, x, y, w, k)
  box(t[2], f, x, y+h-k, w, k)
  box(t[3], f, x, y+k, k, h-2*k)
  box(t[4], f, x+w-k, y+k, k, h-2*k)
end
local function paint(r)
  O.rect = r
  local l, t, b, d = r[1], r[2], r[3], r[4]
  local f = O.host
  box(O.shades[1], f, 0, 0, width, t)
  box(O.shades[2], f, 0, d, width, height-d)
  box(O.shades[3], f, 0, t, l, d-t)
  box(O.shades[4], f, b, t, width-b, d-t)
  outline(O.halo, f, l-3, t-3, b-l+6, d-t+6, 6)
  outline(O.edge, f, l, t, b-l, d-t, 2)
  for i, dot in ipairs(O.dots) do
    at(dot, f, (i%2 == 1 and l or b)-4, (i<=2 and t or d)-4, 8, 8)
  end
end

local function pulse(time)
  local wave = (math.sin(time*4)+1)*0.5
  for i = 1, 4 do
    O.halo[i]:SetAlpha(0.13+0.2*wave)
    O.edge[i]:SetAlpha(0.82+0.18*wave)
  end
  local r = O.rect
  local x = (r[1]+r[3])/2
  local above = O.above
  local y = above and r[2]-27-5*wave or r[4]+9+5*wave
  if O.page.focus == "map" then y = r[4]+1+2*wave end
  O.arrow:ClearAllPoints()
  O.arrow:SetPoint("TOP", O.host, "TOPLEFT", x, -y)
end

local function create()
  local f = CreateFrame("Frame", nil, UI.overlay)
  f:SetFrameLevel(UI.overlay:GetFrameLevel()+120)
  f:SetAllPoints(UI.content)
  f:EnableMouse(false)
  f:Hide()
  O.host, O.shades, O.halo, O.edge, O.dots = f, {}, {}, {}, {}
  for i = 1, 4 do
    O.shades[i] = W.rect(f, "BACKGROUND", 0, A.C.black, 0.75)
    O.halo[i] = W.rect(f, "ARTWORK", 0, gold)
    O.edge[i] = W.rect(f, "ARTWORK", 1, pale)
    O.dots[i] = W.disc(f, "ARTWORK", 2, pale)
  end
  local arrow = CreateFrame("Frame", nil, f)
  arrow:SetSize(22, 18)
  O.arrow, O.rows = arrow, {}
  for i = 1, 9 do O.rows[i] = W.rect(arrow, "OVERLAY", 2, i < 3 and gold or pale) end
  O.guide = G.build(f, O.next, O.skip)
end

function O.hide()
  if not O.host then return end
  W.cancel(O.host, "move")
  W.cancel(O.host, "dismiss")
  O.host:SetScript("OnUpdate", nil)
  O.host:Hide()
  O.page, O.rect, O.token = nil, nil, nil
end

local function quiet()
  local o = ns.Persist.options()
  return o.fast or o.reducedGuide
end

local function present(p, r)
  if not O.host then create() end
  if not r then r = {170, 82, 864, 340} end
  local pad = p.focus == "level" and 24 or 9
  if p.focus == "offers" or (p.focus == "card" and not p.aim) then
    r[2], r[4] = r[2]-16, r[4]+10
  end
  r = {max(5, r[1]-pad), max(5, r[2]-pad), min(width-5, r[3]+pad), min(height-5, r[4]+pad)}
  if r[3]-r[1] < 12 or r[4]-r[2] < 12 then r = {170, 82, 864, 340} end
  local reduced = quiet()
  local token = p.key .. p.text .. tostring(p.index) .. table.concat(r, ",") .. tostring(reduced)
  if token == O.token then return end
  O.page, O.token = p, token
  local f, g = O.host, O.guide
  W.cancel(f, "dismiss")
  local old = O.rect
  f:Show()
  UI.recap:Hide()
  G.fill(g, p)
  local h, w = g:GetHeight(), g:GetWidth()
  local cx, cy = (r[1]+r[3])/2, (r[2]+r[4])/2
  local x = max(15, min(width-w-15, cx-w/2))
  local y
  O.above = cy > height/2
  if p.focus == "map" then
    y, O.above = height-h-6, false
  elseif r[2] >= h+60 and O.above then y = r[2]-h-36
  elseif height-r[4] >= h+44 then y, O.above = r[4]+36, false
  elseif r[2] >= h+60 then y, O.above = r[2]-h-36, true
  else
    x = cx < width/2 and width-w-24 or 24
    y = (height-h)/2
    O.above = r[2] >= 54 and (r[4] >= height-38 or cy > height/2)
  end
  for i, row in ipairs(O.rows) do
    at(row, O.arrow, i, (O.above and i-1 or 9-i)*2, 22-2*i, 2)
  end
  at(g, f, x, y)
  local function render(t)
    f:SetAlpha(old and 1 or t)
    g:SetAlpha(min(1, t*1.6))
    if old and t < 1 then
      local b = {}
      for i=1,4 do b[i] = old[i]+(r[i]-old[i])*t end
      paint(b)
    else paint(r) end
    pulse(0)
  end
  W.cancel(f, "move")
  if reduced then render(1) else W.tween(0.32/W.pace(), render, nil, f, "move", W.ease.inOut) end
  f:SetScript("OnUpdate", not reduced and function() pulse(GetTime()) end or nil)
  -- Les découvertes se retirent seules. Laisser le temps de relire au survol.
  -- Un ancien minuteur ne peut pas valider une autre étape, même après un vol.
  if p.tip then
    local function dismiss()
      if O.page ~= p then return end
      if g:IsMouseOver() then W.delay(1, dismiss) return end
      if reduced then O.next() return end
      W.tween(0.28/W.pace(), function(t) f:SetAlpha(1-t) end,
        function() if O.page == p then O.next() end end, f, "dismiss")
    end
    W.delay(math.max(9, #p.text / 15), dismiss)
  end
end

function O.refresh()
  local v, step = UI.current, UI.step
  if not v or not step or not UI.isShown() or UI.optionsFrame:IsShown()
      or (UI.deckView:IsShown() and not O.helping) or UI.epicConfirm:IsShown()
      or (ns.Moments.banner and ns.Moments.banner:IsShown()) then return O.hide() end
  if not O.helping and not C.db().tutorial.enabled then return O.hide() end
  local ctx = context(step, v)
  O.kind = step.kind
  local p = O.helping and T.helpPage(UI.deckView:IsShown() and "deck" or step.kind) or T.view(C.db(), ctx)
  if not p then return O.hide() end
  if p.key == "observe" and v.playing then
    p.key, p.action, p.text = "strike", true, "Watch your Absorb as the enemy strikes."
  end
  local rect = target(p, v, step, ctx)
  present(p, rect)
end

function O.next()
  if O.helping then O.helping = nil else T.advance(C.db()) end
  O.refresh()
end

function O.skip()
  O.helping = nil
  T.skip(C.db())
  O.hide()
end

function O.help()
  UI.optionsFrame:Hide()
  O.helping = not O.helping
  ns.Moments.hide()
  O.refresh()
end

function O.screen()
  if O.kind ~= UI.step.kind then O.helping = nil end
  O.refresh()
end
