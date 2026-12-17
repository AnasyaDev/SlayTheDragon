-- Groupe du Bosquet. Les indices d'alliés sont ceux du moteur, y compris les places vides.
local _, ns = ...
if not CreateFrame then return end
local Art, W, Combat, Ctrl, Party = ns.Art, ns.Widgets, ns.Combat, ns.Controller, ns.Party
local C = Art.C
local P = {}
ns.PartyView = P

local names = { "Bear", "Cat", "Moonkin", "You" }
local icons = { Art.druidForms.bear.icon, Art.druidForms.cat.icon, Art.druidForms.moonkin.icon, Art.classes.druid }
local roles = {
  "Gains " .. Party.BEAR_BLOCK .. " Absorb and strikes the marked enemy for " .. Party.BEAR_HIT .. ".",
  "Strikes the marked enemy for " .. Party.CAT_HIT .. ", plus 2 if it has DoT.",
  "Deals " .. Party.MOON_HIT .. " damage to each enemy.",
  "If you die, the expedition ends.",
}
local preferences = {
  melee = "Melee · front line first",
  predator = "Predator · weakest companion when announced",
  shooter = "Shooter · aims at you",
  sweep = "Sweep · hits the front line",
}
local LEFT, TOP, WIDTH, HEIGHT, GAP = 10, 303, 106, 59, 4

-- Prévision sur une copie. Le survol ne dépense aucune ressource et ne déplace aucune cible.
local function forecast(v, i)
  local c = v.c
  if not i or c.result or not c.party or Party.unit(c, i).dead then return v.partyBase end
  local info = v:SelectedInfo()
  if not v.allySpell and not (info and info.ally) then return v.partyBase end
  local copy, ok = Combat.clone(c)
  if v.allySpell then
    ok = Combat.castSpell(copy, i)
  else
    local nospend = IsShiftKeyDown and IsShiftKeyDown() and true or false
    ok = Combat.play(copy, v.selected, i, nospend and { spend = false } or nil)
  end
  if ok then return Party.preview(copy) end
  return v.partyBase
end

local function growthTip(tt, zone, i, hp, legacy)
  local following = ns.Zone.next(zone)
  local line = hp .. " max HP"
  if following then
    local nextHp = Party.maxHp(following, i, legacy)
    if nextHp > hp then line = line .. "  ·  " .. nextHp .. " next zone" end
  end
  tt:AddLine(line, 0.6, 1, 0.65)
end

local function allyTip(tt, b)
  local u, v = b.unit, b.view
  if not u then return end
  tt:AddLine(names[b.index], 1, 0.83, 0.2)
  if b.index < 4 then growthTip(tt, v.c.zone, b.index, u.maxHp, not v.c.zoneScale) end
  if u.dead then tt:AddLine("Returns next zone.", 1, 0.55, 0.4) return end
  tt:AddLine(roles[b.index], 1, 1, 1, true)
  if u.bond then
    local bonus = ({ " Absorb", " damage", " damage to each enemy" })[b.index]
    tt:AddLine("Bond grants +" .. u.bond .. bonus .. " on the next action.", 1, 0.82, 0.35, true)
  end
  if u.oakWard then tt:AddLine("Oak Ward grants " .. u.oakWard .. " Absorb next turn.", 0.5, 0.85, 1, true) end
  if b.index == 1 and v.c.party.guard then
    tt:AddLine("Intercepting the next direct attack on another ally.", 1, 0.82, 0.35, true)
  end
  if b.index < 4 then
    tt:AddLine("Survivors recover after combat. Fallen companions return next zone.", 0.8, 0.8, 0.8, true)
  end
  if (u.st.regen or 0) > 0 then tt:AddLine("Regen " .. u.st.regen, 0.5, 1, 0.5) end
  local pv = v.partyForecast
  if not pv then return end
  for j, enemy in ipairs(v.c.enemies) do
    local dmg = pv.damage[j] and pv.damage[j][b.index]
    if dmg then tt:AddLine(Combat.enemyName(enemy) .. "  ·  " .. dmg .. " damage", 1, 0.62, 0.5, true) end
  end
  if pv.hp[b.index] then
    tt:AddLine("Projected HP after attacks: " .. math.max(0, pv.hp[b.index]), 1, 0.82, 0)
  end
  if b.targetable then tt:AddLine("Click to target. Right-click to cancel.", 0.4, 1, 0.6) end
end

