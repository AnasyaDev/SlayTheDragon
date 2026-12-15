-- Histoires de classe. Modèles et icônes déjà disponibles dans le client et le pack.
local _, ns = ...
local A = ns.Art
local function icon(tga)
  return { tga = tga, icon = "Interface\\Icons\\" .. tga }
end
local function cast(npc, model, foe, enemy)
  A.npcs[npc] = assert(A.npcs[model], model)
  A.enemies[foe] = assert(A.enemies[enemy], enemy)
end
cast("willow", "madame_eva", "grove_poacher", "lost_one_hunter")
cast("rowan", "sven_yorgen", "bark_mimic", "swampwalker")
cast("elian", "viktori", "hour_keeper", "wyrmkin_dreamwalker")
cast("vale", "gryan_stoutmantle", "hollow_captain", "morladim")
cast("meriel", "madame_eva", "eighth_voice", "shadow_weaver")
cast("nell", "althea_ebonlocke", "ledger_widow", "naraxis")
cast("bram", "ormer_ironbraid", "pack_thief", "blackrock_worg")

local function tokens(story, first, boon, token, rare, final, legendary)
  local s = ns.Quests[story]
  local one, two, three = unpack(s.chapters)
  A.cards[one.item.card] = icon(first)
  A.cards[one.reward[1][2]] = icon(boon)
  A.cards[two.reward[1][2]] = icon(rare)
  A.cards[three.item.card] = icon(final)
  A.cards[s.legendary] = icon(legendary)
  local dim = icon(token)
  dim.grey = 0.45
  local relic = icon(token)
  relic.stages = { dim, icon(token), icon(rare) }
  A.relics[two.item.relic] = relic
end
tokens("druid_restoration", "ability_druid_catform", "inv_misc_herb_felblossom", "inv_misc_idol_02",
  "spell_nature_rejuvenation", "spell_nature_forceofnature", "ability_druid_treeoflife")
A.cards.grove_intercept = icon("ability_racial_bearform")
tokens("druid_feral", "inv_misc_bearpaw_brown", "ability_racial_bearform", "inv_misc_gem_emerald_01",
  "ability_druid_catform", "inv_misc_bearpaw_black", "ability_druid_owlkinfrenzy")
tokens("mage_frost", "inv_misc_gem_sapphire_01", "spell_frost_windwalkon", "inv_misc_gear_03",
  "spell_frost_iceshock", "inv_misc_horn_01", "spell_frost_glacier")
tokens("warrior_protection", "inv_shield_03", "ability_warrior_shieldwall", "inv_shield_04",
  "ability_warrior_shieldcharge", "inv_banner_01", "inv_shield_20")
tokens("priest_shadow", "inv_scroll_03", "spell_shadow_gathershadows", "inv_misc_gem_pearl_05",
  "spell_priest_shadow_mend", "inv_misc_book_06", "spell_shadow_mindrot")
tokens("rogue_assassination", "inv_scroll_01", "ability_poisons", "inv_potion_10",
  "rogue_paralytic_poison", "inv_misc_gem_bloodstone_02", "rogue_shadow_reflection")
tokens("hunter_beast_mastery", "inv_misc_whistle_color1", "ability_mount_jungletiger", "inv_misc_monsterfang_01",
  "spell_hunter_lonewolf", "inv_misc_bone_04", "ability_hunter_pet_wolf")

cast("pip", "thor", "fel_foreman", "blazing_fireguard")
tokens("warlock_demonology", "inv_misc_shadowegg", "spell_shadow_summonimp", "inv_misc_book_09",
  "spell_warlock_soulburn", "inv_scroll_03", "ability_warlock_demonicempowerment")
