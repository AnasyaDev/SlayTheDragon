-- Cartes et bibelots du Warlock (fiche : docs/classes/warlock.md ; décisions : § 13).
-- Mêmes champs que Data/Druid.lua, plus :
--   classSpell = true : Siphon Life, le sort de classe (ns.Classes.warlock.classSpell, Combat.castSpell) : une
--     fiche de carte hors du deck, jamais en main ni dans une pile, jamais proposée (rarity basic, noReward) ;
--   demon = true (plaque « Demon ») : Power à emplacement unique (slot = "demon", replacedTo = "exhaust"), action
--     de fin de tour demonAct (clé de Warlock.DEMONS) et nombre demonN du palier (Core/Classes/warlock.lua).
-- « Pay N HP. » = champ payHp (Soul Shards : Core/Classes/warlock.lua) ; « Apply DoT N » d'une carte jouée gagne
-- +1 par Soul Shard à la pose. Voies : Affliction (DoT sur tous), Demonology (démons, Soul Shards gardés),
-- Destruction (un DoT profond, des coups qui le lisent).
--
-- level = niveau de classe qui débloque la carte (fiche, § 9 Progression, 1 à 7 ; Core/Meta.lua).
local _, ns = ...

local Combat = ns.Combat
local C = ns.Cards

local function card(id, t)
  t.id = id
  t.class = "warlock"
  C[id] = t
end

-- Démon : Power à emplacement unique, action de fin de tour (Warlock.demonHooks lit demonAct / demonN).
local function demon(id, t)
  t.type, t.power, t.demon, t.slot, t.replacedTo = "power", true, true, "demon", "exhaust"
  t.effects = t.effects or {}
  t.hooks = { onTurnEnd = function(c, power) ns.Warlock.demonEffect(c, power) end }
  card(id, t)
end

-- Sort de classe ------------------------------------------------------------------------------------------

-- Siphon Life (§ 1.3) : hors du deck, lancée depuis son emplacement, rejouable tant qu'il reste mana et Soul
-- Shards ; pas d'amélioration au feu de camp (Soul Siphon : SIPHON_PER_SHARD 6).
card("siphon_life", {
  level = 1, name = "Siphon Life", siphon = true, cost = 1, type = "skill", school = "shadow", rarity = "basic", path = "start",
  classSpell = true, noReward = true, minRes = 1,
  effects = { { "surge" }, { "siphon" } },
  text = "Surge: heal equal to the DoT on all enemies, up to 5 per Soul Shard.",
})

-- Départ ----------------------------------------------------------------------------------------------------

card("shadow_bolt", {
  level = 1, name = "Shadow Bolt", cost = 1, type = "attack", school = "shadow", rarity = "basic", path = "start",
  target = "enemy", effects = { { "damage", 6 } },
  text = "Deal 6.",
  up = { effects = { { "damage", 9 } }, text = "Deal 9." },
  up2 = { effects = { { "damage", 11 } }, text = "Deal 11." },
  up3 = { effects = { { "damage", 13 } }, text = "Deal 13." },
})

card("demon_skin", {
  level = 1, name = "Demon Skin", cost = 1, type = "skill", school = "shadow", rarity = "basic", path = "start",
  effects = { { "absorb", 5 } },
  text = "Gain 5 Absorb.",
  up = { effects = { { "absorb", 8 } }, text = "Gain 8 Absorb." },
  up2 = { effects = { { "absorb", 10 } }, text = "Gain 10 Absorb." },
  up3 = { retain = true, text = "Gain 10 Absorb.\nRetain." },
})

card("corruption", {
  level = 1, name = "Corruption", cost = 0, type = "skill", school = "shadow", rarity = "basic", path = "start",
  target = "enemy", payHp = 3, effects = { { "apply", "pain", 3 } },
  text = "Pay 3 HP.\nApply DoT 3",
  up = { effects = { { "apply", "pain", 5 } }, text = "Pay 3 HP.\nApply DoT 5" },
  up2 = { effects = { { "apply", "pain", 6 } }, text = "Pay 3 HP.\nApply DoT 6" },
  up3 = { effects = { { "apply", "pain", 7 } }, text = "Pay 3 HP.\nApply DoT 7" },
})

card("malefic_grasp", {
  level = 1, name = "Malefic Grasp", cost = 1, type = "skill", school = "shadow", rarity = "basic", path = "start",
  target = "enemy", minRes = 1, effects = { { "surge" }, { "apply", "malefic", 2, cond = "surge" } },
  text = "Surge: apply Malefic 2 ⌛",
  up = { cost = 0, text = "Surge: apply Malefic 2 ⌛" },
  up2 = { retain = true, text = "Surge: apply Malefic 2 ⌛\nRetain." },
  up3 = { effects = { { "surge" }, { "apply", "malefic", 3, cond = "surge" } }, text = "Surge: apply Malefic 3 ⌛\nRetain." },
})

-- Affliction : le DoT sur tous, encaissé avant la première mort ---------------------------------------------

card("seed_of_corruption", {
  level = 1, name = "Seed of Corruption", cost = 1, type = "skill", school = "shadow", rarity = "common",
  path = "affliction", payHp = 3, effects = { { "apply", "pain", 2, all = true } },
  text = "Pay 3 HP.\nApply DoT 2 to all",
  up = { effects = { { "apply", "pain", 3, all = true } }, text = "Pay 3 HP.\nApply DoT 3 to all" },
  up2 = { retain = true, text = "Pay 3 HP.\nApply DoT 3 to all\nRetain." },
  up3 = { effects = { { "apply", "pain", 4, all = true } }, text = "Pay 3 HP.\nApply DoT 4 to all\nRetain." },
})

card("unstable_affliction", {
  level = 1, name = "Unstable Affliction", cost = 1, type = "skill", school = "shadow", rarity = "common",
  path = "affliction", target = "enemy", payHp = 3, effects = { { "apply", "pain", 6 } },
  text = "Pay 3 HP.\nApply DoT 6",
  up = { effects = { { "apply", "pain", 9 } }, text = "Pay 3 HP.\nApply DoT 9" },
  up2 = { effects = { { "apply", "pain", 11 } }, text = "Pay 3 HP.\nApply DoT 11" },
  up3 = { effects = { { "apply", "pain", 13 } }, text = "Pay 3 HP.\nApply DoT 13" },
})