local function createMember(v, i)
  local b = CreateFrame("Button", nil, v.parent)
  b.index, b.view = i, v
  b:SetFrameLevel(v.parent:GetFrameLevel() + 21)
  b:EnableMouse(true)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:Hide()
  b:SetSize(WIDTH, HEIGHT)
  b.frame = W.rect(b, "BACKGROUND", -2, Art.hex("#8c8466"))
  b.frame:SetAllPoints()
  b.lit = W.rect(b, "BACKGROUND", -1, C.wowGold)
  b.lit:SetAllPoints()
  local shade = W.rect(b, "BACKGROUND", 0, Art.hex("#101920"))
  shade:SetPoint("TOPLEFT", 1.5, -1.5)
  shade:SetPoint("BOTTOMRIGHT", -1.5, 1.5)
  b.light = W.rect(b, "BACKGROUND", 1, Art.hex("#446e59"))
  b.light:SetPoint("TOPLEFT", 2, -2)
  b.light:SetPoint("BOTTOMRIGHT", -2, 2)
  b.portrait = W.medallionOn(CreateFrame("Frame", nil, b), 32)
  b.portrait:SetPoint("TOPLEFT", 4, -3)
  W.setIcon(b.portrait.icon, icons[i], "party:" .. i)
  b.name = W.label(b, "bold", 12, C.text)
  b.name:SetPoint("TOP", b, "TOP", 15, -3)
  b.name:SetText(names[i])
  b.next = W.label(b, "bold", 11.5, C.healText)
  b.next:SetPoint("TOP", b, "TOP", 15, -19)
  b.bar = CreateFrame("Frame", nil, b)
  b.bar:SetSize(WIDTH - 14, 14)
  b.bar:SetPoint("TOP", b, "TOP", 0, -37)
  b.bar:EnableMouse(false)
  local trough = W.rect(b.bar, "BACKGROUND", 0, C.black, 0.9)
  trough:SetAllPoints()
  b.hp = W.rect(b.bar, "ARTWORK", 0, Art.hex("#418042"))
  b.hp:SetPoint("TOPLEFT")
  b.hp:SetPoint("BOTTOMLEFT")
  b.shield = W.rect(b.bar, "ARTWORK", 1, Art.hex("#5286ae"))
  b.shield:SetHeight(14)
  b.total = W.label(b.bar, "heavy", 11, C.text)
  b.total:SetPoint("CENTER")
  b.buffs = W.label(b, "heavy", 11.5, C.goldText)
  b.buffs:SetPoint("BOTTOM", b, "TOP", 0, 3)
  b.lost = W.label(b, "bold", 10.5, C.textSoft)
  b.lost:SetPoint("TOP", b, "TOP", 0, -36)
  b.lost:SetText("Returns next zone")
  b:SetScript("OnClick", function(self, button)
    if button == "RightButton" then v:Deselect()
    elseif self.targetable and not Ctrl.over() then
      if v.allySpell then v:CastSpell(button, i) else v:Play(v.selected, i) end
    end
  end)
  b.onEnterExtra = function() if b.targetable then P.hover(v, i) end end
  b.onLeaveExtra = function() if v.allyHover == i then P.hover(v, nil) end end
  W.tooltip(b, allyTip, "ANCHOR_TOP")
  return b
end

