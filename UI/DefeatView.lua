local _, ns = ...
if not CreateFrame then return end
-- Détails ouverts à la demande depuis le bilan, sans modifier la partie.
local UI, W, A = ns.UI, ns.Widgets, ns.Art
local at, C = ns.Scene.at, A.C
local V = { kinds = { "defeat" } }
UI.register("defeat", V)

local function label(f, x, y, size, color, text, right)
  local l = W.label(f, "bold", size, color, "OVERLAY")
  l:SetPoint(right and "RIGHT" or "LEFT", f, "TOPLEFT", x, -y)
  l:SetWordWrap(false)
  l:SetText(text or "")
  return l
end

local function band(f, x, y, w, h, color, alpha)
  return at(W.rect(f, "BACKGROUND", 0, color, alpha), f, x, y, w, h)
end

local function row(f, x, y, width)
  local r = at(CreateFrame("Frame", nil, f), f, x, y, width, 34)
  r.icon = at(W.medallion(r, 32), r, 0, 1)
  r.name = label(r, 40, 17, 15, C.text)
  r.value = label(r, width, 17, 14, C.goldText, nil, true)
  return r
end

local function showRow(r, id, potion, value, width)
  local d = potion and ns.Potions[id] or ns.Cards[id]
  W.setIcon(r.icon.icon, potion and A.potion(id) or W.cardArt(id), (potion and "potion:" or "card:") .. id)
  W.fitText(r.name, d and d.name or "Unknown card", 15, width, 10)
  r.value:SetText(value)
  r:Show()
end

function V:Build(f)
  self.optionButtons = { ["ui:back"] = at(W.button(f, "Back to results", 224, 46, function()
    UI.choose("ui:back")
  end, "gold", 17), f, 405, 544, 224, 46) }
end

-- Ne construire les rangées que si une défaite est effectivement consultée.
function V:BuildPanel()
  local p = at(W.dialog(self.frame, "Defeat review", 18), self.frame, 60, 56, 914, 466)
  self.panel = p
  band(p, 519, 30, 1, 405, C.gold, 0.35)
  band(p, 28, 207, 463, 1, C.gold, 0.35)
  band(p, 546, 252, 340, 1, C.gold, 0.35)
  label(p, 28, 45, 19, C.wowGold, "Damage taken")
  self.turn = label(p, 490, 45, 14, C.textSoft, nil, true)
  self.emptyHits = label(p, 30, 89, 15, C.textSoft, "No damage recorded.")
  self.hits = {}
  for i = 1, 4 do
    local h = at(CreateFrame("Frame", nil, p), p, 28, 71 + (i - 1) * 32, 463, 30)
    h.shade = band(h, 0, 0, 463, 30, C.red, 0.58)
    h.turn = label(h, 7, 15, 13, C.textSoft)
    h.source = label(h, 49, 15, 14, C.text)
    h.absorb = label(h, 397, 15, 12, C.defendText, nil, true)
    h.damage = label(h, 453, 15, 16, C.badText, nil, true)
    self.hits[i] = h
  end
  self.actionTitle = label(p, 28, 232, 18, C.wowGold)
  self.prev = at(W.button(p, "<", 31, 28, function() self:Page(-1) end, "red", 14), p, 367, 218, 31, 28)
  self.next = at(W.button(p, ">", 31, 28, function() self:Page(1) end, "red", 14), p, 459, 218, 31, 28)
  self.page = label(p, 409, 232, 14, C.cream)
  self.emptyActions = label(p, 30, 275, 15, C.textSoft, "No actions recorded in this fight.")
  self.actions = {}
  label(p, 546, 45, 19, C.wowGold, "Most played")
  self.scope = label(p, 886, 45, 13, C.textSoft, nil, true)
  self.emptyCards = label(p, 546, 89, 15, C.textSoft, "No cards played.")
  self.cards = {}
  for i = 1, 5 do
    local r = row(p, 28, 254 + (i - 1) * 37, 463)
    r.target = label(r, 384, 17, 13, C.textSoft, nil, true)
    self.actions[i] = r
    self.cards[i] = row(p, 546, 67 + (i - 1) * 36, 340)
  end
  self.legend = row(p, 546, 264, 340)
  self.legend.name:SetTextColor(unpack(W.LEGENDARY_TEXT))
  self.noLegend = label(p, 546, 281, 15, C.textSoft, "No legendary equipped.")
  self.spell = label(p, 546, 315, 15, C.text)
  self.casts = label(p, 886, 315, 15, C.goldText, nil, true)
  self.variants = label(p, 546, 342, 15, C.text)
  self.total = label(p, 886, 342, 15, C.goldText, nil, true)
  self.healing = label(p, 546, 369, 15, C.text)
  self.healed = label(p, 886, 369, 15, C.healText, nil, true)
  self.losses = label(p, 546, 402, 14, C.textSoft)
  self.fallen = label(p, 546, 426, 15, C.attackText)
