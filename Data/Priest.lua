-- Cartes du Prêtre. Chiffres = points de départ, à corriger par la simulation.
-- Champs : name, cost, type (attack|skill|power), school (holy|shadow), rarity
-- (basic|common|uncommon|rare), path (discipline|shadow|holy|start), target ("enemy" ou nil),
-- effects, text, et up = champs remplacés par l'amélioration (dont text).
-- level = niveau de classe qui débloque la carte (1 à 7, docs/classes/priest-progression.md ;
-- Core/Meta.lua).
-- Mots-clés : cast (incantation), cooldown = N, exhaust (Consumée), retain (Conservée),
-- power (Pouvoir, avec hooks).
-- Écriture de `text` (docs/interface.md, « Langage des cartes », textes affichés en anglais) : une
-- clause par ligne, séparées par « \n » ; « Status: effect » = si l'état est présent (sur soi pour un
-- bienfait, sur la cible pour un affaiblissement) ; conditions nommées : Execute, Surge, Last Breath,
-- Shadow ; chaque état posé par les effets a sa ligne, en dernier, sans point : « Gain » (sur soi,
-- suivi du nom de l'état) ou « Apply » (sur un ennemi, « to all » pour tous), nom, nombre, et « ⌛ »
-- si le nombre est une durée en tours (état `duration` ou `turns`, Core/Statuses.lua). Les mots de la
-- plaque du bas (« Power. », « Cast. » en tête, « Cooldown N. », « Exhaust. », « Retain. » en fin)
-- restent dans le texte et sont retirés à l'affichage.
local _, ns = ...

local Combat = ns.Combat
local C = ns.Cards

local function card(id, t)
  t.id = id
  t.class = "priest"
  C[id] = t
end

-- Départ -------------------------------------------------------------------

card("smite", {
  level = 1, name = "Smite", cost = 1, type = "attack", school = "holy", rarity = "basic", path = "start",
  target = "enemy", effects = { { "damage", 8 } },
  text = "Deal 8.",
  up = { effects = { { "damage", 11 } }, text = "Deal 11." },
  up2 = { effects = { { "damage", 13 } }, text = "Deal 13." },
  up3 = { effects = { { "damage", 13, more = { { 4, "status:atonement" } } } },
    text = "Deal 13.\nAtonement: deal 4 more." },
})

card("inner_fire", {
  level = 1, name = "Inner Fire", cost = 1, type = "skill", school = "holy", rarity = "basic", path = "start",
  effects = { { "absorb", 6 } },
  text = "Gain 6 Absorb.",
  up = { effects = { { "absorb", 9 } }, text = "Gain 9 Absorb." },
  up2 = { effects = { { "absorb", 11 } }, text = "Gain 11 Absorb." },
  up3 = { effects = { { "absorb", 11 }, { "draw", 1, cond = "status:atonement" } },
    text = "Gain 11 Absorb.\nAtonement: draw 1." },
})

card("pw_shield", {
  level = 1, name = "PW: Shield", cost = 1, type = "skill", school = "holy", rarity = "basic", path = "start",
  cooldown = 2, effects = { { "absorb", 8 } },
  text = "Gain 8 Absorb.\nCooldown 2.",
  up = { effects = { { "absorb", 11 } }, text = "Gain 11 Absorb.\nCooldown 2." },
  up2 = { effects = { { "absorb", 13 } }, text = "Gain 13 Absorb.\nCooldown 2." },
  up3 = { effects = { { "absorb", 13 }, { "apply", "atonement", 1, self = true } },
    text = "Gain 13 Absorb.\nGain Atonement 1 ⌛\nCooldown 2." },
})

card("sw_pain", {
  level = 1, name = "SW: Pain", cost = 1, type = "skill", school = "shadow", rarity = "basic", path = "start",
  target = "enemy", effects = { { "apply", "pain", 5 }, { "res", 1 } },
  text = "+1 Insanity.\nApply DoT 5",
  up = { effects = { { "apply", "pain", 7 }, { "res", 1 } }, text = "+1 Insanity.\nApply DoT 7" },
  up2 = { effects = { { "apply", "pain", 9 }, { "res", 1 } }, text = "+1 Insanity.\nApply DoT 9" },
  up3 = { effects = { { "apply", "pain", 9 }, { "res", 2 } }, text = "+2 Insanity.\nApply DoT 9" },
})

-- Discipline ----------------------------------------------------------------

card("radiance", {
  level = 1, name = "PW: Radiance", cost = 1, type = "skill", school = "holy", rarity = "common", path = "discipline",
  effects = { { "apply", "atonement", 1, self = true }, { "absorb", 4 } },
  text = "Gain 4 Absorb.\nGain Atonement 1 ⌛",
  up = { effects = { { "apply", "atonement", 2, self = true }, { "absorb", 6 } },
    text = "Gain 6 Absorb.\nGain Atonement 2 ⌛" },
  up2 = { effects = { { "apply", "atonement", 3, self = true }, { "absorb", 6 } },
    text = "Gain 6 Absorb.\nGain Atonement 3 ⌛" },
  up3 = { effects = { { "apply", "atonement", 3, self = true }, { "absorb", 6 }, { "draw", 1 } },
    text = "Gain 6 Absorb.\nDraw 1.\nGain Atonement 3 ⌛" },
})

local function penanceHit(c, ctx, t)
  if (c.player.st.atonement or 0) > 0 then Combat.gainBlock(c, c.player, 2) end
end

-- Penance+3 : 3 Absorb par coup sous Atonement.
local function penanceHit3(c, ctx, t)
  if (c.player.st.atonement or 0) > 0 then Combat.gainBlock(c, c.player, 3) end
end

card("penance", {
  level = 1, name = "Penance", cost = 2, type = "attack", school = "holy", rarity = "uncommon", path = "discipline",
  target = "enemy", effects = { { "damage", 5, times = 3, onHit = penanceHit } },
  text = "Deal 5 three times.\nAtonement: +2 Absorb per hit.",
  up = { effects = { { "damage", 7, times = 3, onHit = penanceHit } },
    text = "Deal 7 three times.\nAtonement: +2 Absorb per hit." },
  up2 = { effects = { { "damage", 8, times = 3, onHit = penanceHit } },
    text = "Deal 8 three times.\nAtonement: +2 Absorb per hit." },
  up3 = { effects = { { "damage", 8, times = 3, onHit = penanceHit3 } },
    text = "Deal 8 three times.\nAtonement: +3 Absorb per hit." },
})

card("pain_suppression", {
  level = 1, name = "Pain Suppression", cost = 1, type = "skill", school = "holy", rarity = "rare", path = "discipline",
  cooldown = 5, effects = { { "apply", "halved", 1, self = true } },
  text = "Damage taken halved until next turn.\nCooldown 5.",
  up = { cooldown = 4, text = "Damage taken halved until next turn.\nCooldown 4." },
  up2 = { retain = true, text = "Damage taken halved until next turn.\nCooldown 4.\nRetain." },
  up3 = { effects = { { "apply", "halved", 1, self = true }, { "draw", 1 } },
    text = "Damage taken halved until next turn.\nDraw 1.\nCooldown 4.\nRetain." },
})

local function solaceMana(c, ctx)
  if (c.player.st.atonement or 0) > 0 then
    c.player.mana = c.player.mana + 1
    Combat.log(c, { t = "mana", n = 1, total = c.player.mana })
  end
end

card("solace", {
  level = 1, name = "PW: Solace", cost = 1, type = "attack", school = "holy", rarity = "common", path = "discipline",
  target = "enemy", effects = { { "fn", solaceMana }, { "damage", 4 }, { "apply", "atonement", 1, self = true } },
  text = "Deal 4.\nAtonement: +1 mana.\nGain Atonement 1 ⌛",
  up = { effects = { { "fn", solaceMana }, { "damage", 6 }, { "apply", "atonement", 1, self = true } },
    text = "Deal 6.\nAtonement: +1 mana.\nGain Atonement 1 ⌛" },
  up2 = { effects = { { "fn", solaceMana }, { "damage", 6 }, { "apply", "atonement", 2, self = true } },
    text = "Deal 6.\nAtonement: +1 mana.\nGain Atonement 2 ⌛" },
  up3 = { effects = { { "fn", solaceMana }, { "damage", 8 }, { "apply", "atonement", 2, self = true } },
    text = "Deal 8.\nAtonement: +1 mana.\nGain Atonement 2 ⌛" },
})

card("angelic_feather", {
  level = 1, name = "Angelic Feather", cost = 0, type = "skill", school = "holy", rarity = "common", path = "discipline",
  cooldown = 3, effects = { { "absorb", 2 }, { "draw", 1 } },
  text = "Gain 2 Absorb.\nDraw 1.\nCooldown 3.",
  up = { effects = { { "absorb", 4 }, { "draw", 1 } }, text = "Gain 4 Absorb.\nDraw 1.\nCooldown 3." },
  up2 = { effects = { { "absorb", 4 }, { "draw", 1 }, { "apply", "atonement", 1, self = true } },
    text = "Gain 4 Absorb.\nDraw 1.\nGain Atonement 1 ⌛\nCooldown 3." },
  up3 = { effects = { { "absorb", 5 }, { "draw", 1 }, { "apply", "atonement", 1, self = true } },
    text = "Gain 5 Absorb.\nDraw 1.\nGain Atonement 1 ⌛\nCooldown 3." },
})

card("luminous_barrier", {
  level = 4, name = "Luminous Barrier", cost = 2, type = "skill", school = "holy", rarity = "common", path = "discipline",
  cooldown = 2, effects = { { "absorb", 14 }, { "apply", "atonement", 1, self = true } },
  text = "Gain 14 Absorb.\nGain Atonement 1 ⌛\nCooldown 2.",
  up = { effects = { { "absorb", 18 }, { "apply", "atonement", 1, self = true } },
    text = "Gain 18 Absorb.\nGain Atonement 1 ⌛\nCooldown 2." },
  up2 = { effects = { { "absorb", 18 }, { "apply", "atonement", 2, self = true } },
    text = "Gain 18 Absorb.\nGain Atonement 2 ⌛\nCooldown 2." },
  up3 = { effects = { { "absorb", 18 }, { "draw", 1 }, { "apply", "atonement", 2, self = true } },
    text = "Gain 18 Absorb.\nDraw 1.\nGain Atonement 2 ⌛\nCooldown 2." },
})

card("schism", {
  level = 1, name = "Schism", cost = 1, type = "attack", school = "shadow", rarity = "uncommon", path = "discipline",
  target = "enemy",
  effects = { { "damage", 3 }, { "apply", "armor_broken", 2 }, { "apply", "atonement", 1, self = true } },
  text = "Deal 3.\nApply Sundered 2 ⌛\nGain Atonement 1 ⌛",
  up = { effects = { { "damage", 6 }, { "apply", "armor_broken", 3 }, { "apply", "atonement", 1, self = true } },
    text = "Deal 6.\nApply Sundered 3 ⌛\nGain Atonement 1 ⌛" },
  up2 = { effects = { { "damage", 8 }, { "apply", "armor_broken", 3 }, { "apply", "atonement", 1, self = true } },
    text = "Deal 8.\nApply Sundered 3 ⌛\nGain Atonement 1 ⌛" },
  up3 = { effects = { { "damage", 8 }, { "apply", "armor_broken", 3 }, { "apply", "atonement", 2, self = true } },
    text = "Deal 8.\nApply Sundered 3 ⌛\nGain Atonement 2 ⌛" },
})

card("shadow_mend", {
  level = 6, name = "Shadow Mend", cost = 1, type = "skill", school = "shadow", rarity = "common", path = "discipline",
  exhaust = true, effects = { { "heal", 12 }, { "apply", "pain", 2, self = true }, { "res", 1 } },
  text = "Heal 12.\n+1 Insanity.\nGain DoT 2\nExhaust.",
  up = { effects = { { "heal", 16 }, { "apply", "pain", 2, self = true }, { "res", 1 } },
    text = "Heal 16.\n+1 Insanity.\nGain DoT 2\nExhaust." },
  up2 = { effects = { { "heal", 16 }, { "apply", "pain", 2, self = true }, { "res", 2 } },
    text = "Heal 16.\n+2 Insanity.\nGain DoT 2\nExhaust." },
  up3 = { effects = { { "heal", 16 }, { "res", 2 } }, text = "Heal 16.\n+2 Insanity.\nExhaust." },
})

card("evangelism", {
  level = 2, name = "Evangelism", cost = 1, type = "skill", school = "holy", rarity = "uncommon", path = "discipline",
  exhaust = true, effects = { { "apply", "atonement", 2, self = true }, { "draw", 2 } },
  text = "Draw 2.\nGain Atonement 2 ⌛\nExhaust.",
  up = { cost = 0, text = "Draw 2.\nGain Atonement 2 ⌛\nExhaust." },
  up2 = { effects = { { "apply", "atonement", 3, self = true }, { "draw", 2 } },
    text = "Draw 2.\nGain Atonement 3 ⌛\nExhaust." },
  up3 = { retain = true, text = "Draw 2.\nGain Atonement 3 ⌛\nExhaust.\nRetain." },
})

local function raptureHooks(bonus)
  return {
    block = function(c, power, v) return v + bonus end,
  }
end

card("rapture", {
  level = 7, name = "Rapture", cost = 1, type = "power", school = "holy", rarity = "rare", path = "discipline",
  power = true, effects = {}, hooks = raptureHooks(2),
  text = "Power.\nEach Absorb gain: +2.",
  up = { hooks = raptureHooks(3), text = "Power.\nEach Absorb gain: +3." },
  up2 = { cost = 0, text = "Power.\nEach Absorb gain: +3." },
  up3 = { innate = true, text = "Power.\nEach Absorb gain: +3.\nInnate." },
})

-- Ombre -----------------------------------------------------------------------

-- Condition sur l'état de la cible, lue AVANT le coup (comme à l'origine).
local FLAY = { { "res", 2, cond = "status:pain" }, { "draw", 1, cond = "status:pain" } }
local FLAY3 = { "res", 3, cond = "status:pain" } -- Mind Flay+3 : +3 Insanity

