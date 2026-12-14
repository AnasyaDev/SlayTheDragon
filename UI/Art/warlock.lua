-- Art du Warlock : icônes des cartes (Siphon Life comprise), des bibelots, voies, classe, ressource (Soul
-- Shard), état Malefic. Fiche : docs/classes/warlock.md (icônes : § 4 et § 6). Vue de classe en fin de fichier
-- (§ 10, maquette C1 : bouton du sort de classe, pastille « 4/5 », prochain tic sous Malefic, DoT réel en main).
-- Champ `tga` = icône améliorée de Media/Icons (tools/build_media.py --icons-only la copie depuis le pack
-- d'icônes local) ; `icon` = repli par chemin du client (icône pas encore copiée : aucun plantage).
local _, ns = ...

local Art = ns.Art
local hex = Art.hex

local function I(tga)
  return { tga = tga, icon = "Interface\\Icons\\" .. tga:lower() }
end

local cards = {
  -- sort de classe et départ
  siphon_life         = I("Spell_Shadow_Requiem"),
  shadow_bolt         = I("Spell_Shadow_ShadowBolt"),
  demon_skin          = I("Spell_Shadow_RagingScream"),
  corruption          = I("Spell_Shadow_AbominationExplosion"),
  -- l'icône de Malefic Grasp (Mists of Pandaria) manque au pack : Curse of Achimonde à la place
  malefic_grasp       = I("Spell_Shadow_CurseOfAchimonde"),
  -- Affliction
  seed_of_corruption  = I("Spell_Shadow_SeedOfDestruction"),
  unstable_affliction = I("Spell_Shadow_UnstableAffliction_3"),
  curse_of_exhaustion = I("Spell_Shadow_GrimWard"),
  haunt               = I("Ability_Warlock_Haunt"),
  soul_rot            = I("INV_Ability_Warlock_SoulRot"),
  dark_pact           = I("Spell_Shadow_DarkRitual"),
  soul_swap           = I("ability_warlock_soulswap"),
  agony               = I("Spell_Shadow_CurseOfSargeras"),
  death_coil          = I("Spell_Shadow_DeathCoil"),
  summon_darkglare    = I("INV_BeholderWarlock"),
  -- Demonology
  summon_imp          = I("Spell_Shadow_SummonImp"),
  summon_voidwalker   = I("Spell_Shadow_SummonVoidWalker"),
  demonbolt           = I("INV_DemonBolt"),
  spell_lock          = I("Spell_Shadow_MindRot"),
  soul_link           = I("ability_warlock_SoulLink"),
  life_tap            = I("Spell_Shadow_BurningSpirit"),
  hand_of_guldan      = I("ability_warlock_handofguldan"),
  soulstone           = I("Spell_Shadow_SoulGem"),
  summon_felhunter    = I("Spell_Shadow_SummonFelHunter"),
  summon_felguard     = I("Spell_Shadow_SummonFelGuard"),
  -- Destruction
  immolate            = I("Spell_Fire_Immolation"),
  incinerate          = I("Spell_Fire_Burnout"),
  conflagrate         = I("Ability_Warlock_Backdraft"),
  shadow_ward         = I("Spell_Shadow_AntiShadow"),
  chaos_bolt          = I("Ability_Warlock_ChaosBolt"),
  rain_of_fire        = I("Spell_Shadow_RainOfFire"),
  soul_fire           = I("Spell_Fire_Fireball02"),
  eradication         = I("Ability_Warlock_Eradication"),
  shadowfury          = I("ability_warlock_shadowfurytga"),
  summon_infernal     = I("Spell_Shadow_SummonInfernal"),
}
for id, e in pairs(cards) do Art.cards[id] = e end

Art.paths.affliction  = { name = "Affliction",  ring = hex("#5fa040"), ink = hex("#24461a") }
Art.paths.demonology  = { name = "Demonology",  ring = hex("#8a4fc9"), ink = hex("#3a1c5e") }
Art.paths.destruction = { name = "Destruction", ring = hex("#d0602c"), ink = hex("#5e2410") }

-- (Orb of Soran'ruk et Felheart Horns : icônes à confirmer contre les objets du jeu, fiche § 6)
Art.relics.orb_of_soranruk = I("INV_Misc_Orb_03")
Art.relics.healthstone     = I("INV_Stone_04")
Art.relics.felcloth_bag    = I("INV_Misc_Bag_FelclothBag")
Art.relics.black_book      = I("INV_Misc_Book_06")
Art.relics.infernal_stone  = I("INV_Stone_05")
Art.relics.felheart_horns  = I("INV_Helmet_08")

-- État Malefic (§ 1.4) : icône de Malefic Grasp ; définition courte seulement si la classe a déclaré l'état
-- (Core/Classes/warlock.lua, chargé avant ce fichier).
Art.statuses.malefic = I("Spell_Shadow_CurseOfAchimonde")
if ns.Statuses and ns.Statuses.malefic then
  Art.statusShort.malefic = "DoT ticks double, then halves instead of −1."
end

Art.classes.warlock = I("ClassIcon_Warlock")
Art.classes.warlock.wow = "WARLOCK"
-- Soul Shard : l'objet Soul Shard de WoW classique
Art.classes.warlock.resource = { tga = "INV_Misc_Gem_Amethyst_02", icon = "Interface\\Icons\\inv_misc_gem_amethyst_02",
  color = "textSoft" }

---------------------------------------------------------------------------
-- Vue de classe (ns.ClassViews.warlock ; contrat : docs/classes.md, « Interface »)
---------------------------------------------------------------------------
-- Décisions du joueur (maquette C1, 14/12/2026) : un seul chiffre en clair, sous le bouton du sort de classe (le
-- soin que rend Siphon Life maintenant) ; tout le reste dans les infobulles (bouton, pastille, jetons d'état des
-- ennemis). Aucun texte sur la scène.
local C = Art.C
local Combat = ns.Combat
local floor, min = math.floor, math.min

-- Aperçu du moteur sans trace : les crochets interrogés (tic sous Malefic…) comptent des statistiques, qu'un
-- survol ou un rendu ne doit pas toucher ; ni journal. nil si l'aperçu échoue.
local function peek(c, fn, ...)
  local st, q = c.stats, c.quiet
  c.stats, c.quiet = nil, true
  local ok, a, b, d = pcall(fn, ...)
  c.stats, c.quiet = st, q
  if ok then return a, b, d end
  return nil
end

-- Siphon Life : soin rendu maintenant, après le prochain tic, part perdue au-delà des PV max (Warlock.siphonPreview,
-- Warlock.siphonAfterTick). Lignes de l'infobulle du bouton : 60 caractères au plus.
function Art.warlockSpellPreview(c)
  local Wl = ns.Warlock
  if not Wl or not c or not c.spell then return nil end
  local got, _, over = peek(c, Wl.siphonPreview, c)
  if not got then return nil end
  local after = peek(c, Wl.siphonAfterTick, c) or 0
  local lines = { "Now: +" .. got, "After next tick: +" .. after }
  if over and over > 0 then lines[#lines + 1] = { over .. " over max HP", C.badText[1], C.badText[2], C.badText[3] } end
  return { value = "+" .. got, good = got > 0, lines = lines, now = got, after = after, over = over or 0 }
end

-- Prochain tic d'un ennemi sous Malefic : « Next tick: 30, then DoT 7. » (nil sans Malefic ou sans DoT).
function Art.warlockTickLine(c, e)
  local Wl = ns.Warlock
  local pain = e and e.st and e.st.pain or 0
  if not Wl or e.dead or pain <= 0 or not Wl.malefic(e) then return nil end
  local dmg = peek(c, Combat.zmodify, c, "dotTick", pain, e, pain) or 2 * pain
  if dmg >= e.hp then return ("Next tick: %d, lethal."):format(dmg) end
  local left = peek(c, Wl.dotAfterTick, c, e) or 0
  if left > 0 then return ("Next tick: %d, then DoT %d."):format(dmg, left) end
  return ("Next tick: %d, then the DoT ends."):format(dmg)
end

-- Soul Shards que détiendra le Warlock à la pose du DoT d'une carte jouée maintenant : ceux d'aujourd'hui plus ceux
-- que son coût en PV donne (reste compris, plafond), comme Warlock.payShards.
function Art.warlockShardsAfterPay(c, d, inst)
  local Wl = ns.Warlock
  local res = c.player.res or 0
  local pay = peek(c, Combat.payHpOf, c, d, inst) or 0
  if pay <= 0 or not Wl then return res end
  local per = math.max(1, Wl.hpPerShard(c))
  local gained = floor(((c.cls and c.cls.hpRest or 0) + pay) / per)
  local cap = Combat.resCap(c)
  return cap and min(cap, res + gained) or res + gained
end

-- Texte réel d'une carte en main : chaque « Apply DoT N » d'une carte jouée gagne +1 par Soul Shard à la pose
-- (fiche § 1.2) ; nil si rien ne change (pas de DoT posé par la carte, Cast résolue plus tard, Surge avant le DoT).
function Art.warlockCardText(c, inst, d)
  local text = d and d.text
  if not text or d.cast or not text:find("Apply DoT %d") then return nil end
  local dot = false
  for _, e in ipairs(d.effects or {}) do
    if e[1] == "surge" and not dot then return nil end
    if e[1] == "apply" and e[2] == "pain" then dot = true end
  end
  if not dot then return nil end
  local bonus = Art.warlockShardsAfterPay(c, d, inst)
  if bonus <= 0 then return nil end
  return (text:gsub("Apply DoT (%d+)", function(n) return "Apply DoT " .. (tonumber(n) + bonus) end))
end

ns.ClassViews.warlock = {
  -- un seul chiffre sous le bouton ; lignes de l'infobulle
  spellPreview = Art.warlockSpellPreview,
  -- pastille : « 4/5 »
  badgeText = function(c)
    local cap = Combat.resCap(c) or 5
    return ("%d/%d"):format(c.player.res or 0, cap)
  end,
  -- infobulle de la pastille : PV à payer pour le prochain Soul Shard s'il y a un reste
  resourceNote = function(c)
    local Wl = ns.Warlock
    if not Wl or (c.cls and c.cls.hpRest or 0) <= 0 then return nil end
    return ("%d HP to the next Soul Shard."):format(Wl.hpToNext(c))
  end,
  -- infobulle des jetons Malefic et DoT d'un ennemi sous Malefic
  statusNow = function(c, e, id)
    if id ~= "malefic" and id ~= "pain" then return nil end
    return Art.warlockTickLine(c, e)
  end,
  cardText = Art.warlockCardText,
  -- journal : Soul Shard perdu au plafond, soin possible plus grand que le soin rendu
  event = function(host, ev, v)
    if ev.t == "shard_lost" then
      v:Push(0.1, function()
        ns.Widgets.float(v.parent, (v.manaX or 76) + 44, (v.manaY or 466) - 40,
          (ev.n or 1) > 1 and (ev.n .. " Soul Shards lost") or "Soul Shard lost", C.badText, 15, 1.1, 26)
      end)
    elseif ev.t == "siphon" and (ev.possible or 0) > (ev.amount or 0) then
      v:Push(0.1, function()
        local x, y = v:UnitPos("player")
        if x then ns.Widgets.float(v.parent, x, y - 120, ("%d possible"):format(ev.possible), C.textSoft, 14, 1.3, 14) end
      end)
    end
  end,
}
