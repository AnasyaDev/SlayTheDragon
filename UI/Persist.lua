-- Chargement de SlayTheDragonDB et options de l'interface.
-- Le format de la sauvegarde appartient à Core/Save.lua (migrations, validation, quarantaine,
-- journal). Save conserve aussi les options et la progression du tutoriel.
-- L'expédition en cours (db.current) est modifiée sur place par Core/Expedition.lua :
-- rien à recopier après une action. WoW écrit le fichier au /reload, à la déconnexion
-- et à la fermeture normale du client.
local _, ns = ...

local U, Save = ns.Util, ns.Save

local Persist = {}
ns.Persist = Persist

Persist.DEFAULT_OPTIONS = {
  autoOpen = true,     -- ouvrir au décollage
  autoClose = true,    -- fermer à l'atterrissage
  scale = 1.15,
  speed = 1.0,         -- multiplicateur de vitesse des animations
  fast = false,        -- mode rapide : animations quasi instantanées
  reducedGuide = false,
  decor = true,        -- décor illustré (illustrations validées seulement) ; faux = toujours peint
  artChecks = {},      -- verdicts de /slay scenery test : tostring(fichier) -> true (validé) | false (refusé)
  minimap = { hide = false, angle = 215 },
  facingPlayer = 0.6,  -- orientation des modèles (radians), réglable par /slay facing
  facingEnemy = -0.6,
  point = nil,         -- { point, relPoint, x, y } de la fenêtre
}

local function fillDefaults(dst, defaults)
  for k, v in pairs(defaults) do
    if dst[k] == nil then
      dst[k] = U.copy(v)
    elseif type(v) == "table" and type(dst[k]) == "table" then
      fillDefaults(dst[k], v)
    end
  end
end

-- Lit (et met au format courant) la base globale ; à appeler à ADDON_LOADED.
-- Une sauvegarde d'une version plus récente de l'addon n'est pas touchée : on joue alors
-- sur une base de session, jamais écrite (Persist.readOnly).
function Persist.init()
  local raw = _G.SlayTheDragonDB
  local before = type(raw) == "table" and tonumber(raw.version) or nil
  local db, note = Save.migrate(raw)
  Persist.note = note
  -- sauvegarde d'avant les arbres de talents (v8) : l'accueil dit une fois les points à dépenser
  -- (« You have N talent points to spend. », UI/Controller.lua ; effacé au départ ou à l'écran Progress)
  Persist.talentNotice = (note == "migrated" and before and before < 8) or nil
  if note == "newer" then
    Persist.readOnly = true
    db = Save.new()
  else
    Persist.readOnly = false
    _G.SlayTheDragonDB = db
  end
  if type(db.options) ~= "table" then db.options = {} end
  db.options.flatRibbon = nil -- ancienne option (/slay ruban, ruban incliné) : le ruban est horizontal
  -- anciennes options du zoom au survol (/slay zoom, retiré : plus aucun agrandissement au survol) :
  -- toute valeur enregistrée est ignorée et effacée
  db.options.zoom, db.options.zoomSlow = nil, nil
  fillDefaults(db.options, Persist.DEFAULT_OPTIONS)
  Persist.db = db
  ns.Tutorial.init(db)
  return db, note
end

function Persist.options()
  return (Persist.db or Persist.init()).options
end
