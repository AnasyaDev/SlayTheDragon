-- Préférences de ciblage contre un groupe. Sans groupe, le moteur conserve
-- toutes les cibles ordinaires. Les actions partagées ne sont jamais modifiées.
local _, ns = ...
local E, P = ns.Enemies, ns.Party
P.roles, P.moves = {}, {}

local function role(key, ids)
  for id in ids:gmatch("%S+") do
    assert(E[id], id)
    P.roles[id] = key
  end
end
role("shooter", [[
  mystic sorcerer shadow_weaver mosshide_mystic dragonmaw_bonewarder
  bloodscalp_witch_doctor skullsplitter_mystic bloodscalp_headhunter marsh_oracle
  lost_one_hunter blackrock_sorcerer firegut_ogre_mage firebrand_pyromancer blue_drakonid
]])
role("predator", [[
  bandit defias_henchman dark_runner night_runner vile_fang venom_spider
  mottled_raptor wetlands_crocolisk mottled_scytheclaw shadowmaw_panther
  lashtail_raptor young_stranglethorn_tiger sawtooth_crocolisk deathstrike_tarantula
  blackrock_worg ember_worg rookery_whelp rookery_whelpling
]])

-- Les autres coups directs conservent la priorité de mêlée.
local function moves(id, prefs)
  local def = assert(E[id])
  for key in pairs(prefs) do assert(def.moves[key], id .. "." .. key) end
  P.moves[id] = prefs
end
moves("rhahkzor", { slam = "sweep" })
moves("vancleef", { combo = "predator", kick = "shooter" })
moves("stitches", { spew = "sweep" })
moves("morbent_fel", { shadow_bolt = "shooter", shadow_bolt2 = "shooter", drain_life = "predator", drain_life2 = "predator" })
moves("sarltooth", { leap = "predator" })
moves("modr", { slam = "sweep" })
moves("nekrosh", { shadow_bolt = "shooter", cleave = "sweep" })
moves("king_bangalash", { pounce = "predator" })
moves("jindo", { volley = "sweep", bolt = "shooter" })
moves("wyrmak", { sweep = "sweep", cleave = "sweep" })
moves("somnus", { breath = "sweep", breath2 = "sweep", deep_breath = "sweep", claw2 = "predator" })
moves("gruklash", { pummel = "shooter" })
moves("grark_lorkrub", { cleave = "sweep", mortal = "predator", torch = "shooter" })
moves("panzor", { stomp = "sweep", rampage = "predator" })
moves("rend_gyth", { whirlwind = "sweep", flame = "shooter", mortal = "predator" })
moves("nefarian", { tail_sweep = "sweep", volley = "sweep", shadow_bolt = "shooter", cleave = "predator" })
