-- Parchemin et portraits de la gardienne des futurs possibles.
local addon, ns = ...
local W, A = ns.Widgets, ns.Art
local G = {}
ns.TutorialGuide = G
local ink, ochre, gold = A.C.parchInk, A.hex("#743a14"), A.hex("#ffc85b")
A.enemies.time_echo = ns.Util.copy(A.enemies[ns.Enemies.time_echo.modelSource])
A.enemyTraits.time_echo = { { name = "Practice", text = ns.Enemies.time_echo.tutorialHint } }
local faces = {
  gold = 2, free = 2, point = 2, firstPoint = 2, level = 2,
  elite = 3, boss = 3, mythic = 3,
  secret = 4, skipCards = 4, merchant = 4, quest = 4,
  death = 5, legendary = 6,
}
local portraitPath = "Interface\\AddOns\\" .. addon .. "\\Media\\anazdormi_"

function G.build(host, advance, skip)
  local f = W.parchment(host)
  f:SetSize(498, 170)
  f:EnableMouse(true)
  f.back = W.disc(f, "ARTWORK", 0, A.hex("#473225"))
  f.back:SetSize(91, 91)
  f.back:SetPoint("TOPLEFT", 23, -23)
  local seal = W.medallion(f, 96)
  seal:SetPoint("CENTER", f.back, "CENTER")
  seal:SetRing(gold)
  f.portrait = seal.icon
  local name = W.label(f, "heavy", 15, ochre, "OVERLAY", false)
  name:SetPoint("TOP", f.back, "BOTTOM", 0, -4)
  name:SetText("Anazdormi")
  f.title = W.label(f, "heavy", 18, ochre, "OVERLAY", false)
  f.title:SetPoint("TOPLEFT", 130, -21)
  local rule = W.rect(f, "ARTWORK", 0, ochre, 0.34)
  f.rule = rule
  rule:SetSize(338, 1)
  rule:SetPoint("TOPLEFT", 130, -46)
  f.body = W.label(f, "bold", 15, ink, "OVERLAY", false)
  f.body:SetWidth(338)
  f.body:SetJustifyH("LEFT")
  f.body:SetWordWrap(true)
  f.body:SetSpacing(2)
  f.body:SetPoint("TOPLEFT", 130, -53)
  f.next = W.button(f, "Next", 114, 28, advance, "gold", 14)
  f.next:SetPoint("BOTTOMRIGHT", -24, 17)
  f.skip = CreateFrame("Button", nil, f)
  f.skip:SetSize(106, 28)
  f.skip:SetPoint("BOTTOMLEFT", 124, 17)
  f.skip.text = W.label(f.skip, "bold", 13, ochre, "OVERLAY", false)
  f.skip.text:SetPoint("CENTER")
  f.skip.text:SetText("Skip tutorial")
  f.skip:SetScript("OnClick", skip)
  f.skip:SetScript("OnEnter", function(b) b.text:SetTextColor(0.7, 0.12, 0.03) end)
  f.skip:SetScript("OnLeave", function(b) b.text:SetTextColor(ochre[1], ochre[2], ochre[3]) end)
  f.prompt = W.label(f, "heavy", 13, ochre, "OVERLAY", false)
  f.prompt:SetPoint("BOTTOMRIGHT", -26, 24)
  f.prompt:SetText("Your move")
  return f
end

function G.fill(f, page)
  local map = page.focus == "map"
  f:SetWidth(map and 748 or 498)
  f.body:SetWidth(f:GetWidth()-160)
  f.rule:SetWidth(f.body:GetWidth())
  f.title:SetText(page.title)
  f.body:SetText(page.text)
  f:SetHeight(math.max(map and 148 or 166, 112 + f.body:GetStringHeight()))
  f.skip:SetShown(ns.Persist.db.tutorial.enabled)
  f.next:SetShown(not page.action)
  f.prompt:SetShown(page.action or false)
  f.next:SetText(page.key == "welcome" and "Guide me" or page.key == "help" and "Close"
    or page.tip and "Got it" or (page.key == "point" or page.key == "skipCards" or page.key == "free") and "Ready" or "Next")
  f.portrait:SetTexture(portraitPath .. (faces[page.key] or (page.focus == "choices" and 4 or 1)) .. ".tga")
end
