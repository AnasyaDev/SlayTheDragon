-- Cartes : une instance est { uid, id, up } et ne change jamais pendant un combat
-- (les clones de simulation la partagent). La définition vient de ns.Cards[id],
-- fusionnée avec ses paliers d'amélioration (docs/ameliorations.md).
--
-- Paliers (décision du joueur du 15/11/2026 : jusqu'à trois améliorations, écrites à la main) : la fiche
-- porte up (palier 1), up2, up3 ; chaque palier ne donne que les champs qui changent PAR RAPPORT AU PALIER
-- PRÉCÉDENT (cumul : fiche effective au palier n = base ⊕ up ⊕ … ⊕ up_n, tables remplacées en bloc). Un palier
-- n'existe que si les précédents existent (Card.tiers).
-- Instance : up = false (palier 0) ou le palier 1..3 (nombre). up = true (forme d'avant les paliers, encore
-- écrite par du code ou des données plus anciennes) vaut le palier 1 partout : lire le palier par Card.level,
-- tester « améliorée » par la vérité de up (vrai dès le palier 1).
local _, ns = ...

local Card = {}
ns.Card = Card

-- Palier maximal d'une carte, et champs de la fiche qui portent les paliers 1, 2, 3.
Card.MAX_UP = 3
Card.UP_KEYS = { "up", "up2", "up3" }

local cache = {}

-- Palier 0..3 d'une instance ou d'une valeur du champ up (false / nil = 0, true = 1, n = n).
function Card.level(x)
  if type(x) == "table" then x = x.up end
  if x == true then return 1 end
  if type(x) == "number" and x >= 1 then
    x = math.floor(x)
    return x < Card.MAX_UP and x or Card.MAX_UP
  end
  return 0
end

-- Valeur du champ up d'une instance pour un palier (ou une valeur up) : false au palier 0, sinon le nombre.
function Card.upValue(x)
  local n = Card.level(x)
  return n > 0 and n or false
end

-- Suffixe du nom au palier n : "", "+", "+2", "+3".
function Card.suffix(x)
  local n = Card.level(x)
  if n == 0 then return "" end
  return n == 1 and "+" or ("+" .. n)
end

-- Nombre de paliers écrits d'une carte (0..3) : up, puis up2, puis up3, sans trou.
function Card.tiers(id)
  local base = ns.Cards[id]
  if not base then return 0 end
  local n = 0
  while n < Card.MAX_UP and base[Card.UP_KEYS[n + 1]] ~= nil do n = n + 1 end
  return n
end

-- Une carte à ce palier (instance ou valeur up) peut-elle monter d'un palier ? (palier suivant écrit, < 3)
function Card.canUp(id, up)
  return Card.level(up) < Card.tiers(id)
end

-- Fiche effective d'une carte à un palier (valeur up : false, true, 1..3). Champs ajoutés : plus = palier
-- (0..3), isUp = true dès le palier 1 ; nom suivi de Card.suffix. Un palier non écrit est une erreur, sauf
-- pour un sort de classe (classSpell : Siphon Life, jamais amélioré) : sa fiche de base à tout palier.
-- Cache par palier puis par id (aucune chaîne construite à chaque appel : appelé des millions de fois par
-- les crochets en simulation).
function Card.defById(id, up)
  local n
  if not up then n = 0 elseif up == true then n = 1 else n = Card.level(up) end
  local byId = cache[n]
  local d = byId[id]
  if d then return d end
  local base = ns.Cards[id]
  if not base then error("unknown card: " .. tostring(id)) end
  -- (sort de classe, ou carte sans palier noUpgrade : objet de quête, légendaire, épique temporaire)
  if base.classSpell or base.noUpgrade then n = 0 end -- (mise en cache sous le palier demandé)
  d = {}
  for k, v in pairs(base) do
    if k ~= "up" and k ~= "up2" and k ~= "up3" then d[k] = v end
  end
  d.plus = n
  if n > 0 then
    for i = 1, n do
      local t = base[Card.UP_KEYS[i]]
      if not t then error("card without upgrade " .. i .. ": " .. id) end
      for k, v in pairs(t) do d[k] = v end
    end
    d.name = base.name .. Card.suffix(n)
    d.isUp = true
  end
  byId[id] = d
  return d
end

-- Oublie les fiches effectives calculées (tests et harnais qui posent ou retirent des paliers en cours de route).
function Card.clearCache()
  cache = { [0] = {}, {}, {}, {} }
end
Card.clearCache()

-- Fiche effective d'une instance (chemin rapide : fiche déjà en cache, sans passer par Card.defById).
function Card.def(inst)
  local up = inst.up
  local n
  if not up then n = 0 elseif up == true then n = 1 else n = Card.level(up) end
  local d = cache[n][inst.id]
  if d then return d end
  return Card.defById(inst.id, up)
end

function Card.new(id, up, uid)
  return { id = id, up = Card.upValue(up), uid = uid }
end

-- Une carte appartient à une classe (champ class) ou est commune (class absent : cartes neutres,
-- prévues par le GDD, proposées seulement chez le marchand et dans les rencontres : neutral = true).
-- Déblocage : level (niveau de classe), zone (carte de zone), tier (neutres : palier commun), lus par
-- Expedition.unlocked (docs/zones.md).
function Card.inClass(d, class, neutral)
  if d.class == nil then return neutral and d.neutral == true end
  return d.class == class
end

-- Carte épique (rarity = "epic", au-dessus de rare) : une seule par expédition (docs/expedition.md, « Cartes
-- épiques »), jamais dans les récompenses ordinaires.
function Card.isEpic(d)
  return d ~= nil and d.rarity == "epic"
end

-- Épique temporaire (rarity = "epic", temporary = true : Summon Doomguard, docs/quetes.md) : une carte jouée,
-- piochée comme les autres, qui quitte le deck à la fin du combat où elle a été jouée (usage unique). Elle reste une
-- épique pour la rareté (jamais copiée, jamais améliorée au hasard, jamais dans les récompenses ordinaires) mais
-- n'est pas une règle en jeu (Card.isRuleEpic).
function Card.isTemporary(d)
  return d ~= nil and d.temporary == true
end

-- Épique « règle » : en jeu dès le début de chaque combat (Combat.new : c.epic, c.moreEpics), hors de toute pile.
function Card.isRuleEpic(d)
  return d ~= nil and d.rarity == "epic" and not d.temporary
end

-- Carte légendaire (rarity = "legendary", docs/quetes.md) : règle en jeu dès le début de chaque combat (crochets
-- deckHooks, comme un passif), une seule par deck, gagnée par la fin d'une histoire de quête de classe et choisie
-- au départ (option path). Jamais proposée (récompense, marchand, chute), jamais retirée, copiée ni transformée.
function Card.isLegendary(d)
  return d ~= nil and d.rarity == "legendary"
end

-- Objet de quête porté dans le deck (questItem = true : Sealed Grimoire, Ritual Candles) : injouable, jamais
-- proposé, ni retiré, ni copié, ni amélioré, ni transformé ; pas une Curse.
function Card.isQuestItem(d)
  return d ~= nil and d.questItem == true
end

-- Carte verrouillée dans le deck : ni retirée (marchand, rencontre), ni copiée, ni transformée (légendaire, objet
-- de quête).
function Card.locked(d)
  return Card.isLegendary(d) or Card.isQuestItem(d)
end

-- Carte collectionnable : proposable en récompense, chez le marchand, en rencontre, montrée par la
-- progression. Une variante (variant = true : carte transformée par une épique, champ transforms) ne
-- l'est jamais.
function Card.collectible(d)
  return d ~= nil and not d.variant
end

-- Les épiques de règle fournissent leurs variantes au palier possédé.
-- La légendaire a priorité si plusieurs effets transforment la même carte.
function Card.transformsOf(deck)
  local map, legendary, alternates
  for i = 1, #deck do
    local inst = deck[i]
    local base = ns.Cards[inst.id]
    if Card.isLegendary(base) then
      legendary, alternates = base.transforms, base.alternates
    elseif Card.isRuleEpic(base) then
      local d = Card.defById(inst.id, math.min(Card.level(inst), Card.tiers(inst.id)))
      if d.transforms then
        if not map then map = d.transforms
        else
          map = ns.Util.copyMap(map)
          for k, v in pairs(d.transforms) do map[k] = v end
        end
      end
    end
  end
  if not map or not legendary then return map or legendary, alternates end
  map = ns.Util.copyMap(map)
  for k, v in pairs(legendary) do map[k] = v end
  return map, alternates
end

-- Le côté d'une carte dépend de son rang dans le deck, avant le mélange.
-- Les récompenses et la boutique annoncent le côté de la prochaine copie.
function Card.nextVariant(deck, id)
  local map, alternates = Card.transformsOf(deck)
  if alternates and alternates[id] then
    local n = 0
    for _, t in ipairs(deck) do if t.id == id then n = n + 1 end end
    if n % 2 == 1 then return alternates[id] end
  end
  return map and map[id]
end

function Card.applyTransforms(deck)
  local map, alternates = Card.transformsOf(deck)
  local seen = alternates and {}
  if not map or next(map) == nil then return deck end
  local out = {}
  for i = 1, #deck do
    local card = deck[i]
    local v = map[card.id]
    if alternates and alternates[card.id] then
      if seen[card.id] then v = alternates[card.id] end
      seen[card.id] = not seen[card.id]
    end
    local vd = v and not Card.locked(ns.Cards[card.id]) and ns.Cards[v]
    if vd then
      -- la variante garde le palier de l'originale, borné à ses propres paliers écrits
      out[i] = { id = v, up = Card.upValue(math.min(Card.level(card), Card.tiers(v))), from = card.id }
    else
      out[i] = card
    end
  end
  return out
end

-- Cartes proposables en récompense pour une classe (hors cartes de base, épiques et variantes) ; neutral =
-- cartes neutres comprises (marchand, rencontres).
function Card.pool(class, neutral)
  local list = {}
  for id, d in pairs(ns.Cards) do
    if Card.inClass(d, class, neutral) and d.rarity ~= "basic" and d.rarity ~= "epic" and not d.noReward
        and not d.variant and not d.questUnlock and not Card.locked(d) then
      list[#list + 1] = id
    end
  end
  table.sort(list)
  return list
end
