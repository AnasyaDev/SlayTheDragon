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
-- Couleur de classe du jeu (#8788EE) : case, rencontre et feu de camp des quêtes de classe ; encre du titre sur le
-- parchemin (lisible, plus bleue que le violet sombre des rencontres d'histoire #55237d) ; maquettes du 15/12/2026.
Art.classes.warlock.color = hex("#8788EE")
Art.classes.warlock.ink = { 0.33, 0.27, 0.72 }
-- Quête de classe Affliction (docs/quetes.md ; interface : docs/interface.md, « Quêtes de classe et légendaires »).
-- Icônes déjà dans Media/Icons ; Summon Doomguard et Major Soulstone : icônes provisoires.
Art.cards.sealed_grimoire        = I("INV_Misc_Book_09")
Art.cards.ritual_candles         = I("INV_Misc_Candle_02")
Art.cards.summon_doomguard       = I("Spell_Shadow_RitualOfSacrifice")
Art.cards.major_soulstone        = I("Spell_Shadow_SoulGem")
Art.cards.everlasting_affliction = I("Spell_DeathKnight_NecroticPlague")
Art.relics.hollow_soulstone      = I("INV_Misc_Gem_Amethyst_02")
-- trois états de la pierre (ns.Quest.view(exp).stage : 0 vide, 1 à moitié pleine, 2 pleine) : éclat d'âme éteint
-- (grisé, assombri), éclat d'âme, pierre d'âme allumée ; aucun compteur affiché (le joueur devine)
Art.relics.hollow_soulstone.stages = {
  { tga = "INV_Misc_Gem_Amethyst_02", icon = "Interface\\Icons\\inv_misc_gem_amethyst_02", grey = 0.45 },
  I("INV_Misc_Gem_Amethyst_02"),
  I("Spell_Shadow_SoulGem"),
}
-- Gakin the Darkbinder : créature 6122 de la version classique (absente des caches Forever, non vérifiable hors
-- jeu) ; replis du cache enUS : Maximillian Crowe (906) 3271, Dane Winslow (6373) 5087, Drusilla La Salle (459) 3345
-- Médaillon de repli (aucun modèle chargé) : portrait d'humain comme les autres PNJ de Hurlevent, pas le grimoire
-- (l'objet qu'il remet : ce serait un indice de trop sur le personnage)
Art.npcs.gakin = { creature = 6122, display = { 3271, 5087, 3345 },
  icon = { icon = 236448, tga = "Achievement_Character_Human_Male" } }
-- Doomguard (chapitre 3) : Doomguard (249236, cache enUS) 4426 ; repli Doomguard Xarkul (267439) 2727
Art.enemies.doomguard = { creature = 249236, display = { 4426, 2727 }, icon = I("Spell_Shadow_RitualOfSacrifice") }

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

-- Siphon Life : chiffre sous le bouton = ce que vaut le sort sans tenir compte des PV max (Warlock.siphonPreview :
-- soin rendu + part au-delà des PV max, réduction de soin comprise) ; « +15 » même à PV pleins. Infobulle du bouton
-- (décision du joueur, 15/12/2026) : rien que la règle, aucune ligne de classe (au joueur de voir ses PV).
function Art.warlockSpellPreview(c)
  local Wl = ns.Warlock
  if not Wl or not c or not c.spell then return nil end
  if c.spell.id == "implosion" then
    local n = Wl.imps(c)
    return { value = n .. "/" .. Wl.IMP_CAP, good = n > 0, lines = {
      ("Wild Imps: %d. Each attacks for %d at end of turn."):format(n, Wl.impDamage(c)),
      ("Explosion: %d base damage to each enemy."):format(Wl.blast(c)),
      n < Wl.IMP_CAP and ("Next Imp: %d per enemy (+%d)."):format(Wl.blast(c, n + 1),
        Wl.blast(c, n + 1) - Wl.blast(c)) or "Maximum Imps reached.",
    } }
  end
  local got, _, over = peek(c, Wl.siphonPreview, c)
  if not got then return nil end
  local total = got + (over or 0)
  return { value = "+" .. total, good = total > 0, lines = {} }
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
  -- Coup simple et une seule cible possible. L'aperçu respecte les bonus de
  -- dégâts mais ne simule ni les procs ni les conséquences du coup.
  if c.legendary and c.legendary.id == "everlasting_affliction" and text and text:match("^Deal %d+%.$")
    and not d.cast and d.effects and #d.effects == 1 and d.effects[1][1] == "damage" then
    local alive = Combat.aliveEnemies(c)
    if #alive == 1 then
      local amount = peek(c, Combat.calcDamage, c, c.player, alive[1], d.effects[1][2], d)
      if amount then return "Apply DoT " .. ns.Warlock.afflictionDot(amount) .. "." end
    end
  end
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

-- Cartes épiques (fiche § 5) : icônes, et note de l'épique sur son jeton des états du héros (W.noteEpics, comme
-- les autres classes) : ligne de l'infobulle (ce qu'elle fait maintenant), compteur sur l'icône, vrai si sa règle
-- est inactive (icône atténuée). Ne lit que le combat ; lue aussi par le harnais.
Art.cards.soul_leech          = I("Ability_Warlock_ImprovedSoulLeech")
Art.cards.pandemic            = I("Spell_Shadow_Contagion")
Art.cards.demonic_empowerment = I("Ability_Warlock_DemonicEmpowerment")
Art.cards.fire_and_brimstone  = I("Ability_Warlock_FireandBrimstone")
Art.cards.dark_harvest        = I("Spell_Warlock_HarvestofLife")
Art.cards.master_demonologist = I("Spell_Shadow_ShadowPact")
Art.cards.dark_soul           = I("spell_Warlock_Soulburn")