end

function V:Page(delta)
  local s = self.step
  local pages = math.max(1, math.ceil(#s.actions / 5))
  local page = math.max(1, math.min(pages, delta and self.index + delta or pages))
  self.index = page
  self.prev:SetShown(page > 1)
  self.next:SetShown(page < pages)
  self.page:SetText(pages > 1 and (page .. " / " .. pages) or "")
  for i, r in ipairs(self.actions) do
    local a = s.actions[(page - 1) * 5 + i]
    if a then
      local potion = a.kind == "potion"
      showRow(r, a.id, potion, potion and "Potion" or a.cost .. " mana", a.target and 176 or 325)
      W.fitText(r.target, a.target or "", 13, 158, 10.5)
    else
      r:Hide()
    end
  end
end

function V:Show(step)
  if not self.panel then self:BuildPanel() end
  self.step = step
  UI.setStage({ scene = ns.Controller.scene(), board = true, veil = 0.45 })
  local fatal = step.hits[#step.hits]
  local recap = "Turn " .. step.turn
  if fatal and fatal.before and fatal.damage >= fatal.before then
    recap = recap .. "  ·  " .. fatal.before .. " HP left  ·  " .. (fatal.damage - fatal.before) .. " overkill"
  end
  W.fitText(self.turn, recap, 14, 294, 11)
  self.emptyHits:SetShown(#step.hits == 0)
  for i, h in ipairs(self.hits) do
    local hit = step.hits[i]
    if hit then
      h.shade:SetShown(i == #step.hits)
      h.turn:SetText("T" .. hit.turn)
      W.fitText(h.source, hit.source, 14, hit.absorbed > 0 and 247 or 343, 10.5)
      h.absorb:SetText(hit.absorbed > 0 and hit.absorbed .. " blocked" or "")
      h.damage:SetText(hit.damage)
      h:Show()
    else
      h:Hide()
    end
  end
  self.actionTitle:SetText((step.omitted and "Last 32 actions" or "Your actions") ..
    (step.lastAction and "  ·  Turn " .. step.lastAction or ""))
  self.emptyActions:SetShown(#step.actions == 0)
  self:Page()
  self.scope:SetText(step.partial and "Since resuming" or "Expedition")
  self.emptyCards:SetShown(#step.top == 0)
  for i, r in ipairs(self.cards) do
    local item = step.top[i]
    if item then showRow(r, item.id, false, "× " .. item.count, 244) else r:Hide() end
  end
  local leg = ns.Cards[step.legend]
  self.noLegend:SetShown(not leg)
  if leg then
    showRow(self.legend, leg.id, false, "", 298)
    local spell = ns.Cards[leg.spellOverride]
    W.fitText(self.spell, spell and (spell.name .. " casts") or "", 15, 272, 11)
    self.casts:SetText(spell and step.casts or "")
    self.variants:SetText("Transformed cards played")
    self.total:SetText(step.variants)
  else
    self.legend:Hide()
    W.fitText(self.spell, "Cards played", 15, 272)
    self.casts:SetText(step.plays)
    self.variants:SetText("Potions used")
    self.total:SetText(step.potions)
  end
  self.healing:SetText(step.fallen and "Companion healing" or "")
  self.healed:SetText(step.fallen and step.healing or "")
  self.losses:SetText(step.fallen and "Companions lost in this zone" or "")
  self.fallen:SetText(step.fallen and (#step.fallen > 0 and table.concat(step.fallen, ", ") or "None") or "")
end