local function paint(v, b, aiming)
  local i = b.index
  local u = Party.unit(v.c, i)
  b.unit, b.targetable = u, aiming and not u.dead
  b.lit:SetShown(b.targetable)
  b.light:SetAlpha(v.allyHover == i and 0.65 or (b.targetable and 0.33 or 0))
  b.portrait.icon:SetDesaturated(u.dead)
  b:SetAlpha(u.dead and 0.8 or 1)
  b.bar:SetShown(not u.dead)
  b.lost:SetShown(u.dead)
  local bond = u.bond and ("Bond +" .. u.bond)
  local bark = u.oakWard and ("Ward +" .. u.oakWard)
  b.buffs:SetShown(not u.dead and (bond or bark) ~= nil)
  if bond and bark then
    W.fitText(b.buffs, bond .. "  " .. bark, 11.5, WIDTH, 9.5)
  elseif bond or bark then
    W.fitText(b.buffs, bond or bark, 11.5, WIDTH, 9.5)
  end
  local line, col = "", C.textSoft
  if u.dead then
    line = "Fallen"
  else
    local block, width = u.block or 0, WIDTH - 14
    local hpWidth = width * u.hp / u.maxHp
    local shieldWidth = width * math.min(1, block / u.maxHp)
    b.hp:SetWidth(math.max(0.01, hpWidth))
    b.shield:SetShown(block > 0)
    if block > 0 then
      b.shield:ClearAllPoints()
      b.shield:SetPoint("LEFT", b.bar, "LEFT", math.min(width - shieldWidth, hpWidth), 0)
      b.shield:SetWidth(shieldWidth)
    end
    b.total:SetText(u.hp .. "/" .. u.maxHp .. (block > 0 and (" +" .. block) or ""))
    local after = v.partyForecast and v.partyForecast.hp[i]
    if after and after <= 0 then line, col = "Lethal!", C.badText
    elseif after and after ~= u.hp then
      line = "Next " .. after
      col = after < u.hp and C.attackText or C.healText
    elseif i == 1 and v.c.party.guard then line, col = "Guard", C.defendText
    elseif (u.st.regen or 0) > 0 then line, col = "Regen " .. u.st.regen, C.healText
    elseif aiming then line, col = "Target", C.goldText
    else line, col = "Safe", C.healText end
  end
  b.next:SetText(line)
  b.next:SetTextColor(col[1], col[2], col[3])
  b:Show()
end

function P.render(v)
  v.partyBase, v.partyForecast, v.allyHover = nil, nil, nil
  if not v.c.party then
    v.allySpell = nil
    if v.allyPrompt then v.allyPrompt:Hide() end
    for _, b in ipairs(v.partyButtons or {}) do b:Hide() end
    return
  end
  if not v.partyButtons then
    v.allyPrompt = W.label(v.parent, "heavy", 14, C.wowGold)
    v.allyPrompt:SetPoint("BOTTOMLEFT", v.parent, "TOPLEFT", LEFT + 3, -TOP + 21)
    v.partyButtons = {}
    for i = 1, 4 do v.partyButtons[i] = createMember(v, i) end
  end
  if not v.c.result then v.partyBase = Party.preview(v.c) end
  v.partyForecast = v.partyBase
  local count = 0
  for i, b in ipairs(v.partyButtons) do
    if Party.unit(v.c, i).absent then b:Hide()
    else
      b.x = LEFT + count * (WIDTH + GAP)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", v.parent, "TOPLEFT", b.x, -TOP)
      count = count + 1
    end
  end
end

function P.aim(v, info)
  if not v.c.party then return end
  local aiming = v.allySpell or (info and info.ally) or false
  v.allyPrompt:SetShown(aiming)
  if aiming then
    local which = v.allySpell and Ctrl.spellInfo() or info
    local text = "Choose an ally"
    if which and which.def.id == "druid_of_the_grove_wild_bond" then
      local effect = which.def.effects[1]
      local team = v.c.party
      text = ("Bear +%d Absorb   ·   Cat +%d   ·   Moonkin +%d AoE   ·   You +1 Sap"):format(
        effect[2] + Party.bondGrowth(v.c, team[1]), effect[2] + Party.bondGrowth(v.c, team[2]),
        effect[3] + Party.bondGrowth(v.c, team[3]))
    end
    v.allyPrompt:SetText((which and which.def.name or "") .. "  ·  " .. text)
  elseif v.allyHover then return P.hover(v, nil) end
  for i, b in ipairs(v.partyButtons) do
    if not Party.unit(v.c, i).absent then paint(v, b, aiming) end
  end
end

function P.hover(v, i)
  if v.allyHover == i or not v.c or not v.c.party then return end
  v.allyHover = i
  local pv = forecast(v, i)
  if pv ~= v.partyForecast then
    v.partyForecast = pv
    if not v.frozen then
      for _, s in pairs(v.slotOf) do v:RenderIntent(s, v.c.enemies[s.enemyIndex]) end
      if v.threat:IsShown() then v:RenderThreat() end
    end
  end
  P.aim(v, v:SelectedInfo())
end

function P.mouseTarget(v)
  for i, b in ipairs(v.partyButtons or {}) do
    if b:IsShown() and b.targetable and b:IsMouseOver() then return i end
  end
end

function P.position(v, ref)
  if type(ref) == "number" and ref < 0 and v.partyButtons then
    local b = v.partyButtons[-ref]
    if b and b.x then return b.x + WIDTH / 2, TOP + HEIGHT / 2 end
  end