A.cards.implosion = icon("ability_warlock_fireandbrimstone")
A.cards.legion_corruption = icon("spell_shadow_summonimp")
A.cards.legion_malefic_grasp = icon("ability_warlock_handofguldan")
A.cards.legion_unstable_affliction = icon("spell_shadow_summoninfernal")
A.cards.primal_union = icon("ability_druid_kingofthejungle")
A.cards.ice_fracture = icon("spell_frost_frostblast")
A.cards.venom_burst = icon("spell_shadow_contagion")
A.cards.shield_breaker = icon("ability_warrior_shieldcharge")
A.cards.void_pulse = icon("spell_priest_void_blast")
A.cards.pack_hunt = icon("ability_hunter_pet_wolf")
A.cards.soul_tithe = icon("spell_warlock_harvestoflife")
A.cards.druid_of_the_claw = icon("ability_racial_bearform")
A.cards.druid_of_the_fang = icon("ability_druid_catform")
A.cards.druid_of_the_moon = icon("spell_nature_forceofnature")
A.cards.pulverize = icon("ability_druid_mangle2")
A.cards.savage_roar = icon("ability_druid_kingofthejungle")
A.cards.celestial_alignment = icon("ability_druid_eclipse")
A.cards.druid_of_the_claw_wrath = A.cards.swipe
A.cards.druid_of_the_fang_thick_hide = A.cards.druid_of_the_fang
A.cards.druid_of_the_moon_thick_hide = A.cards.thorns
-- Pour chaque histoire, les deux récompenses rappellent le sort et la légendaire.
local function path(sid, foe, material, relic, seal, legendary, spell)
  local q = ns.Quests[sid]
  local leg = ns.Cards[q.legendary]
  tokens(sid, material, spell, relic, legendary, seal, legendary)
  A.enemies[q.spec .. "_keeper"] = assert(A.enemies[foe], foe)
  A.cards[leg.spellOverride] = icon(spell)
end
path("mage_fire", "blazing_fireguard", "spell_fire_burnout", "inv_misc_shadowegg", "inv_misc_gem_bloodstone_02",
  "artifactability_firemage_phoenixbolt", "spell_fire_volcano")
path("mage_arcane", "wyrmkin_dreamwalker", "inv_misc_gear_03", "inv_relics_hourglass", "inv_scroll_03",
  "ability_mage_arcanesurge", "inv_relics_hourglass")
path("warlock_destruction", "blazing_fireguard", "inv_misc_shadowegg", "inv_misc_idol_02", "spell_fire_burnout",
  "spell_fire_volcano", "ability_warlock_chaosbolt")
path("warrior_arms", "morladim", "inv_shield_03", "inv_misc_gear_03", "inv_banner_01",
  "ability_warrior_decisivestrike", "ability_warrior_colossussmash")
path("warrior_fury", "morladim", "inv_misc_bearpaw_brown", "inv_misc_bearpaw_black", "inv_banner_01",
  "ability_warrior_titansgrip", "ability_warrior_rampage")
path("priest_discipline", "shadow_weaver", "inv_misc_gem_pearl_05", "inv_scroll_01", "inv_misc_book_06",
  "ability_priest_atonement", "ability_priest_reflectiveshield")
path("priest_holy", "shadow_weaver", "inv_scroll_03", "inv_misc_whistle_color1", "inv_misc_book_09",
  "ability_priest_spiritoftheredeemer", "ability_priest_halo")
path("rogue_combat", "lost_one_hunter", "inv_misc_coin_01", "inv_misc_gear_03", "inv_scroll_01",
  "inv_misc_coin_02", "inv_misc_coin_01")
path("rogue_subtlety", "shadow_weaver", "inv_misc_bearpaw_black", "inv_misc_gem_pearl_05", "inv_misc_gem_sapphire_01",
  "rogue_shadow_reflection", "ability_rogue_shadowstep")
path("hunter_marksmanship", "dreaming_whelp", "ability_hunter_focusedaim", "inv_misc_gem_pearl_05", "inv_misc_monsterfang_01",
  "ability_hunter_focusedaim", "ability_hunter_snipershot")
path("hunter_survival", "blackrock_worg", "inv_misc_gear_03", "inv_misc_whistle_color1", "inv_misc_bone_04",
  "ability_hunter_traplauncher", "ability_hunter_lockandload")
