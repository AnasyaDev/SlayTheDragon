-- Présentations passagères. Cette vue n'écrit jamais dans le combat ou la
-- sauvegarde. Aucun minuteur ne contrôle la progression du joueur.
local _, ns = ...
local W, A, UI, Controller = ns.Widgets, ns.Art, ns.UI, ns.Controller
local M = {}
ns.Moments = M
local sin, cos, pi, min, max = math.sin, math.cos, math.pi, math.min, math.max
local gold, ember, ivory = A.hex("#ffd583"), A.hex("#ff7b37"), A.hex("#fff3cd")
local function center(f, host, x, y)
  f:ClearAllPoints()
  f:SetPoint("CENTER", host, "CENTER", x, y)
end
local function glow(host, size)
  local t = W.skin(host, "glow_round", "BACKGROUND", 0)
  t:SetSize(size, size)
  if t.SetBlendMode then t:SetBlendMode("ADD") end
  return t
end
local function motes(host, count)
  local list = {}
  for i = 1, count do
    local dot = W.disc(host, "OVERLAY", 2, ivory)
    local n = 2 + i % 4
    dot:SetSize(n, n)
    list[i] = dot
  end
  return list
end

-- Le ruban reste centré dans le terrain entre les intentions et la main.
local function create()
  local f = CreateFrame("Frame", nil, UI.overlay)
  f:SetAllPoints(UI.content)
  f:EnableMouse(false)
  f.tint = W.rect(f, "BACKGROUND", -1, A.C.black)
  f.tint:SetAllPoints()
  local panel = W.dialog(f)
  panel:EnableMouse(false)
  panel:SetSize(594, 144)
  f.panel = panel
  f.aura = glow(panel, 280)
  center(f.aura, panel, -185, 0)
  f.seal = W.medallion(panel, 102)
  center(f.seal, panel, -185, 0)
  f.dragon = W.wow(f.seal, "elite_dragon", "OVERLAY", 1)
  f.dragon:SetSize(74, 74)
  center(f.dragon, f.seal, 35, 29)
  f.seal:SetRing(gold)
  f.card = W.card(panel)
  f.card:EnableMouse(false)
  f.card:Hide()
  center(f.card, panel, -185, 0)
  f.tag = W.label(panel, "heavy", 13, gold)
  f.title = W.label(panel, "heavy", 28, ivory)
  f.line = W.label(panel, "bold", 14, A.C.textSoft)
  center(f.tag, panel, 68, 42)
  center(f.title, panel, 68, 12)
  center(f.line, panel, 68, -29)
  f.line:SetWidth(390)
  f.line:SetJustifyH("CENTER")
  f.line:SetWordWrap(true)
  f.sparks = motes(panel, 18)
  f:Hide()
  M.banner = f
  return f
end

function M.hide()
  local f = M.banner
  if not f then return end
  W.cancel(f, "reveal")
  local visible = f:IsShown()
  f:Hide()
  f.kind = nil
  W.hideCard(f.card)
  if visible then W.delay(0.01, ns.TutorialOverlay.refresh) end
end

local function reveal(kind, tag, title, line, icon, color, id)
  if not UI.isShown() or ns.Persist.options().fast then return end
  M.hide()
  local f = M.banner or create()
  f.kind = kind
  local award = id ~= nil
  local major = award or kind == "victory"
  f.panel:SetHeight(major and 186 or 144)
  -- Un clic dans le panneau de gain le ferme sans choisir la carte cachée derrière.
  f.panel:EnableMouse(major)
  f.panel:SetScript("OnMouseDown", major and M.hide or nil)
  f.tint:SetAlpha(major and 0.63 or 0.19)
  f.title:SetTextColor(unpack(ivory))
  f.tag:SetTextColor(unpack(color))
  f.tag:SetText(tag)
  W.fitText(f.title, title, 28, 391, 17)
  f.line:SetText(line)
  f.aura:SetVertexColor(unpack(color))
  f.dragon:SetShown(not award)
  f.seal:Show()
  W.setIcon(f.seal.icon, icon, "presentation:" .. kind)
  if award then f.card:SetCard(id, false, { playable = true }) end
  f:Show()
  local function paint(p)
    local enter, leave = min(1, p * 8), min(1, (1 - p) * 6)
    local swap = min(1, max(0, (p - 0.13) * 8))
    f:SetAlpha(enter * leave)
    center(f.panel, f, 0, (major and 4 or 53) + 32 * (1 - enter)^2 + 8 * (1 - leave))
    f.aura:SetAlpha(0.38 + 0.57 * sin(p * pi)^2)
    if award then
      f.seal:SetAlpha(1 - swap)
      f.card:SetShown(swap > 0)
      f.card:SetAlpha(swap)
      center(f.card, f.panel, -185, -20 * (1 - swap))
      f.title:SetAlpha(swap)
      f.line:SetAlpha(swap)
    else
      f.seal:SetAlpha(1)
      f.title:SetAlpha(1)
      f.line:SetAlpha(1)
    end
    for i, t in ipairs(f.sparks) do
      local a = 2 * pi * i / #f.sparks + p * 0.37
      local r = 51 + 14 * (i % 3) + p * 46
      center(t, f.panel, -185 + cos(a) * r, sin(a) * r + 29 * p)
      t:SetAlpha(0.85 * sin(pi * p)^0.5)
    end
  end
  W.tween(major and 3.1 or 1.65, paint, M.hide, f, "reveal", W.ease.linear)