card("mind_flay", {
  level = 1, name = "Mind Flay", cost = 1, type = "attack", school = "shadow", rarity = "common", path = "shadow",
  target = "enemy", effects = { FLAY[1], FLAY[2], { "damage", 8 } },
  text = "Deal 8.\nDoT: +2 Insanity, draw 1.",
  up = { effects = { FLAY[1], FLAY[2], { "damage", 11 } }, text = "Deal 11.\nDoT: +2 Insanity, draw 1." },
  up2 = { effects = { FLAY[1], FLAY[2], { "damage", 13 } }, text = "Deal 13.\nDoT: +2 Insanity, draw 1." },
  up3 = { effects = { FLAY3, FLAY[2], { "damage", 13 } }, text = "Deal 13.\nDoT: +3 Insanity, draw 1." },
})

card("mind_blast", {
  level = 1, name = "Mind Blast", cost = 1, type = "attack", school = "shadow", rarity = "common", path = "shadow",
  target = "enemy", cooldown = 1, effects = { { "damage", 10 }, { "res", 2 } },
  text = "Deal 10.\n+2 Insanity.\nCooldown 1.",
  up = { effects = { { "damage", 13 }, { "res", 2 } }, text = "Deal 13.\n+2 Insanity.\nCooldown 1." },
  up2 = { effects = { { "damage", 13 }, { "res", 3 } }, text = "Deal 13.\n+3 Insanity.\nCooldown 1." },
  up3 = { effects = { { "damage", 16 }, { "res", 3 } }, text = "Deal 16.\n+3 Insanity.\nCooldown 1." },
})

