-- Art du Warlock : icônes des cartes (Siphon Life comprise), des bibelots, voies, classe, ressource (Soul
-- Shard), état Malefic. Fiche : docs/classes/warlock.md (icônes : § 4 et § 6). Aucune vue de classe propre
-- pour l'instant (pastille, emplacement de Siphon Life et aperçus : maquettés à part, § 10).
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