card("curse_of_exhaustion", {
  level = 1, name = "Curse of Exhaustion", cost = 1, type = "skill", school = "shadow", rarity = "common",
  path = "affliction", target = "enemy", effects = { { "apply", "pain", 3 }, { "apply", "demoralized", 2 } },
  text = "Apply DoT 3\nApply Demoralized 2 ⌛",
  up = { effects = { { "apply", "pain", 5 }, { "apply", "demoralized", 2 } }, text = "Apply DoT 5\nApply Demoralized 2 ⌛" },
  up2 = { effects = { { "apply", "pain", 6 }, { "apply", "demoralized", 2 } }, text = "Apply DoT 6\nApply Demoralized 2 ⌛" },
  up3 = { effects = { { "apply", "pain", 6 }, { "apply", "demoralized", 3 } }, text = "Apply DoT 6\nApply Demoralized 3 ⌛" },
})

card("haunt", {
  level = 1, name = "Haunt", cost = 1, type = "attack", school = "shadow", rarity = "common", path = "affliction",
  target = "enemy", effects = { { "damage", 6 }, { "draw", 1, cond = "status:pain" } },
  text = "Deal 6.\nDoT: draw 1.",
  up = { effects = { { "damage", 9 }, { "draw", 1, cond = "status:pain" } }, text = "Deal 9.\nDoT: draw 1." },
  up2 = { effects = { { "damage", 11 }, { "draw", 1, cond = "status:pain" } }, text = "Deal 11.\nDoT: draw 1." },
  up3 = { effects = { { "damage", 11 }, { "draw", 2, cond = "status:pain" } }, text = "Deal 11.\nDoT: draw 2." },
})

card("soul_rot", {
  level = 1, name = "Soul Rot", cost = 1, type = "skill", school = "shadow", rarity = "common", path = "affliction",
  minRes = 1, effects = { { "surge" }, { "apply", "malefic", 1, all = true, cond = "surge" } },
  text = "Surge: apply Malefic 1 ⌛ to all",
  up = { cost = 0, text = "Surge: apply Malefic 1 ⌛ to all" },
  up2 = { retain = true, text = "Surge: apply Malefic 1 ⌛ to all\nRetain." },
  up3 = { effects = { { "surge" }, { "apply", "malefic", 2, all = true, cond = "surge" } },
    text = "Surge: apply Malefic 2 ⌛ to all\nRetain." },
})

card("dark_pact", {
  level = 1, name = "Dark Pact", cost = 0, type = "skill", school = "shadow", rarity = "uncommon", path = "affliction",
  payHp = 6, effects = { { "absorb", 10 } },
  text = "Pay 6 HP.\nGain 10 Absorb.",
  up = { effects = { { "absorb", 14 } }, text = "Pay 6 HP.\nGain 14 Absorb." },
  up2 = { effects = { { "absorb", 17 } }, text = "Pay 6 HP.\nGain 17 Absorb." },
  up3 = { effects = { { "absorb", 20 } }, text = "Pay 6 HP.\nGain 20 Absorb." },
})

-- Soul Swap : copie le DoT de la cible tel quel (effet copyDot, sans bonus de Soul Shard).
card("soul_swap", {
  level = 2, name = "Soul Swap", cost = 1, type = "skill", school = "shadow", rarity = "uncommon", path = "affliction",
  target = "enemy", payHp = 3, exhaust = true, effects = { { "copyDot" } },
  text = "Pay 3 HP.\nCopy the target's DoT to each other enemy.\nExhaust.",
  up = { cost = 0, text = "Pay 3 HP.\nCopy the target's DoT to each other enemy.\nExhaust." },
  up2 = { exhaust = false, text = "Pay 3 HP.\nCopy the target's DoT to each other enemy." },
  up3 = { retain = true, text = "Pay 3 HP.\nCopy the target's DoT to each other enemy.\nRetain." },
})