-- DoT posé directement (Combat.applyStatus) : le crochet « apply » de Forme d'ombre ne s'y ajoute pas.
-- plagueBase (palier 3) : DoT fixe en plus, seulement si le Surge a dépensé quelque chose.
local function plague(c, ctx)
  local n = ctx.surge or 0
  if n > 0 and ctx.target and not ctx.target.dead then
    Combat.applyStatus(c, ctx.target, "pain", (ctx.def.plagueBase or 0) + (ctx.def.plagueMult or 2) * n)
  end
end

card("devouring_plague", {
  level = 1, name = "Devouring Plague", cost = 0, type = "skill", school = "shadow", rarity = "uncommon", path = "shadow",
  target = "enemy", plagueMult = 2, minRes = 1, effects = { { "surge" }, { "fn", plague } },
  text = "Surge: apply DoT 2 per Insanity.",
  up = { plagueMult = 3, text = "Surge: apply DoT 3 per Insanity." },
  up2 = { retain = true, text = "Surge: apply DoT 3 per Insanity.\nRetain." },
  up3 = { plagueBase = 4, text = "Surge: apply DoT 4 + 3 per Insanity.\nRetain." },
})

-- Forme d'ombre : l'interdiction des cartes sacrées (version d'origine), puis un surcoût
-- d'1 mana, rendaient la carte injouable avec un deck de départ presque tout sacré
-- (voir docs/equilibrage.md). Elle ne fait plus que renforcer l'ombre.
local function shadowformHooks(bonus)
  return {
    damage = function(c, power, v, dst, cardDef)
      if cardDef and cardDef.school == "shadow" then return v + bonus end
      return v
    end,
    apply = function(c, power, n, id, target, cardDef)
      if id == "pain" and cardDef and cardDef.school == "shadow" then return n + bonus end
      return n
    end,
  }
end

card("shadowform", {
  level = 1, name = "Shadowform", cost = 1, type = "power", school = "shadow", rarity = "rare", path = "shadow",
  power = true, effects = { { "res", 2 } }, hooks = shadowformHooks(3),
  text = "Power.\n+2 Insanity.\nShadow: damage and DoT +3.",
  up = { hooks = shadowformHooks(4),
    text = "Power.\n+2 Insanity.\nShadow: damage and DoT +4." },
  up2 = { effects = { { "res", 3 } }, text = "Power.\n+3 Insanity.\nShadow: damage and DoT +4." },
  up3 = { cost = 0, text = "Power.\n+3 Insanity.\nShadow: damage and DoT +4." },
})

card("silence", {
  level = 1, name = "Silence", cost = 0, type = "skill", school = "shadow", rarity = "uncommon", path = "shadow",
  target = "enemy", cooldown = 2, effects = { { "interrupt" }, { "draw", 1 } },
  text = "Interrupt the target's cast.\nDraw 1.\nCooldown 2.",
  up = { cooldown = 1, text = "Interrupt the target's cast.\nDraw 1.\nCooldown 1." },
  up2 = { retain = true, text = "Interrupt the target's cast.\nDraw 1.\nCooldown 1.\nRetain." },
  up3 = { effects = { { "interrupt" }, { "draw", 1 }, { "res", 1 } },
    text = "Interrupt the target's cast.\nDraw 1.\n+1 Insanity.\nCooldown 1.\nRetain." },
})

card("vampiric_touch", {
  level = 1, name = "Vampiric Touch", cost = 1, type = "skill", school = "shadow", rarity = "common", path = "shadow",
  target = "enemy", effects = { { "apply", "pain", 3 }, { "apply", "regen", 1, self = true }, { "res", 1 } },
  text = "+1 Insanity.\nApply DoT 3\nGain Regen 1",
  up = { effects = { { "apply", "pain", 5 }, { "apply", "regen", 2, self = true }, { "res", 1 } },
    text = "+1 Insanity.\nApply DoT 5\nGain Regen 2" },
  up2 = { effects = { { "apply", "pain", 5 }, { "apply", "regen", 2, self = true }, { "res", 2 } },
    text = "+2 Insanity.\nApply DoT 5\nGain Regen 2" },
  up3 = { effects = { { "apply", "pain", 7 }, { "apply", "regen", 2, self = true }, { "res", 2 } },
    text = "+2 Insanity.\nApply DoT 7\nGain Regen 2" },
})

card("mind_sear", {
  level = 2, name = "Mind Sear", cost = 1, type = "skill", school = "shadow", rarity = "common", path = "shadow",
  effects = { { "apply", "pain", 5, all = true }, { "res", 1 } },
  text = "+1 Insanity.\nApply DoT 5 to all",
  up = { effects = { { "apply", "pain", 7, all = true }, { "res", 1 } }, text = "+1 Insanity.\nApply DoT 7 to all" },
  up2 = { effects = { { "apply", "pain", 9, all = true }, { "res", 1 } }, text = "+1 Insanity.\nApply DoT 9 to all" },
  up3 = { effects = { { "apply", "pain", 9, all = true }, { "res", 2 } }, text = "+2 Insanity.\nApply DoT 9 to all" },
})

card("sw_death", {
  level = 4, name = "SW: Death", cost = 1, type = "attack", school = "shadow", rarity = "uncommon", path = "shadow",
  target = "enemy", effects = { { "damage", 7, more = { { 7, "execute" } } }, { "res", 1 } },
  text = "Deal 7.\nExecute: deal 14.\n+1 Insanity.",
  up = { effects = { { "damage", 9, more = { { 9, "execute" } } }, { "res", 1 } },
    text = "Deal 9.\nExecute: deal 18.\n+1 Insanity." },
  up2 = { effects = { { "damage", 10, more = { { 10, "execute" } } }, { "res", 1 } },
    text = "Deal 10.\nExecute: deal 20.\n+1 Insanity." },
  up3 = { effects = { { "damage", 10, more = { { 10, "execute" } } }, { "res", 2 } },
    text = "Deal 10.\nExecute: deal 20.\n+2 Insanity." },
})

card("psychic_scream", {
  level = 6, name = "Psychic Scream", cost = 1, type = "skill", school = "shadow", rarity = "uncommon", path = "shadow",
  cooldown = 3, effects = { { "apply", "demoralized", 2, all = true }, { "res", 1 } },
  text = "+1 Insanity.\nApply Demoralized 2 ⌛ to all\nCooldown 3.",
  up = { cost = 0, text = "+1 Insanity.\nApply Demoralized 2 ⌛ to all\nCooldown 3." },
  up2 = { effects = { { "apply", "demoralized", 3, all = true }, { "res", 1 } },
    text = "+1 Insanity.\nApply Demoralized 3 ⌛ to all\nCooldown 3." },
  up3 = { effects = { { "apply", "demoralized", 3, all = true }, { "res", 2 } },
    text = "+2 Insanity.\nApply Demoralized 3 ⌛ to all\nCooldown 3." },
})

card("void_eruption", {
  level = 7, name = "Void Eruption", cost = 1, type = "attack", school = "shadow", rarity = "rare", path = "shadow",
  target = "enemy", minRes = 1, effects = { { "surge" }, { "damage", 6, per = { 5, "surge" } } },
  text = "Surge: deal 6 + 5 per Insanity.",
  up = { effects = { { "surge" }, { "damage", 6, per = { 6, "surge" } } }, text = "Surge: deal 6 + 6 per Insanity." },
  up2 = { effects = { { "surge" }, { "damage", 9, per = { 6, "surge" } } }, text = "Surge: deal 9 + 6 per Insanity." },
  up3 = { retain = true, text = "Surge: deal 9 + 6 per Insanity.\nRetain." },
})

-- Sacré -----------------------------------------------------------------------
-- Les incantations frappent fort : elles paient le risque d'être interrompues.

card("holy_fire", {
  level = 1, name = "Holy Fire", cost = 2, type = "attack", school = "holy", rarity = "common", path = "holy",
  target = "enemy", cast = true, effects = { { "damage", 24 }, { "apply", "pain", 3 } },
  text = "Cast.\nDeal 24.\nApply DoT 3",
  up = { effects = { { "damage", 31 }, { "apply", "pain", 4 } }, text = "Cast.\nDeal 31.\nApply DoT 4" },
  up2 = { effects = { { "damage", 36 }, { "apply", "pain", 4 } }, text = "Cast.\nDeal 36.\nApply DoT 4" },
  up3 = { effects = { { "damage", 36 }, { "apply", "pain", 6 } }, text = "Cast.\nDeal 36.\nApply DoT 6" },
})

card("holy_nova", {
  level = 1, name = "Holy Nova", cost = 1, type = "attack", school = "holy", rarity = "common", path = "holy",
  effects = { { "damage", 3, all = true }, { "apply", "regen", 2, self = true } },
  text = "Deal 3 to all.\nGain Regen 2",
  up = { effects = { { "damage", 5, all = true }, { "apply", "regen", 3, self = true } },
    text = "Deal 5 to all.\nGain Regen 3" },
  up2 = { effects = { { "damage", 7, all = true }, { "apply", "regen", 3, self = true } },
    text = "Deal 7 to all.\nGain Regen 3" },
  up3 = { effects = { { "damage", 7, all = true }, { "draw", 1 }, { "apply", "regen", 3, self = true } },
    text = "Deal 7 to all.\nDraw 1.\nGain Regen 3" },
})

card("chastise", {
  level = 1, name = "Holy Word: Chastise", cost = 1, type = "attack", school = "holy", rarity = "uncommon", path = "holy",
  target = "enemy", cooldown = 3, effects = { { "damage", 7 }, { "apply", "stunned", 1 } },
  text = "Deal 7.\nApply Stunned 1 ⌛\nCooldown 3.",
  up = { cooldown = 2, effects = { { "damage", 10 }, { "apply", "stunned", 1 } }, text = "Deal 10.\nApply Stunned 1 ⌛\nCooldown 2." },
  up2 = { effects = { { "damage", 13 }, { "apply", "stunned", 1 } }, text = "Deal 13.\nApply Stunned 1 ⌛\nCooldown 2." },
  up3 = { retain = true, text = "Deal 13.\nApply Stunned 1 ⌛\nCooldown 2.\nRetain." },
})

card("greater_heal", {
  level = 1, name = "Greater Heal", cost = 1, type = "skill", school = "holy", rarity = "uncommon", path = "holy",
  cast = true, exhaust = true, effects = { { "heal", 10 } },
  text = "Cast.\nHeal 10.\nExhaust.",
  up = { effects = { { "heal", 13 } }, text = "Cast.\nHeal 13.\nExhaust." },
  up2 = { cost = 0, text = "Cast.\nHeal 13.\nExhaust." },
  up3 = { effects = { { "heal", 15 } }, text = "Cast.\nHeal 15.\nExhaust." },
})

-- Spirit of Redemption : draw = cartes piochées au Last Breath (palier 3 : 2).
local function spiritHooks(draw)
  return {
    preventDeath = function(c, power)
      local f = c.player.flags
      if f.redeemed then return false end
      f.redeemed = true
      f.freeTurn = true
      c.player.hp = 1
      Combat.applyStatus(c, c.player, "regen", 6)
      if draw > 0 then Combat.drawCards(c, draw) end
      return true
    end,
  }
end

card("spirit_of_redemption", {
  level = 1, name = "Spirit of Redemption", cost = 1, type = "power", school = "holy", rarity = "rare", path = "holy",
  power = true, effects = {},
  hooks = spiritHooks(0),
  text = "Power.\nLast Breath: stay at 1 HP, Regen 6, cards cost 0 next turn.",
  up = { cost = 0,
    text = "Power.\nLast Breath: stay at 1 HP, Regen 6, cards cost 0 next turn." },
  up2 = { innate = true, text = "Power.\nLast Breath: stay at 1 HP, Regen 6, cards cost 0 next turn.\nInnate." },
  up3 = { hooks = spiritHooks(2),
    text = "Power.\nLast Breath: stay at 1 HP, Regen 6, cards cost 0 next turn, draw 2.\nInnate." },
})

card("renew", {
  level = 1, name = "Renew", cost = 1, type = "skill", school = "holy", rarity = "common", path = "holy",
  exhaust = true, effects = { { "apply", "regen", 3, self = true } },
  text = "Gain Regen 3\nExhaust.",
  up = { effects = { { "apply", "regen", 5, self = true } }, text = "Gain Regen 5\nExhaust." },
  up2 = { cost = 0, text = "Gain Regen 5\nExhaust." },
  up3 = { innate = true, text = "Gain Regen 5\nExhaust.\nInnate." },
})

card("halo", {
  level = 4, name = "Halo", cost = 2, type = "attack", school = "holy", rarity = "uncommon", path = "holy",
  cast = true, effects = { { "damage", 22, all = true }, { "apply", "regen", 3, self = true } },
  text = "Cast.\nDeal 22 to all.\nGain Regen 3",
  up = { effects = { { "damage", 26, all = true }, { "apply", "regen", 4, self = true } },
    text = "Cast.\nDeal 26 to all.\nGain Regen 4" },
  up2 = { effects = { { "damage", 29, all = true }, { "apply", "regen", 4, self = true } },
    text = "Cast.\nDeal 29 to all.\nGain Regen 4" },
  up3 = { effects = { { "damage", 29, all = true }, { "apply", "armor_broken", 2, all = true },
    { "apply", "regen", 4, self = true } },
    text = "Cast.\nDeal 29 to all.\nApply Sundered 2 ⌛ to all\nGain Regen 4" },
})

card("flash_heal", {
  level = 2, name = "Flash Heal", cost = 1, type = "skill", school = "holy", rarity = "common", path = "holy",
  exhaust = true, effects = { { "heal", 7 }, { "draw", 1 } },
  text = "Heal 7.\nDraw 1.\nExhaust.",
  up = { effects = { { "heal", 10 }, { "draw", 1 } }, text = "Heal 10.\nDraw 1.\nExhaust." },
  up2 = { effects = { { "heal", 10 }, { "draw", 2 } }, text = "Heal 10.\nDraw 2.\nExhaust." },
  up3 = { effects = { { "heal", 12 }, { "draw", 2 } }, text = "Heal 12.\nDraw 2.\nExhaust." },
})

card("empyreal_blaze", {
  level = 6, name = "Empyreal Blaze", cost = 2, type = "attack", school = "holy", rarity = "uncommon", path = "holy",
  target = "enemy", cast = true, effects = { { "damage", 36 }, { "apply", "armor_broken", 2 } },
  text = "Cast.\nDeal 36.\nApply Sundered 2 ⌛",
  up = { effects = { { "damage", 44 }, { "apply", "armor_broken", 2 } }, text = "Cast.\nDeal 44.\nApply Sundered 2 ⌛" },
  up2 = { effects = { { "damage", 49 }, { "apply", "armor_broken", 2 } }, text = "Cast.\nDeal 49.\nApply Sundered 2 ⌛" },
  up3 = { effects = { { "damage", 49 }, { "apply", "armor_broken", 3 } }, text = "Cast.\nDeal 49.\nApply Sundered 3 ⌛" },
})

-- Apothéose : une pioche en plus ne valait rien (3 mana pour 5 cartes à 1 mana : la main
-- déborde déjà) ; elle donne du mana.
local apotheosisHooks = {
  cost = function(c, power, v, cardDef)
    if cardDef.cast then return v - 1 end
    return v
  end,
  maxMana = function(c, power, v) return v + 1 end,
}

card("apotheosis", {
  level = 7, name = "Apotheosis", cost = 2, type = "power", school = "holy", rarity = "rare", path = "holy",
  power = true, effects = {}, hooks = apotheosisHooks,
  text = "Power.\n+1 mana per turn.\nCast cards: cost −1.",
  up = { cost = 1, text = "Power.\n+1 mana per turn.\nCast cards: cost −1." },
  up2 = { effects = { { "draw", 1 } }, text = "Power.\nDraw 1.\n+1 mana per turn.\nCast cards: cost −1." },
  up3 = { innate = true, text = "Power.\nDraw 1.\n+1 mana per turn.\nCast cards: cost −1.\nInnate." },
})

-- Cartes épiques (une par zone, docs/zones/cartes-de-zone.md, « Priest ») ------------------------------
-- Règles en jeu dès le début de chaque combat : ni piochées, ni jouées, sans coût. Leurs crochets
-- (deckHooks) et leurs règles sont dans Core/Classes/priest.lua ; le texte dit le déclencheur et un mot de
-- règle (deux lignes au plus), l'à-côté du mot la règle complète (L.rule, déclarés au même endroit).

local function epic(id, t)
  -- cost = 0 : convention commune (jamais payé ni affiché, Sim/tests.lua exige un coût)
  t.type, t.rarity, t.epic, t.power, t.effects, t.cost = "power", "epic", true, true, {}, 0
  card(id, t)
end

epic("prayer_of_mending", {
  name = "Prayer of Mending", school = "holy", path = "holy", zone = "westfall",
  text = "Epic.\nEach heal: Divine Star +2.",
  up = { text = "Epic.\nEach heal: Divine Star +3." },
  up2 = { text = "Epic.\nEach heal: Divine Star +4." },
  up3 = { text = "Epic.\nEach heal: Divine Star +5." },
})

epic("misery", {
  name = "Misery", school = "shadow", path = "shadow", zone = "duskwood",
  text = "Epic.\nDoT applied: Contagion +2.",
  up = { text = "Epic.\nDoT applied: Contagion +3." },
  up2 = { text = "Epic.\nDoT applied: Contagion +4." },
  up3 = { text = "Epic.\nDoT applied: Contagion +5." },
})

epic("echo_of_light", {
  name = "Echo of Light", school = "holy", path = "holy", zone = "wetlands",
  text = "Epic.\nEach Regen heal: Sanctify.",
  up = { text = "Epic.\nEach Regen heal: Sanctify +2." },
  up2 = { text = "Epic.\nEach Regen heal: Sanctify +3." },
  up3 = { text = "Epic.\nEach Regen heal: Sanctify +4." },
})

epic("shadow_covenant", {
  name = "Shadow Covenant", school = "shadow", path = "discipline", zone = "stranglethorn",
  text = "Epic.\nShadow: 1st free, then Masochism 1.",
  up = { text = "Epic.\nShadow: 2 free, then Masochism 1." },
  up2 = { text = "Epic.\nShadow: 3 free, then Masochism 1." },
  up3 = { text = "Epic.\nShadow: 4 free, then Masochism 1." },
})

epic("reflective_shield", {
  name = "Reflective Shield", school = "holy", path = "discipline", zone = "swamp",
  text = "Epic.\nWhen hit: Reflect a third.",
  up = { text = "Epic.\nWhen hit: Reflect half." },
  up2 = { text = "Epic.\nWhen hit: Reflect three fifths." },
  up3 = { text = "Epic.\nWhen hit: Reflect two thirds." },
})

epic("voidform", {
  name = "Voidform", school = "shadow", path = "shadow", zone = "steppes",
  text = "Epic.\nShadow hits: Madness 1.",
  up = { text = "Epic.\nShadow hits: Madness 2." },
  up2 = { text = "Epic.\nShadow hits: +2, Madness 2." },
  up3 = { text = "Epic.\nShadow hits: +4, Madness 2." },
})

epic("inner_focus", {
  name = "Inner Focus", school = "holy", path = "discipline", zone = "blackrock",
  text = "Epic.\n1st card each turn: Empower 50%.",
  up = { text = "Epic.\n1st card each turn: Empower 100%." },
  up2 = { text = "Epic.\n1st card each turn: Empower 125%." },
  up3 = { text = "Epic.\n1st card each turn: Empower 150%." },
})

-- Bibelots du Prêtre (class = "priest" : tirés seulement pour lui) --------------------------------
-- docs/classes/priest-progression.md, § 2 : un bibelot par moteur (Atonement, Insanity, Regen, Cast).
-- level = niveau de classe qui les débloque (dans la réserve de la classe ; la Ligue ne compte pas).

local R = ns.Relics
local function relic(id, t)
  t.id = id
  t.class = "priest"
  t.hooks = t.hooks or {}
  R[id] = t
end

-- Bibelot de départ : amorce l'Atonement dès le premier tour (posé au début du combat, il couvre le
-- premier tour et le suivant).
relic("sacred_candle", {
  level = 1, name = "Sacred Candle", rarity = "common", noPool = true,
  text = "At the start of each combat, gain Atonement 1 ⌛.",
  hooks = {
    onCombatStart = function(c) Combat.applyStatus(c, c.player, "atonement", 1) end,
  },
})