end

local function chapter(a)
  local st = ns.Quests[a.story]
  local ch = st.chapters[a.chapter]
  local gain = ns.Quest.chapterUnlocks(a.story, a.chapter)
  local id = gain.legendary or gain.cards[1]
  local d = id and ns.Cards[id]
  if not d then return end
  local item = ch.item
  local art = item.card and W.cardArt(item.card) or A.relics[item.relic]
  local tag = gain.legendary and "LEGENDARY UNLOCKED" or ("CHAPTER " .. a.chapter .. " COMPLETE")
  local line = st.name
  if gain.alternatives then line = line .. "\nFour paths unlocked for your next expedition."
  elseif gain.legendary then line = line .. "\nChoose this path at the start of an expedition."
  elseif a.chapter == 1 then line = line .. "\nSingle use this expedition."
  else line = line .. "\nNew rare card added to your deck." end
  W.sound(d.rarity)
  reveal("chapter", tag, d.name, line, art or W.cardArt(id), A.rarityText[d.rarity] or gold, id)
end

local function bossIcon(id)
  local art = A.enemies[id]
  return art and art.icon or { tga = "inv_misc_head_dragon_black" }
end

function M.arrive(step)
  local a = Controller.arrival
  Controller.arrival = nil
  M.hide()
  if not a or not UI.isShown() then return end
  if a.kind == "chapter" then
    chapter(a)
  elseif a.kind == "boss" and a.combat == step.state then
    for _, e in ipairs(a.combat.enemies) do
      if e.boss then
        local rule = ns.Meta.isHeroic(a.mode) and ns.Heroic.rule(a.zone, e.id)
        W.sound("boss")
        reveal("boss", rule and (ns.Meta.modeName(a.mode):upper() .. " BOSS") or "ZONE BOSS", ns.Combat.enemyName(e),
          ns.Zone.name(a.zone) .. (rule and ("   ·   " .. rule.name) or ""), bossIcon(e.id), ember)
        break
      end
    end
  elseif a.kind == "victory" and step.won then
    local e = a.entry
    local name, icon = ns.Bosses.victory(e)
    W.sound("legendary")
    reveal("victory", ns.Meta.isHeroic(e.mode) and (ns.Meta.modeName(e.mode):upper() .. " VICTORY") or "VICTORY", name .. " has fallen",
      ns.Classes[e.class].name .. "   ·   " .. #e.beaten .. " zones cleared   ·   " .. e.hp .. " HP left",
      bossIcon(icon), gold)
  elseif a.kind == "loot" then
    local d = ns.Cards[a.id]
    if d and (d.rarity == "rare" or d.rarity == "epic") then W.sound(d.rarity) end
  end
end

function M.phase(c, e, ev)
  if not e or c.result then return end
  local last = ev.n == 2
  if e.id == "ashenwing" then
    reveal("phase", last and "FINAL PHASE" or "PHASE TWO", ev.name or "Ashenwing",
      last and "Fire Shield is active. Skyfall is coming." or "Clear the nest before Sheltering Wings.",
      bossIcon(e.id), ember)
    return
  end
  if e.id ~= "nefarian" then return end
  reveal("phase", last and "FINAL PHASE" or "PHASE TWO", ev.name or "Nefarian",
    last and "Fallen Drakonids return as Bone Constructs." or "Class Call is coming.",
    bossIcon("nefarian_dragon"), ember)
end

-- L'anneau du sort sert de point d'émission. Les couleurs viennent de la
-- spécialisation et la trajectoire dépend du type de sort.
local styles = {
  borrow_time = "clock", shadow_recall = "clock", alter_time = "clock", double_down = "clock",
  blood_rush = "pulse", primal_union = "pulse", lifeline = "pulse", amen = "pulse",
  deadeye = "arc", spring_the_trap = "arc", ice_fracture = "arc", mortal_verdict = "arc",
}
function M.cast(button, spell, legend)
  if not legend or not spell or ns.Persist.options().fast then return end
  local f = button.burst
  if not f then
    f = CreateFrame("Frame", nil, button)
    f:SetAllPoints()
    f.glow = glow(f, 112)
    center(f.glow, f, 0, 0)
    f.sparks = motes(f, 12)
    button.burst = f
  end
  local path = A.paths[legend.path]
  local color = path and path.ring or A.classColor(spell.class)
  f.glow:SetVertexColor(unpack(color))
  local style = styles[spell.id]
  f:Show()
  W.tween(0.65, function(p)
    f:SetAlpha(1 - p)
    f.glow:SetAlpha(0.25 + 0.65 * sin(pi * p))
    for i, t in ipairs(f.sparks) do
      local a = i * 2 * pi / #f.sparks
      local r = 23 + 43 * p
      if style == "clock" then a, r = a - 3.4 * p, 38 + 5 * sin(p * pi)
      elseif style == "pulse" then r = r + sin(3 * p * pi) * 11
      elseif style == "arc" then a, r = pi * (i / 18 + 0.04), r * 1.35
      else r = r + p * (i % 3) * 12 end
      t:SetVertexColor(unpack(i % 2 == 0 and ivory or color))
      center(t, f, cos(a) * r, sin(a) * r)
    end
  end, function() f:Hide() end, f, "cast", W.ease.linear)
end