-- Agony : le DoT des ennemis ne baisse plus de 1 (dotDecay à 0) ; Malefic garde sa moitié (dotLeft d'abord).
local agonyHooks = {
  dotDecay = function(c, power, v, unit)
    if unit and unit.side == "enemy" then return 0 end
    return v
  end,
}

card("agony", {
  level = 4, name = "Agony", cost = 1, type = "power", school = "shadow", rarity = "rare", path = "affliction",
  power = true, effects = {}, hooks = agonyHooks,
  text = "Power.\nEnemy DoT no longer drops, except under Malefic.",
  up = { cost = 0, text = "Power.\nEnemy DoT no longer drops, except under Malefic." },
  up2 = { innate = true, text = "Power.\nEnemy DoT no longer drops, except under Malefic.\nInnate." },
  up3 = { effects = { { "apply", "pain", 3, all = true } },
    text = "Power.\nEnemy DoT no longer drops, except under Malefic.\nApply DoT 3 to all\nInnate." },
})

card("death_coil", {
  level = 6, name = "Death Coil", cost = 1, type = "attack", school = "shadow", rarity = "uncommon",
  path = "affliction", target = "enemy", payHp = 3, cooldown = 3,
  effects = { { "damage", 6 }, { "apply", "stunned", 1 } },
  text = "Pay 3 HP.\nDeal 6.\nApply Stunned 1 ⌛\nCooldown 3.",
  up = { effects = { { "damage", 9 }, { "apply", "stunned", 1 } }, text = "Pay 3 HP.\nDeal 9.\nApply Stunned 1 ⌛\nCooldown 3." },
  up2 = { effects = { { "damage", 11 }, { "apply", "stunned", 1 } }, text = "Pay 3 HP.\nDeal 11.\nApply Stunned 1 ⌛\nCooldown 3." },
  up3 = { cooldown = 2, text = "Pay 3 HP.\nDeal 11.\nApply Stunned 1 ⌛\nCooldown 2." },
})

demon("summon_darkglare", {
  level = 7, name = "Summon Darkglare", cost = 2, school = "shadow", rarity = "rare", path = "affliction",
  demonAct = "darkglare", demonN = 3,
  text = "Demon.\nEnd of turn: apply DoT 3 to all",
  up = { demonN = 4, text = "Demon.\nEnd of turn: apply DoT 4 to all" },
  up2 = { demonN = 5, text = "Demon.\nEnd of turn: apply DoT 5 to all" },
  up3 = { innate = true, text = "Demon.\nEnd of turn: apply DoT 5 to all\nInnate." },
})

-- Demonology : un démon, des Soul Shards gardés hauts ---------------------------------------------------------

demon("summon_imp", {
  level = 1, name = "Summon Imp", cost = 1, school = "shadow", rarity = "common", path = "demonology",
  demonAct = "imp", demonN = 2,
  text = "Demon.\nEnd of turn: deal 2 + 1 per Soul Shard to a random enemy.",
  up = { demonN = 3, text = "Demon.\nEnd of turn: deal 3 + 1 per Soul Shard to a random enemy." },
  up2 = { demonN = 4, text = "Demon.\nEnd of turn: deal 4 + 1 per Soul Shard to a random enemy." },
  up3 = { innate = true, text = "Demon.\nEnd of turn: deal 4 + 1 per Soul Shard to a random enemy.\nInnate." },
})

demon("summon_voidwalker", {
  level = 1, name = "Summon Voidwalker", cost = 1, school = "shadow", rarity = "common", path = "demonology",
  payHp = 3, demonAct = "voidwalker", demonN = 2,
  text = "Demon.\nPay 3 HP.\nEnd of turn: +2 Absorb, +1 per Soul Shard.",
  up = { demonN = 3, text = "Demon.\nPay 3 HP.\nEnd of turn: +3 Absorb, +1 per Soul Shard." },
  up2 = { demonN = 4, text = "Demon.\nPay 3 HP.\nEnd of turn: +4 Absorb, +1 per Soul Shard." },
  up3 = { innate = true, text = "Demon.\nPay 3 HP.\nEnd of turn: +4 Absorb, +1 per Soul Shard.\nInnate." },
})

card("demonbolt", {
  level = 1, name = "Demonbolt", cost = 1, type = "attack", school = "shadow", rarity = "common", path = "demonology",
  target = "enemy", payHp = 3, effects = { { "damage", 7, per = { 1, "demonShards" } } },
  text = "Pay 3 HP.\nDeal 7.\nDemon: deal 1 more per Soul Shard.",
  up = { effects = { { "damage", 10, per = { 1, "demonShards" } } }, text = "Pay 3 HP.\nDeal 10.\nDemon: deal 1 more per Soul Shard." },
  up2 = { effects = { { "damage", 12, per = { 1, "demonShards" } } }, text = "Pay 3 HP.\nDeal 12.\nDemon: deal 1 more per Soul Shard." },
  up3 = { effects = { { "damage", 12, per = { 2, "demonShards" } } }, text = "Pay 3 HP.\nDeal 12.\nDemon: deal 2 more per Soul Shard." },
})

card("spell_lock", {
  level = 1, name = "Spell Lock", cost = 0, type = "skill", school = "shadow", rarity = "common", path = "demonology",
  target = "enemy", cooldown = 2, effects = { { "interrupt" }, { "draw", 1, cond = "demon" } },
  text = "Interrupt the target's cast.\nDemon: draw 1.\nCooldown 2.",
  up = { cooldown = 1, text = "Interrupt the target's cast.\nDemon: draw 1.\nCooldown 1." },
  up2 = { effects = { { "interrupt" }, { "draw", 1 }, { "draw", 1, cond = "demon" } },
    text = "Interrupt the target's cast.\nDraw 1.\nDemon: draw 1.\nCooldown 1." },
  up3 = { retain = true, text = "Interrupt the target's cast.\nDraw 1.\nDemon: draw 1.\nCooldown 1.\nRetain." },
})

-- Soul Link : Siphon Life laisse n Soul Shards (crochet « surgeKeep », hors du plafond du soin).
local function soulLinkHooks(n)
  return {
    surgeKeep = function(c, power, v, ctx)
      if ctx and ctx.spell and ctx.def and ctx.def.siphon then return v + n end
      return v
    end,
  }
end

card("soul_link", {
  level = 1, name = "Soul Link", cost = 1, type = "power", school = "shadow", rarity = "uncommon", path = "demonology",
  power = true, effects = {}, hooks = soulLinkHooks(1),
  text = "Power.\nSiphon Life: spend 1 fewer Soul Shard.",
  up = { hooks = soulLinkHooks(2), text = "Power.\nSiphon Life: spend 2 fewer Soul Shards." },
  up2 = { innate = true, text = "Power.\nSiphon Life: spend 2 fewer Soul Shards.\nInnate." },
  up3 = { hooks = soulLinkHooks(3), text = "Power.\nSiphon Life: spend 3 fewer Soul Shards.\nInnate." },
})

card("life_tap", {
  level = 1, name = "Life Tap", cost = 0, type = "skill", school = "shadow", rarity = "uncommon", path = "demonology",
  payHp = 3, effects = { { "mana", 1 } },
  text = "Pay 3 HP.\n+1 mana.",
  up = { effects = { { "mana", 1 }, { "draw", 1 } }, text = "Pay 3 HP.\n+1 mana.\nDraw 1." },
  up2 = { retain = true, text = "Pay 3 HP.\n+1 mana.\nDraw 1.\nRetain." },
  up3 = { effects = { { "mana", 1 }, { "draw", 2 } }, text = "Pay 3 HP.\n+1 mana.\nDraw 2.\nRetain." },
})

card("hand_of_guldan", {
  level = 2, name = "Hand of Gul'dan", cost = 1, type = "attack", school = "shadow", rarity = "uncommon",
  path = "demonology", payHp = 3, effects = { { "damage", 5, all = true }, { "demonAct" } },
  text = "Pay 3 HP.\nDeal 5 to all.\nThe demon acts now.",
  up = { effects = { { "damage", 7, all = true }, { "demonAct" } }, text = "Pay 3 HP.\nDeal 7 to all.\nThe demon acts now." },
  up2 = { effects = { { "damage", 9, all = true }, { "demonAct" } }, text = "Pay 3 HP.\nDeal 9 to all.\nThe demon acts now." },
  up3 = { effects = { { "damage", 11, all = true }, { "demonAct" } }, text = "Pay 3 HP.\nDeal 11 to all.\nThe demon acts now." },
})

-- Soulstone : Last Breath (Rebirth du Druide).
local function soulstoneHooks(n)
  return {
    preventDeath = function(c, power)
      if not Combat.lastBreath(c, "soulstone") then return false end
      c.player.hp = 1
      Combat.heal(c, c.player, n)
      return true
    end,
  }
end

card("soulstone", {
  level = 4, name = "Soulstone", cost = 1, type = "power", school = "shadow", rarity = "rare", path = "demonology",
  power = true, effects = {}, hooks = soulstoneHooks(10),
  text = "Power.\nLast Breath: stay at 1 HP, heal 10.",
  up = { hooks = soulstoneHooks(15), text = "Power.\nLast Breath: stay at 1 HP, heal 15." },
  up2 = { cost = 0, text = "Power.\nLast Breath: stay at 1 HP, heal 15." },
  up3 = { innate = true, text = "Power.\nLast Breath: stay at 1 HP, heal 15.\nInnate." },
})

demon("summon_felhunter", {
  level = 6, name = "Summon Felhunter", cost = 1, school = "shadow", rarity = "uncommon", path = "demonology",
  demonAct = "felhunter", demonN = 1,
  text = "Demon.\nEnd of turn: apply Malefic 1 ⌛ to the last target",
  up = { cost = 0, text = "Demon.\nEnd of turn: apply Malefic 1 ⌛ to the last target" },
  up2 = { innate = true, text = "Demon.\nEnd of turn: apply Malefic 1 ⌛ to the last target\nInnate." },
  up3 = { effects = { { "draw", 1 } }, text = "Demon.\nDraw 1.\nEnd of turn: apply Malefic 1 ⌛ to the last target\nInnate." },
})

demon("summon_felguard", {
  level = 7, name = "Summon Felguard", cost = 2, school = "shadow", rarity = "rare", path = "demonology",
  payHp = 6, demonAct = "felguard", demonN = 2,
  text = "Demon.\nPay 6 HP.\nEnd of turn: deal 2 per Soul Shard to the last target.",
  up = { demonN = 3, text = "Demon.\nPay 6 HP.\nEnd of turn: deal 3 per Soul Shard to the last target." },
  up2 = { cost = 1, text = "Demon.\nPay 6 HP.\nEnd of turn: deal 3 per Soul Shard to the last target." },
  up3 = { innate = true, text = "Demon.\nPay 6 HP.\nEnd of turn: deal 3 per Soul Shard to the last target.\nInnate." },
})

-- Destruction : un DoT profond, des coups qui le lisent, le coup de grâce ---------------------------------

card("immolate", {
  level = 1, name = "Immolate", cost = 1, type = "attack", school = "fire", rarity = "common", path = "destruction",
  target = "enemy", payHp = 3, effects = { { "damage", 3 }, { "apply", "pain", 4 } },
  text = "Pay 3 HP.\nDeal 3.\nApply DoT 4",
  up = { effects = { { "damage", 4 }, { "apply", "pain", 6 } }, text = "Pay 3 HP.\nDeal 4.\nApply DoT 6" },
  up2 = { effects = { { "damage", 5 }, { "apply", "pain", 7 } }, text = "Pay 3 HP.\nDeal 5.\nApply DoT 7" },
  up3 = { effects = { { "damage", 6 }, { "apply", "pain", 8 } }, text = "Pay 3 HP.\nDeal 6.\nApply DoT 8" },
})

card("incinerate", {
  level = 1, name = "Incinerate", cost = 1, type = "attack", school = "fire", rarity = "common", path = "destruction",
  target = "enemy", effects = { { "damage", 6, more = { { 3, "status:pain" } } } },
  text = "Deal 6.\nDoT: deal 3 more.",
  up = { effects = { { "damage", 8, more = { { 4, "status:pain" } } } }, text = "Deal 8.\nDoT: deal 4 more." },
  up2 = { effects = { { "damage", 9, more = { { 5, "status:pain" } } } }, text = "Deal 9.\nDoT: deal 5 more." },
  up3 = { effects = { { "damage", 10, more = { { 6, "status:pain" } } } }, text = "Deal 10.\nDoT: deal 6 more." },
})

-- Conflagrate : le tic de la cible part tout de suite (doublé sous Malefic : Combat.tickDot).
card("conflagrate", {
  level = 1, name = "Conflagrate", cost = 1, type = "attack", school = "fire", rarity = "common", path = "destruction",
  target = "enemy", payHp = 3, cooldown = 2, effects = { { "damage", 4 }, { "tickDot" } },
  text = "Pay 3 HP.\nDeal 4.\nThe target's DoT deals its damage.\nCooldown 2.",
  up = { effects = { { "damage", 6 }, { "tickDot" } }, text = "Pay 3 HP.\nDeal 6.\nThe target's DoT deals its damage.\nCooldown 2." },
  up2 = { effects = { { "damage", 8 }, { "tickDot" } }, text = "Pay 3 HP.\nDeal 8.\nThe target's DoT deals its damage.\nCooldown 2." },
  up3 = { cooldown = 1, text = "Pay 3 HP.\nDeal 8.\nThe target's DoT deals its damage.\nCooldown 1." },
})

card("shadow_ward", {
  level = 1, name = "Shadow Ward", cost = 0, type = "skill", school = "shadow", rarity = "common", path = "destruction",
  payHp = 3, effects = { { "absorb", 8 } },
  text = "Pay 3 HP.\nGain 8 Absorb.",
  up = { effects = { { "absorb", 11 } }, text = "Pay 3 HP.\nGain 11 Absorb." },
  up2 = { effects = { { "absorb", 13 } }, text = "Pay 3 HP.\nGain 13 Absorb." },
  up3 = { effects = { { "absorb", 15 } }, text = "Pay 3 HP.\nGain 15 Absorb." },
})

card("chaos_bolt", {
  level = 1, name = "Chaos Bolt", cost = 2, type = "attack", school = "fire", rarity = "uncommon", path = "destruction",
  target = "enemy", cast = true, payHp = 6, effects = { { "damage", 18, more = { { 8, "status:pain" } } } },
  text = "Cast.\nPay 6 HP.\nDeal 18.\nDoT: deal 8 more.",
  up = { effects = { { "damage", 24, more = { { 10, "status:pain" } } } }, text = "Cast.\nPay 6 HP.\nDeal 24.\nDoT: deal 10 more." },
  up2 = { effects = { { "damage", 27, more = { { 12, "status:pain" } } } }, text = "Cast.\nPay 6 HP.\nDeal 27.\nDoT: deal 12 more." },
  up3 = { effects = { { "damage", 30, more = { { 14, "status:pain" } } } }, text = "Cast.\nPay 6 HP.\nDeal 30.\nDoT: deal 14 more." },
})

card("rain_of_fire", {
  level = 1, name = "Rain of Fire", cost = 2, type = "attack", school = "fire", rarity = "uncommon", path = "destruction",
  cast = true, effects = { { "damage", 11, all = true } },
  text = "Cast.\nDeal 11 to all.",
  up = { effects = { { "damage", 15, all = true } }, text = "Cast.\nDeal 15 to all." },
  up2 = { effects = { { "damage", 17, all = true } }, text = "Cast.\nDeal 17 to all." },
  up3 = { effects = { { "damage", 19, all = true } }, text = "Cast.\nDeal 19 to all." },
})

card("soul_fire", {
  level = 2, name = "Soul Fire", cost = 1, type = "attack", school = "fire", rarity = "uncommon", path = "destruction",
  target = "enemy", minRes = 1, effects = { { "surge" }, { "damage", 0, per = { 7, "surge" } } },
  text = "Surge: deal 7 per Soul Shard.",
  up = { effects = { { "surge" }, { "damage", 0, per = { 9, "surge" } } }, text = "Surge: deal 9 per Soul Shard." },
  up2 = { effects = { { "surge" }, { "damage", 0, per = { 10, "surge" } } }, text = "Surge: deal 10 per Soul Shard." },
  up3 = { retain = true, text = "Surge: deal 10 per Soul Shard.\nRetain." },
})

-- Eradication : +n aux coups des cartes Attack sur un ennemi qui porte du DoT.
local function eradicationHooks(n)
  return {
    damage = function(c, power, v, dst, cardDef)
      if cardDef and cardDef.type == "attack" and dst and dst.side == "enemy" and (dst.st.pain or 0) > 0 then return v + n end
      return v
    end,
  }
end

card("eradication", {
  level = 4, name = "Eradication", cost = 1, type = "power", school = "fire", rarity = "rare", path = "destruction",
  power = true, effects = {}, hooks = eradicationHooks(3),
  text = "Power.\nAttacks deal 3 more to an enemy with DoT.",
  up = { cost = 0, text = "Power.\nAttacks deal 3 more to an enemy with DoT." },
  up2 = { innate = true, text = "Power.\nAttacks deal 3 more to an enemy with DoT.\nInnate." },
  up3 = { hooks = eradicationHooks(4), text = "Power.\nAttacks deal 4 more to an enemy with DoT.\nInnate." },
})

card("shadowfury", {
  level = 6, name = "Shadowfury", cost = 1, type = "skill", school = "shadow", rarity = "uncommon", path = "destruction",
  payHp = 3, cooldown = 4, effects = { { "damage", 4, all = true }, { "apply", "stunned", 1, all = true } },
  text = "Pay 3 HP.\nDeal 4 to all.\nApply Stunned 1 ⌛ to all\nCooldown 4.",
  up = { effects = { { "damage", 7, all = true }, { "apply", "stunned", 1, all = true } },
    text = "Pay 3 HP.\nDeal 7 to all.\nApply Stunned 1 ⌛ to all\nCooldown 4." },
  up2 = { effects = { { "damage", 9, all = true }, { "apply", "stunned", 1, all = true } },
    text = "Pay 3 HP.\nDeal 9 to all.\nApply Stunned 1 ⌛ to all\nCooldown 4." },
  up3 = { cooldown = 3, text = "Pay 3 HP.\nDeal 9 to all.\nApply Stunned 1 ⌛ to all\nCooldown 3." },
})

demon("summon_infernal", {
  level = 7, name = "Summon Infernal", cost = 2, school = "fire", rarity = "rare", path = "destruction",
  demonAct = "infernal", demonN = 5,
  text = "Demon.\nEnd of turn: deal 5 to all.",
  up = { demonN = 7, text = "Demon.\nEnd of turn: deal 7 to all." },
  up2 = { demonN = 8, text = "Demon.\nEnd of turn: deal 8 to all." },
  up3 = { innate = true, text = "Demon.\nEnd of turn: deal 8 to all.\nInnate." },
})

-- Quête de classe Affliction (histoire warlock_affliction, Data/Quests.lua ; docs/quetes.md) ------------------

-- Objets de quête : injouables, portés dans le deck (questItem : ni retirés, ni copiés, ni proposés ; pas des
-- Curses). Le texte dit comment résoudre le chapitre.
local function questItem(id, t)
  t.type, t.rarity, t.cost, t.unplayable, t.questItem, t.noReward, t.noUpgrade = "skill", "basic", 0, true, true, true, true
  t.effects = {}
  card(id, t)
end

-- Chapitre 1 (Westfall) : gagner un combat sans jouer d'Attack, le grimoire dans le deck : il devient Summon Doomguard.
questItem("sealed_grimoire", {
  name = "Sealed Grimoire", school = "shadow", path = "affliction",
  text = "Quest.\nIt opens for one who fells an elite or a boss without striking.",
})

-- Chapitre 3 (Swamp of Sorrows) : réponse « Draw the circle » au feu de camp (15 PV, combat contre un Doomguard).
questItem("ritual_candles", {
  name = "Ritual Candles", school = "shadow", path = "affliction",
  text = "Quest.\nThe circle is drawn where a fire already burns, and paid in blood.",
})

-- Summon Doomguard : épique temporaire (temporary = true : piochée et jouée comme une carte, elle quitte le deck à
-- la fin du combat où elle a été jouée ; Expedition.dropUsedTemporary). Gain du chapitre 1, puis proposable comme
-- les épiques du Warlock (chute d'élite, marchand) une fois le chapitre acquis par le compte (questUnlock).
demon("summon_doomguard", {
  name = "Summon Doomguard", cost = 2, school = "shadow", rarity = "epic", temporary = true, path = "affliction",
  noUpgrade = true,
  questUnlock = { "warlock_affliction", 1 }, demonAct = "doomguard", demonN = 15,
  text = "Demon.\nEnd of turn: deal 15 to all.\nSingle use.",
})

-- Major Soulstone : gain du chapitre 2 (Duskwood), proposable ensuite comme une carte du Warlock. Last Breath : PV
-- remis à pct des PV max (au moins 1), +mana au début du tour suivant (une fois par combat, toutes copies).
local function majorSoulstoneHooks(pct, mana)
  return {
    preventDeath = function(c)
      if not Combat.lastBreath(c, "major_soulstone") then return false end
      local p = c.player
      p.hp = math.max(1, math.floor(p.maxHp * pct))
      p.flags.soulstoneMana = (p.flags.soulstoneMana or 0) + mana
      return true
    end,
    onTurnStart = function(c)
      local p = c.player
      local n = p.flags.soulstoneMana
      if not n then return end
      p.flags.soulstoneMana = nil
      p.mana = p.mana + n
      Combat.log(c, { t = "mana", n = n, total = p.mana })
    end,
  }
end

card("major_soulstone", {
  level = 1, name = "Major Soulstone", cost = 1, type = "power", school = "shadow", rarity = "rare",
  path = "affliction", power = true, effects = {}, questUnlock = { "warlock_affliction", 2 },
  hooks = majorSoulstoneHooks(0.3, 2),
  text = "Power.\nLast Breath: return to 30% of max HP, +2 mana next turn.",
  up = { cost = 0, text = "Power.\nLast Breath: return to 30% of max HP, +2 mana next turn." },
  up2 = { hooks = majorSoulstoneHooks(0.4, 2), text = "Power.\nLast Breath: return to 40% of max HP, +2 mana next turn." },
  up3 = { innate = true, text = "Power.\nLast Breath: return to 40% of max HP, +2 mana next turn.\nInnate." },
})

-- Everlasting Affliction : légendaire de l'histoire (fin du chapitre 3). Tout coup de l'effet « damage » d'une carte
-- jouée (Attack, Cast résolue, « to all ») sur un ennemi est posé en DoT à 35 % (arrondi au plus proche, minimum 1) à la place (crochet
-- convertHit : le coup n'est pas porté) ; ni les démons, ni les potions, ni le sort de classe. DoT posé par
-- applyStatus : sans le bonus de Soul Shard (réservé à « Apply DoT N ») ni la Specialization. Cas tranchés :
-- docs/quetes.md, « Everlasting Affliction ».
card("everlasting_affliction", {
  name = "Everlasting Affliction", cost = 0, type = "power", school = "shadow", rarity = "legendary",
  path = "affliction", noReward = true, noUpgrade = true, effects = {},
  deckHooks = {
    convertHit = function(c, src, v, t, ctx)
      if not v or v <= 0 or not t or t.side ~= "enemy" or not ctx or ctx.potion or not ctx.def then return v end
      local dot = ns.Warlock.afflictionDot(v)
      Combat.applyStatus(c, t, "pain", dot)
      if c.stats then Combat.zstat(c, "everlastingDot", dot) end
      return false
    end,
  },
  text = "Legendary.\nCard hits become DoT equal to 35% of damage (min 1).",
})

-- Bibelots du Warlock (class = "warlock" : tirés seulement pour lui) ---------------------------------------
-- level = niveau de classe qui les débloque.

local R = ns.Relics
local function relic(id, t)
  t.id = id
  t.class = "warlock"
  t.hooks = t.hooks or {}
  R[id] = t
end

-- Bibelot de départ : DoT 2 sur tous les ennemis au début du combat, sans bonus de Soul Shard (applyStatus).
relic("orb_of_soranruk", {
  level = 1, name = "Orb of Soran'ruk", rarity = "common", noPool = true,
  text = "Start of each combat: apply DoT 2 to all enemies.",
  hooks = {
    onCombatStart = function(c)
      local list = Combat.aliveEnemies(c)
      for i = 1, #list do Combat.applyStatus(c, list[i], "pain", 2) end
    end,
  },
})

-- Healthstone : la première fois du combat que les PV passent sous la moitié (coup ou PV payés).
relic("healthstone", {
  level = 1, name = "Healthstone", rarity = "common",
  text = "Once per combat, when HP drop below half: heal 8.",
  hooks = {
    onHpLost = function(c)
      local p, rs = c.player, c.relicState
      if rs.healthstone or c.result or p.hp * 2 >= p.maxHp then return end
      rs.healthstone = true
      Combat.heal(c, p, 8)
    end,
  },
})

relic("felcloth_bag", {
  level = 3, name = "Felcloth Bag", rarity = "uncommon",
  text = "Soul Shards go up to 6.",
  hooks = {
    resCap = function(c, src, v) return v + 1 end,
  },
})

relic("black_book", {
  level = 5, name = "The Black Book", rarity = "uncommon",
  text = "Each Demon card played: draw 1.",
  hooks = {
    onCardPlayed = function(c, src, inst, ctx)
      if ctx and ctx.def and ctx.def.demon and not ctx.copy and not c.result then Combat.drawCards(c, 1) end
    end,
  },
})

-- Infernal Stone : la première Siphon Life de chaque tour (sort de classe : crochet « spellCost »).
relic("infernal_stone", {
  level = 7, name = "Infernal Stone", rarity = "rare",
  text = "The first class spell each turn costs 0.",
  hooks = {
    spellCost = function(c, src, v, d)
      if d and d.classSpell and c.relicState.infernal_stone ~= c.round then return 0 end
      return v
    end,
    onClassSpell = function(c, src, inst)
      c.relicState.infernal_stone = c.round
    end,
  },
})

relic("felheart_horns", {
  level = 7, name = "Felheart Horns", rarity = "rare",
  text = "End of turn, if every enemy has DoT: gain 4 Absorb.",
  hooks = {
    onTurnEnd = function(c)
      if c.result then return end
      local list = Combat.aliveEnemies(c)
      if #list == 0 then return end
      for i = 1, #list do if (list[i].st.pain or 0) <= 0 then return end end
      Combat.gainBlock(c, c.player, 4)
    end,
  },
})

-- Hollow Soulstone : objet de quête du chapitre 2 (Duskwood ; questItem, jamais tiré). Aucun effet en combat :
-- l'expédition compte les ennemis tués par un tic de DoT (c.tally.dotKills) ; états de la pierre (vide, à moitié
-- pleine, pleine) : ns.Quest.view(exp).stage (0, 1, 2).
relic("hollow_soulstone", {
  name = "Hollow Soulstone", rarity = "common", noPool = true, questItem = true,
  text = "It fills when enemies die slowly.",
})

-- Classe ------------------------------------------------------------------------------------------------

ns.Classes.warlock = {
  id = "warlock", name = "Warlock", order = 7, hp = 60, legacyHp = 70,
  -- Soul Shards gardés d'un tour à l'autre (0 au début de chaque combat : ClassRules.warlock.init)
  resource = { id = "shards", cap = 5, keep = true },
  deck = {
    "shadow_bolt", "shadow_bolt", "shadow_bolt",
    "demon_skin", "demon_skin", "demon_skin", "demon_skin",
    "corruption", "corruption", "malefic_grasp",
  },
  startRelic = "orb_of_soranruk",
  classSpell = "siphon_life",
  paths = { { id = "affliction", name = "Affliction" }, { id = "demonology", name = "Demonology" },
    { id = "destruction", name = "Destruction" } },
  survival = "heal",
  bot = {
    -- un Soul Shard : un peu plus de 1 PV (5 PV de soin au plus, +1 aux DoT posés ensuite)
    resValue = 12,
    -- notes = 5 + écart / 2 au demi-point, bornées à [3, 14] (docs/equilibrage.md) : balayage du 14/12/2026,
    -- sweep=cards bot=heuristic level=7 zones=0 key=0 maxzone=stranglethorn runs=300 (sans : 90 % ; ± 2 points)
    rating = {
      curse_of_exhaustion = 8.5, unstable_affliction = 7.5, immolate = 7, shadow_ward = 7, dark_pact = 7,
      death_coil = 7, soulstone = 7, summon_felhunter = 7, summon_voidwalker = 6.5, shadowfury = 6.5,
      conflagrate = 6, demonbolt = 6, haunt = 6, incinerate = 5.5, seed_of_corruption = 5.5, spell_lock = 5.5,
      eradication = 5.5, chaos_bolt = 5.5, life_tap = 5.5, summon_imp = 5, summon_infernal = 5, hand_of_guldan = 5,
      soul_swap = 5, soul_rot = 4.5, summon_darkglare = 4.5, rain_of_fire = 4, agony = 3.5, summon_felguard = 3.5,
      soul_fire = 3.5, soul_link = 3,
      -- quête de classe (proposée une fois le chapitre 2 acquis) : un filet, pas un moteur (mesure du 15/12/2026,
      -- docs/quetes.md) ; une copie suffit (unique)
      major_soulstone = 5,
    },
    unique = { major_soulstone = true },
    upgrade = { corruption = 3, shadow_bolt = 2.5, demon_skin = 2, malefic_grasp = 1.5 },
    remove = { demon_skin = 1, shadow_bolt = 1.5 },
  },
}

-- Cartes épiques (une par zone, fiche § 5 ; gabarit : docs/zones/cartes-de-zone.md) ---------------------------
-- Règles en jeu dès le début du combat (c.epic ou c.moreEpics), ni piochées ni jouées ; cost = 0, jamais payé ni
-- affiché. Les crochets (deckHooks) sont posés par Core/Classes/warlock.lua (section « Cartes épiques ») ; les
-- nombres sont ici : epicN (epicPct pour Soul Leech), base puis paliers +1 à +3 (fiche § 5, colonne « N »).
-- Texte : « Déclencheur: Mot N. » ; la règle complète est l'à-côté du mot (L.rule). Aucune ne donne de Soul Shard.
local function epic(id, t, trigger, word, key, list, unit)
  t.type, t.power, t.epic, t.rarity, t.effects, t.cost = "power", true, true, "epic", {}, 0
  local function text(n) return "Epic.\n" .. trigger .. ": " .. word .. " " .. n .. (unit or "") .. "." end
  t[key], t.text = list[1], text(list[1])
  for i, k in ipairs({ "up", "up2", "up3" }) do t[k] = { [key] = list[i + 1], text = text(list[i + 1]) } end
  card(id, t)
end

-- Westfall : chaque Siphon Life donne aussi epicPct % de son soin en Absorb, soin perdu au-delà des PV max compris.
epic("soul_leech", { name = "Soul Leech", zone = "westfall", path = "destruction", school = "shadow" },
  "Siphon Life", "Leech", "epicPct", { 50, 75, 100, 125 }, "%")

-- Duskwood : une carte qui pose du DoT sur un seul ennemi en pose epicN (sans bonus de Soul Shard) sur chacun des
-- autres, une fois par carte ; une carte « to all » ne déclenche rien.
epic("pandemic", { name = "Pandemic", zone = "duskwood", path = "affliction", school = "shadow" },
  "DoT applied", "Spread", "epicN", { 1, 2, 3, 4 })

-- Wetlands : chaque Soul Shard perdu au plafond pendant un paiement fait agir le démon, epicN fois par tour au plus.
epic("demonic_empowerment", { name = "Demonic Empowerment", zone = "wetlands", path = "demonology", school = "shadow" },
  "Lost Soul Shards", "Unleash", "epicN", { 1, 2, 3, 4 })

-- Stranglethorn Vale : chaque carte Attack qui touche un ennemi porteur de DoT monte ce DoT de epicN.
epic("fire_and_brimstone", { name = "Fire and Brimstone", zone = "stranglethorn", path = "destruction", school = "fire" },
  "Attacks", "Brimstone", "epicN", { 1, 2, 3, 4 })

-- Swamp of Sorrows : la première Siphon Life du tour fait ensuite tiquer le DoT des epicN ennemis au DoT le plus haut.
epic("dark_harvest", { name = "Dark Harvest", zone = "swamp", path = "affliction", school = "shadow" },
  "Siphon Life", "Harvest", "epicN", { 1, 2, 3, 4 })

-- Burning Steppes : fin du tour avec un démon en jeu : epicN Absorb, +1 par Soul Shard.
epic("master_demonologist", { name = "Master Demonologist", zone = "steppes", path = "demonology", school = "shadow" },
  "End of turn", "Mastery", "epicN", { 3, 4, 5, 6 })

-- Blackrock Mountain : plafond des Soul Shards à epicN au lieu de 5 (Felcloth Bag, Demonic Knowledge : +1 au-delà).
epic("dark_soul", { name = "Dark Soul", zone = "blackrock", path = "affliction", school = "shadow" },
  "Soul Shards", "Soulburn", "epicN", { 7, 8, 9, 10 })

-- Bots (classDef.bot.epic et bot.byEpic ; Sim/expedition.lua) : note d'une épique proposée (10 pour toutes, à
-- remplacer par la mesure epic=<id>), EPIC_KEEP de plus pour celle du deck ; builds pilotés par l'épique (« Ce
-- qu'elle fait construire », fiche § 5) : note de la classe + un petit bonus pour les cartes qu'elle sert.
do
  local EPIC_KEEP = 5
  local EPIC_BOT = {
    soul_leech = 10, pandemic = 10, demonic_empowerment = 10, fire_and_brimstone = 10, dark_harvest = 10,
    master_demonologist = 10, dark_soul = 10,
    -- épique temporaire (quête de classe) : un combat gagné, puis elle part
    summon_doomguard = 8,
  }
  local function lift(bonus)
    return function(exp, id)
      local b = bonus[id]
      if b then return (ns.Classes.warlock.bot.rating[id] or 5) + b end
    end
  end
  local REMOVE = { demon_skin = 1, shadow_bolt = 1.5 }
  local bot = ns.Classes.warlock.bot
  bot.byEpic = {
    -- encaisser souvent : des paiements à DoT, Soul Link pour garder de quoi réencaisser
    soul_leech = {
      rating = lift({ immolate = 1, conflagrate = 1, unstable_affliction = 0.5, seed_of_corruption = 0.5,
        soul_link = 1, life_tap = 0.5 }),
      upgrade = { soul_leech = 4, corruption = 3 }, remove = REMOVE,
    },
    -- les DoT à cible unique deviennent des DoT à tous
    pandemic = {
      rating = lift({ unstable_affliction = 1.5, immolate = 1, curse_of_exhaustion = 1, agony = 0.5,
        seed_of_corruption = -0.5, soul_swap = -1 }),
      upgrade = { pandemic = 4, corruption = 3 }, remove = REMOVE,
    },
    -- rester au plafond avec un démon et payer encore
    demonic_empowerment = {
      rating = lift({ summon_imp = 1.5, summon_voidwalker = 1.5, summon_felguard = 1, life_tap = 1.5, dark_pact = 1,
        hand_of_guldan = 0.5, soul_link = 0.5 }),
      upgrade = { demonic_empowerment = 4, corruption = 2.5 }, remove = REMOVE,
    },
    -- un DoT unique que chaque coup grossit, puis Malefic
    fire_and_brimstone = {
      rating = lift({ incinerate = 1.5, conflagrate = 1, immolate = 1, chaos_bolt = 1, rain_of_fire = 0.5,
        eradication = 0.5, haunt = 0.5 }),
      upgrade = { fire_and_brimstone = 4, shadow_bolt = 3 }, remove = { demon_skin = 1 },
    },
    -- du DoT sur tous, lu par Siphon Life puis frappé tout de suite
    dark_harvest = {
      rating = lift({ seed_of_corruption = 1.5, unstable_affliction = 1, agony = 1, curse_of_exhaustion = 0.5,
        soul_rot = 0.5, soul_swap = 0.5 }),
      upgrade = { dark_harvest = 4, corruption = 3 }, remove = REMOVE,
    },
    -- un démon tôt et des Soul Shards gardés : l'Absorb de fin de tour
    master_demonologist = {
      rating = lift({ summon_imp = 1.5, summon_voidwalker = 1, summon_felguard = 1, summon_felhunter = 0.5,
        life_tap = 1, soul_link = 0.5, demonbolt = 0.5 }),
      upgrade = { master_demonologist = 4, corruption = 2.5 }, remove = REMOVE,
    },
    -- payer plus longtemps avant le plafond : plus de bonus de DoT, un Siphon Life plus haut
    dark_soul = {
      rating = lift({ seed_of_corruption = 1, unstable_affliction = 1, life_tap = 1, dark_pact = 0.5, soul_fire = 1,
        demonbolt = 0.5 }),
      upgrade = { dark_soul = 4, corruption = 3 }, remove = REMOVE,
    },
  }
  bot.epic = function(exp, id)
    local v = EPIC_BOT[id]
    local i = v and exp and ns.Expedition.epicIndex(exp)
    if i and exp.deck[i].id == id then v = v + EPIC_KEEP end
    return v
  end
end