relic("mindtap_talisman", {
  level = 1, name = "Mindtap Talisman", rarity = "common",
  text = "At the start of each combat, +2 Insanity.",
  hooks = {
    onCombatStart = function(c) Combat.gainRes(c, 2, "relic") end,
  },
})

-- Crochet applySelf : état posé sur le héros (Renew, Holy Nova…), toutes sources.
relic("benediction", {
  level = 3, name = "Benediction", rarity = "uncommon",
  text = "Each Regen gained is 1 higher.",
  hooks = {
    applySelf = function(c, src, v, id)
      if id == "regen" then return v + 1 end
      return v
    end,
  },
})

relic("robes_of_prophecy", {
  level = 5, name = "Robes of Prophecy", rarity = "uncommon",
  text = "While under Atonement, each Absorb gain is 2 higher.",
  hooks = {
    block = function(c, src, v)
      if (c.player.st.atonement or 0) > 0 then return v + 2 end
      return v
    end,
  },
})

-- Crochet surge : montant compté par les effets « … per Insanity » d'un Surge qui a dépensé quelque
-- chose (la ressource dépensée ne change pas).
relic("anathema", {
  level = 7, name = "Anathema", rarity = "rare",
  text = "Surge cards count 2 more Insanity.",
  hooks = {
    surge = function(c, src, v) return v + 2 end,
  },
})