function Art.warlockEpicText(c, want)
  local WL = ns.Warlock
  if not (WL and WL.epic) or c.result then return nil end
  local id, src = WL.epic(c, want)
  if not id then return nil end
  local d = ns.Card.def(src)
  if c.spell and c.spell.id == "implosion" then
    if id == "soul_leech" then
      local heal = math.min(WL.imps(c), c.player.res) * WL.perShard(c)
      local n = math.floor(Combat.modify(c, "heal", heal) * d.epicPct / 100)
      return ("Next Implosion: +%d Absorb"):format(n), tostring(n), n == 0
    elseif id == "dark_harvest" then
      if c.cls.harvest == c.round then return "Harvest used this turn", nil, true end
      local n = #WL.harvestTargets(c, d.epicN)
      return ("Next Implosion: %d DoT ticks"):format(n), tostring(n), n == 0
    end
  end
  if id == "soul_leech" then
    if (c.player.res or 0) <= 0 then return "No Soul Shard: no Siphon Life", nil, true end
    local got, _, over = peek(c, WL.siphonPreview, c)
    if not got then return nil end
    local n = math.floor((got + over) * (d.epicPct or 0) / 100)
    return ("Next Siphon Life: +%d Absorb"):format(n), tostring(n), n == 0
  elseif id == "pandemic" then
    local alive = #ns.Combat.aliveEnemies(c)
    if alive < 2 then return "No other enemy to spread to", nil, true end
    return ("Single-target DoT cards: DoT %d to each other enemy"):format(d.epicN), tostring(d.epicN)
  elseif id == "demonic_empowerment" then
    if not WL.demon(c) then return "No demon: lost Soul Shards do nothing", nil, true end
    local cls = c.cls or {}
    local used = cls.unleashRound == c.round and (cls.unleash or 0) or 0
    local left = math.max(0, d.epicN - used)
    if left == 0 then return "Demon actions used this turn", "0", true end
    return ("Lost Soul Shards: the demon acts, %d left this turn"):format(left), tostring(left)
  elseif id == "fire_and_brimstone" then
    local n = 0
    for i = 1, #c.enemies do
      local e = c.enemies[i]
      if not e.dead and (e.st.pain or 0) > 0 then n = n + 1 end
    end
    if n == 0 then return "No enemy with DoT", nil, true end
    return ("Attacks raise DoT by %d"):format(d.epicN), "+" .. d.epicN
  elseif id == "dark_harvest" then
    if c.cls and c.cls.harvest == c.round then return "Harvest used this turn", nil, true end
    local n = #WL.harvestTargets(c, d.epicN)
    if n == 0 then return "No enemy with DoT", nil, true end
    return ("Next Siphon Life: %d DoT %s at once"):format(n, n == 1 and "ticks" or "tick"), tostring(n)
  elseif id == "master_demonologist" then
    local n = WL.masteryAbsorb(c, src)
    if n <= 0 then return "No demon: no Absorb", nil, true end
    return ("End of turn: +%d Absorb"):format(n), "+" .. n
  elseif id == "dark_soul" then
    local cap = ns.Combat.resCap(c) or d.epicN
    return ("Soul Shards up to %d"):format(cap), tostring(cap)
  end
  return nil
end

-- Jetons de la vue de classe (définie plus haut) : les épiques notent le leur ; des jetons déjà posés sont gardés
-- (chaînage).
do
  local V = ns.ClassViews.warlock or {}
  ns.ClassViews.warlock = V
  local base = V.tokens
  V.tokens = function(c, list)
    if base then base(c, list) end
    ns.Widgets.noteEpics(c, list, Art.warlockEpicText)
  end
end