end

-- Les alliés n'ont pas de modèle ennemi à secouer ou à faire disparaître.
function P.event(v, ev)
  local ref = ev.t == "damage" and ev.dst or ev.unit
  local x, y = P.position(v, ref)
  if not x then return false end
  local text, col
  if ev.t == "damage" then
    text, col = ev.loss > 0 and ("-" .. ev.loss) or "Blocked", ev.loss > 0 and C.badText or C.absorb
  elseif ev.t == "heal" then text, col = "+" .. ev.amount, C.healText
  elseif ev.t == "block" then text, col = "+" .. ev.amount, C.absorb
  elseif ev.t == "death" then text, col = "Fallen", C.badText end
  if text then v:Push(0.13, function() W.float(v.parent, x, y - 45, text, col, 17) end) end
  return true
end

function P.intent(v, index, entry, text, key, damage)
  local pv = v.partyForecast
  if not pv then return entry, text, key, damage end
  local targets = pv.targets[index]
  if targets and #targets > 0 then
    local i, hits = targets[1], pv.damage[index] or {}
    local shown = tostring(hits[i] or 0)
    if #targets > 1 then
      for _, idx in ipairs(targets) do if hits[idx] ~= hits[i] then shown = "Varies" end end
      return Art.cards.swipe, shown, "party:sweep", hits[4] or 0
    end
    return icons[i], shown, "party:" .. i, hits[4] or 0
  end
  return entry, (damage or 0) > 0 and "0" or text, key, 0
end

-- Les sorts gardent leur signe d'incantation à côté du portrait ciblé.
function P.castBadge(b, entry, party)
  if not party then
    if b.castBadge then b.castBadge:Hide() end
    return
  end
  if not b.castBadge then
    b.castBadge = W.noSnap(b:CreateTexture(nil, "OVERLAY", nil, 1))
    b.castBadge:SetSize(12, 12)
    b.castBadge:SetPoint("CENTER", b.box, "TOPLEFT", 0, -2)
  end
  W.setIcon(b.castBadge, entry, "party:cast")
  b.castBadge:Show()
end

function P.intentTip(v, tt, e)
  local pv = v.partyForecast
  if not pv then return end
  local index
  for j, enemy in ipairs(v.c.enemies) do if enemy == e then index = j break end end
  if not index then return end
  if v.c.party.mark == e.uid then tt:AddLine("Marked by your party", 1, 0.82, 0) end
  local targets = pv.targets[index] or {}
  if #targets == 0 then
    for _, action in ipairs(Combat.moveOf(e.id, e.intent).actions) do
      if action[1] == "attack" then tt:AddLine("No hit expected.", 0.6, 1, 0.6) break end
    end
  else
    tt:AddLine(preferences[Party.preference(e)] or "Target", 1, 0.82, 0)
    for _, i in ipairs(targets) do
      tt:AddLine(names[i] .. "  ·  " .. (pv.damage[index][i] or 0) .. " damage before Absorb.", 1, 0.55, 0.4)
    end
  end
end

-- Sur la carte de zone les survivants repartent au maximum de leur vie.
function P.map(map, party, zone, legacy)
  if not party then
    for _, b in ipairs(map.partyIcons or {}) do b:Hide() end
    return
  end
  map.partyIcons = map.partyIcons or {}
  for i = 1, 3 do
    local b = map.partyIcons[i]
    if not b then
      b = W.medallionOn(CreateFrame("Frame", nil, map.canvas), 35)
      map.partyIcons[i] = b
      b:SetPoint("TOPLEFT", map.canvas, "TOPLEFT", 76 + 38 * (i - 1), -84)
      b:EnableMouse(true)
      W.setIcon(b.icon, icons[i], "party:" .. i)
      W.tooltip(b, function(tt, self)
        tt:AddLine(names[i], 1, 0.82, 0)
        growthTip(tt, self.zone, i, Party.maxHp(self.zone, i, self.legacy), self.legacy)
        tt:AddLine(self.dead and "Returns next zone." or "Ready at full health.", 1, 1, 1)
      end, "ANCHOR_BOTTOM")
    end
    b.zone = zone
    b.legacy = legacy
    b.dead = party.dead and party.dead[i] or false
    b.icon:SetDesaturated(b.dead)
    b:SetAlpha(b.dead and 0.55 or 1)
    b:SetShown(not party.members or party.members[i] and true or false)
  end
end