relic("truefaith_vestments", {
  level = 7, name = "Truefaith Vestments", rarity = "rare",
  text = "When a Cast card resolves, gain 4 Absorb.",
  hooks = {
    onCastResolved = function(c) Combat.gainBlock(c, c.player, 4) end,
  },
})

-- Classe ------------------------------------------------------------------------

-- Conseils d'épique modérés (19/11/2026) : la note de la classe (bot.rating), plus un petit bonus pour les cartes
-- que l'épique sert ; les autres gardent leur note. Les anciennes notes absolues (soins à 8, Absorb et contrôle
-- baissés) faisaient perdre 4 à 11 points dans les zones 4 à 7 au bot human (docs/equilibrage.md, « Épiques :
-- mesure une par une »).
local function lift(bonus)
  return function(exp, id)
    local b = bonus[id]
    if b then return (ns.Classes.priest.bot.rating[id] or 5) + b end
  end
end

-- Définition de classe (contrat : docs/classes.md).
ns.Classes.priest = {
  id = "priest", name = "Priest", order = 1, hp = 42, legacyHp = 36,
  -- Insanity : sans plafond, gardée d'un tour à l'autre (GDD, décision du 11/11/2026)
  resource = { id = "insanity", cap = nil, keep = true },
  deck = {
    "smite", "smite", "smite", "smite",
    "inner_fire", "inner_fire", "inner_fire", "inner_fire",
    "pw_shield", "sw_pain",
  },
  startRelic = "sacred_candle",
  paths = { { id = "discipline", name = "Discipline" }, { id = "shadow", name = "Shadow" }, { id = "holy", name = "Holy" } },
  survival = "heal",
  -- Conseils aux bots de simulation (Sim/) : valeur d'un point de ressource (unités de Bots.W, 10 = 1 PV),
  -- note des cartes pour les choix (≈ 5 + écart de victoires / 2, balayages sweep=cards), valeur des
  -- cartes de départ pour l'amélioration (upgrade) et pour le retrait (remove ; les autres : note + 2).
  bot = {
    resValue = 1.5,
    rating = {
      angelic_feather = 9, solace = 9, psychic_scream = 8, mind_blast = 7.5, mind_sear = 7.5,
      pain_suppression = 7.5, silence = 7.5, chastise = 7, greater_heal = 7, rapture = 7, flash_heal = 6.5,
      luminous_barrier = 6.5, schism = 6.5, shadow_mend = 6, spirit_of_redemption = 6, apotheosis = 5.5,
      devouring_plague = 5.5, mind_flay = 5.5, penance = 5.5, radiance = 5.5, vampiric_touch = 5.5,
      empyreal_blaze = 5, shadowform = 5, sw_death = 5, void_eruption = 5, evangelism = 4.5, halo = 4.5,
      holy_fire = 4, holy_nova = 4, renew = 3.5,
    },
    upgrade = { smite = 2.5, inner_fire = 2, pw_shield = 1.5, sw_pain = 1.5 },
    upgradeRun = { smite = 2.5, inner_fire = 2 }, -- ancien coureur (Sim/run.lua)
    remove = { inner_fire = 1, smite = 1.5 },
    -- Cartes épiques : chaque épique pilote le build (docs/zones/cartes-de-zone.md, « Deck piloté ») ; tant
    -- qu'elle est dans le deck, ces notes priment sur celles de la classe (byEpic, Sim/expedition.lua) : cartes
    -- centrales, mauvaises, à retirer d'abord (remove : plus bas = retirée d'abord), améliorations du feu
    -- de camp (upgrade, l'épique comprise).
    byEpic = {
      prayer_of_mending = {
        rating = lift({ renew = 2, flash_heal = 1, greater_heal = 1, shadow_mend = 1, holy_nova = 1, halo = 1,
          solace = 0.5 }),
        upgrade = { renew = 10, prayer_of_mending = 9.5, smite = 2, inner_fire = 0.5 },
        remove = { inner_fire = 0.5, smite = 1.5 },
      },
      misery = {
        rating = lift({ vampiric_touch = 1.5, devouring_plague = 1.5, mind_flay = 1, shadowform = 1,
          void_eruption = 0.5 }),
        upgrade = { sw_pain = 9.5, misery = 9, smite = 1.5 },
        remove = { smite = 1, inner_fire = 1.5 },
      },
      echo_of_light = {
        rating = lift({ renew = 2, holy_nova = 1.5, halo = 1.5 }),
        upgrade = { renew = 10, holy_nova = 9.5, echo_of_light = 9, inner_fire = 3, pw_shield = 2.5 },
        remove = { smite = 0.5, inner_fire = 3 },
      },
      shadow_covenant = {
        rating = lift({ mind_blast = 1, mind_flay = 1, schism = 1, sw_death = 1, mind_sear = 0.5,
          vampiric_touch = 0.5, psychic_scream = 0.5 }),

        upgrade = { mind_blast = 9.5, solace = 9.5, shadow_covenant = 9, sw_pain = 3 },
        remove = { smite = 0.5, inner_fire = 1.5 },
      },
      reflective_shield = {
        rating = { luminous_barrier = 8, radiance = 7, penance = 7, rapture = 7.5,
          renew = 3, flash_heal = 3.5, greater_heal = 4, holy_nova = 3.5, evangelism = 6 },
        upgrade = { inner_fire = 8, pw_shield = 7, reflective_shield = 9, smite = 1 },
        remove = { smite = 0.5, inner_fire = 4 },
      },
      voidform = {
        rating = { mind_blast = 9, mind_flay = 8.5, vampiric_touch = 7, shadowform = 9, schism = 7, sw_death = 8.5,
          psychic_scream = 8, mind_sear = 7, devouring_plague = 0, void_eruption = 0, holy_fire = 3.5,
          empyreal_blaze = 3.5, halo = 3.5 },
        upgrade = { mind_blast = 9.5, voidform = 9, sw_pain = 3, smite = 1 },
        remove = { devouring_plague = 0.2, void_eruption = 0.2, smite = 1, inner_fire = 1.5 },
      },
      inner_focus = {
        rating = { holy_fire = 8.5, empyreal_blaze = 8.5, halo = 8.5, penance = 7.5, luminous_barrier = 7.5,
          greater_heal = 7, apotheosis = 8, mind_blast = 7 },
        upgrade = { holy_fire = 9, empyreal_blaze = 9, inner_focus = 9.5, halo = 8.5 },
        remove = { smite = 1, inner_fire = 1.5 },
      },
    },
  },
}

-- Note d'une épique pour le bot (Sim/expedition.lua, prise et remplacement) : 7, plus un peu par carte
-- centrale de son build déjà dans le deck (note ≥ 7,5) : l'épique du deck construit vaut plus, un
-- remplacement n'arrive que si le deck a déjà pris la forme d'une autre.
ns.Classes.priest.bot.epic = function(exp, id)
  local eb = ns.Classes.priest.bot.byEpic[id]
  if not eb then return nil end
  local n = 0
  for _, cd in ipairs(exp.deck) do
    local r
    if type(eb.rating) == "function" then r = eb.rating(exp, cd.id) else r = eb.rating[cd.id] end
    if r and r >= 7.5 then n = n + 1 end
  end
  return 7 + math.min(1.5, 0.25 * n)
end