A.cards.alter_time = icon("ability_mage_arcanesurge")
for id, d in pairs(ns.Cards) do
  if d.artSource and not A.cards[id] then A.cards[id] = A.cards[d.artSource] end
end
for _, leg in pairs(ns.Cards) do
  if leg.rarity == "legendary" and leg.transforms then
    for id, alt in pairs(leg.transforms) do
      A.cards[alt] = A.cards[alt] or A.cards[ns.Cards[alt].artSource or id]
    end
  end
end
A.cards.frost_fireball = icon("spell_frost_iceshock")
A.cards.frost_arcane_blast = icon("spell_frost_frostbolt02")
A.cards.shadow_smite = icon("spell_priest_voidform")
A.cards.assassination_feint = icon("ability_poisons")
A.cards.affliction_corruption = icon("spell_shadow_plaguecloud")
A.legendIntro = {
  druid_of_the_grove = "Lead three companions. Keep them alive.\nFallen allies return next zone.",
  druid_of_the_claw = "Stay in Bear. Hits build Frenzy.\nPulverize hits every enemy.",
  druid_of_the_fang = "Stay in Cat. Bleed your prey.\nSpend Combo to fuel Savage Roar.",
  druid_of_the_moon = "Stay in Moonkin. Three Solar cards\nempower Lunar cards and vice versa.",
  the_wild_within = "Track forms to shield yourself.\nUnite three to strike every enemy.",
  eternal_winter = "Keep foes Frozen or break the ice\nfor a burst of damage.",
  last_whisper = "Spread poison on death or spend it\nto strike the whole group.",
  immovable_object = "Carry Absorb into the next turn\nor spend it on Shield Breaker.",
  surrender_to_madness = "Turn Insanity into healing.\nAt five, Void Pulse hits all foes.",
  pack_echo = "Build Echoes with Skills and Attacks.\nCall the pack for up to four strikes.",
  everlasting_affliction = "Turn hits into lingering curses.\nSpend three Shards to curse all foes.",
  legion_call = "Call Wild Imps to fight for you.\nDetonate them with Implosion.",
}
for id, d in pairs(ns.Cards) do
  if d.rarity == "legendary" and d.intro then A.legendIntro[id] = d.intro end
end

-- Ces marques sont déjà dans la sauvegarde du combat. Les lire ici évite
-- d'ajouter un état dissipable ou un deuxième compteur au moteur.
function A.legendMark(c, e)
  local s, id = c.cls, c.legendary and c.legendary.id
  if not s or not id then return end
  local function mark(name, line, n)
    return { key = "legend:" .. id, text = name, n = n, icon = A.cards[id], rim = A.rim.debuff,
      info = { title = name, text = line } }
  end
  if id == "black_sun" and (e.mem.cinders or 0) > 0 then
    return mark("Brand", "One brand holds one cast. Each spent on a cast grants 11 Absorb.", e.mem.cinders)
  elseif id == "everlasting_affliction" and s.effigy == e.uid then
    return mark("Soul Effigy", "Attacking another foe transfers up to 3 DoT here.")
  elseif id == "golden_thread" and s.thread == e.uid then
    return mark("Linked", "Absolution spends Penance on this enemy.")
  elseif id == "shadow_behind" and s.echoTarget == e.uid and s.echoDamage then
    return mark("Shadow", "The shadow will strike here next turn unless recalled.", s.echoDamage)
  elseif id == "final_measure" and s.openings and s.openings[e.uid] then
    return mark("Openings", "Mortal Verdict spends openings on the last target.", s.openings[e.uid].count)
  elseif id == "eternal_winter" and s.permafrost == e.uid then
    return mark("Permafrost", "Ice Fracture skips this enemy. Demoralized lasts one turn longer.")
  elseif id == "last_whisper" and e.protectRound == c.round then
    return mark("Deep Injection", "Venom Burst leaves up to 3 DoT here this turn.")
  end
end
