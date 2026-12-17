-- Arbre de talents du Warlock (docs/classes/warlock.md, § 7 ; contrat : docs/talents.md, « Contrat du socle des
-- talents »). 14 nœuds, 24 points ; 10 nœuds de mécanique (Pay N HP, Soul Shards, Siphon Life, Malefic Grasp,
-- démons), 4 génériques (ns.TalentCommon). Nombres réglables dans WT (lus à chaque usage :
-- tune=WarlockTalents.CLE=n) ; les textes les disent (vérifié par Sim/tests_talents_warlock.lua). Constante de
-- classe changée par Combat.const : SIPHON_PER_SHARD (Soul Siphon ; Core/Classes/warlock.lua, Warlock.perShard),
-- jamais sur le module. Siphon Life est un sort de classe (Combat.castSpell) : son coût passe par le crochet
-- « spellCost », pas par « cost » (aucun nœud n'y touche). État par combat des nœuds « le premier … » : sur c.cls
-- (Nightfall, Fel Domination, Grim Ward) ; une fois par expédition : c.tstate.unending (Unending Resolve).
-- Icônes : embarquées dans Media/Icons (les icônes du Warlock attendent leur lot, tools/build_media.py
-- --icons-only) ; à remplacer par Art.talentIcons.warlock (UI/Art/talents.lua) une fois copiées.
local _, ns = ...

local Combat = ns.Combat
local TC = ns.TalentCommon
local max = math.max

local WT = {
  hp = TC.toughnessHp("warlock"), -- Toughness : PV max par rang (règle commune, ns.TalentCommon : 70 PV -> 2)
  corruption = 1,      -- Improved Corruption : DoT de plus posé par Corruption, par rang
  demonSkin = 1,       -- Improved Demon Skin : Absorb de plus donné par Demon Skin, par rang
  siphon = 1,          -- Soul Siphon : soin de plus par Soul Shard de Siphon Life (Warlock.SIPHON_PER_SHARD 5 -> 6)
  shadowBolt = 2,      -- Improved Shadow Bolt : dégâts de plus de Shadow Bolt
  dotAll = 1,          -- Specialization Affliction : DoT de plus sur chaque ennemi des cartes « to all »
  demonShards = 1,     -- Specialization Demonology : Soul Shards de plus comptés par les démons
  destruction = 1,     -- Specialization Destruction : dégâts de plus des Attacks sur un ennemi qui porte du DoT
  grimWard = 2,        -- Grim Ward : Absorb à la première carte payée en PV de chaque tour
  markedWard = 3,      -- Une effigie ou une marque active renforce le bouclier
  shardCap = 1,        -- Demonic Knowledge : plafond de Soul Shards
  saveAbsorb = 10,     -- Unending Resolve : Absorb donnée en évitant la mort, par rang au-delà du premier
}
ns.WarlockTalents = WT

local function texts(ranks, f)
  local t = {}
  for r = 1, ranks do t[r] = f(r) end
  return t
end

local function isCard(d, id) return d ~= nil and (d.id == id or d.original == id) end

local nodes = {
  -- Rangée 1 (ouverte d'emblée) ----------------------------------------------------------------------------------
  TC.toughness({ row = 1, ranks = 3, hp = WT.hp }),
  -- crochet « apply » (état, cible, carte) : après le bonus de Soul Shards de la classe
  { id = "improved_corruption", row = 1, ranks = 3, name = "Improved Corruption", icon = "spell_shadow_plaguecloud",
    text = texts(3, function(r)
      local bonus = WT.corruption * r
      return ("Corruption adds %d DoT per Soul Shard (max %d). Cinder Brand +%d damage. Imp Hatchery +%d %s."):format(
        WT.corruption, bonus, bonus, r, r == 1 and "Imp" or "Imps")
    end),
    hooks = {
      damage = function(c, src, v, dst, d)
        if d and d.original == "corruption" and d.school == "fire" then return v + WT.corruption * src.rank end
        return v
      end,
      impCount = function(c, src, v, d)
        return isCard(d, "corruption") and (v + src.rank) or v
      end,
      apply = function(c, src, v, state, t, d)
        if state == "pain" and v > 0 and isCard(d, "corruption") then
          return v + WT.corruption * math.min(src.rank, c.player.res or 0)
        end
        return v
      end,
    } },
  -- rang 1 : la première Malefic Grasp jouée de chaque combat (c.cls.nightfall, posé à l'engagement de la carte) ;
  -- rang 2 : toutes
  { id = "nightfall", row = 1, ranks = 2, name = "Nightfall", icon = "spell_shadow_twilight",
    text = { "The first Malefic Grasp each combat costs 0.", "Malefic Grasp costs 0." },
    hooks = {
      cost = function(c, src, v, d)
        if isCard(d, "malefic_grasp") and (src.rank >= 2 or not c.cls.nightfall) then return 0 end
        return v
      end,
      onCardCommitted = function(c, src, inst, d)
        if isCard(d, "malefic_grasp") then c.cls.nightfall = true end
      end,
    } },
  -- une fois par carte (c.cardCtx : Demon Skin en cours de résolution), comme Frost Warding du Mage
  { id = "improved_demon_skin", row = 1, ranks = 3, name = "Improved Demon Skin", icon = "spell_shadow_demonicfortitude",
    text = texts(3, function(r) return ("Demon Skin grants %d more Absorb."):format(WT.demonSkin * r) end),
    hooks = {
      block = function(c, src, v)
        local ctx = c.cardCtx
        if v > 0 and ctx and isCard(ctx.def, "demon_skin") and not ctx.demonSkinTalent then
          ctx.demonSkinTalent = true
          return v + WT.demonSkin * src.rank
        end
        return v
      end,
    } },

  -- Rangée 2 (5 points) -----------------------------------------------------------------------------------------
  -- chaque Siphon Life (aucune limite par tour) ; texte du sort : Warlock.siphonText(c), Combat.spellText(c)
  { id = "soul_siphon", row = 2, ranks = 1, name = "Soul Siphon", icon = "spell_shadow_lifedrain",
    text = { ("Siphon Life, Implosion and Cataclysm heal up to %d per Soul Shard."):format(ns.Warlock.SIPHON_PER_SHARD + WT.siphon) },
    const = { SIPHON_PER_SHARD = function(v) return v + WT.siphon end } },
  { id = "improved_shadow_bolt", row = 2, ranks = 1, name = "Improved Shadow Bolt", icon = "spell_shadow_shadowbolt",
    text = { ("Shadow Bolt deals %d more."):format(WT.shadowBolt) },
    hooks = {
      damage = function(c, src, v, dst, d)
        if isCard(d, "shadow_bolt") then return v + WT.shadowBolt * src.rank end
        return v
      end,
    } },
  TC.provisions({ row = 2 }),

  -- Rangée 3 (10 points) ----------------------------------------------------------------------------------------
  { id = "specialization", row = 3, ranks = 1, name = "Specialization", icon = "spell_warlock_focusshadow",
    choices = {
      -- « Apply DoT N to all » d'une carte (effet e.all, passé par Effects.apply) : +1 sur chaque ennemi
      { id = "affliction", name = "Affliction", icon = "spell_shadow_curseofmannoroth",
        text = ("Cards that apply DoT to all apply %d more to each."):format(WT.dotAll),
        hooks = {
          apply = function(c, src, v, state, t, d, e)
            if state == "pain" and v > 0 and d and e and e.all then return v + WT.dotAll end
            return v
          end,
        } },
      -- Soul Shards lus par l'action d'un démon (Warlock.shardsFor(c, "demon")) ; pas Demonbolt (une carte)
      { id = "demonology", name = "Demonology", icon = "spell_shadow_summonimp",
        text = ("Demons count %d more Soul Shard."):format(WT.demonShards),
        hooks = {
          shardsFor = function(c, src, v, who)
            if who == "demon" then return v + WT.demonShards end
            return v
          end,
        } },
      -- comme Eradication : coups des cartes Attack sur un ennemi qui porte du DoT
      { id = "destruction", name = "Destruction", icon = "spell_fire_soulburn",
        text = ("Attacks deal %d more against enemies with DoT or a brand."):format(WT.destruction),
        hooks = {
          damage = function(c, src, v, dst, d)
            if d and d.type == "attack" and dst and dst.side == "enemy"
              and ((dst.st.pain or 0) > 0 or (dst.mem.cinders or 0) > 0 or (c.cardCtx and c.cardCtx.branded)) then
              return v + WT.destruction
            end
            return v
          end,
        } },
    } },
  -- première carte payée en PV de chaque tour (notification « onPayHp », avant la perte ; c.cls.grimRound)
  { id = "grim_ward", row = 3, ranks = 1, name = "Grim Ward", icon = "spell_shadow_shadowward",
    text = { ("First card costing HP each turn: gain %d Absorb, plus %d if a foe has a brand or Soul Effigy."):format(WT.grimWard, WT.markedWard) },
    hooks = {
      onPayHp = function(c, src, pay)
        if pay > 0 and not c.result and c.cls.grimRound ~= c.round then
          c.cls.grimRound = c.round
          local block = WT.grimWard * src.rank
          if c.zoneScale then
            for _, e in ipairs(c.enemies) do
              if not e.dead and (e.uid == c.cls.effigy or (e.mem.cinders or 0) > 0) then
                block = block + WT.markedWard
                break
              end
            end
          end
          Combat.gainBlock(c, c.player, block)
        end
      end,
    } },
  -- première carte Demon jouée du combat (c.cls.felDomination, posé à l'engagement de la carte)
  { id = "fel_domination", row = 3, ranks = 1, name = "Fel Domination", icon = "spell_shadow_summonvoidwalker",
    text = { "The first Demon card each combat costs 0." },
    hooks = {
      cost = function(c, src, v, d)
        if d and d.demon and not c.cls.felDomination then return 0 end
        return v
      end,
      onCardCommitted = function(c, src, inst, d)
        if d and d.demon then c.cls.felDomination = true end
      end,
    } },
  TC.fieldMedic({ row = 3 }),

  -- Rangée 4 (16 points) ----------------------------------------------------------------------------------------
  { id = "demonic_knowledge", row = 4, ranks = 1, name = "Demonic Knowledge", icon = "spell_shadow_gathershadows",
    text = { ("Soul Shard cap +%d. Spend Shards with a legendary spell: gain 1 mana and 4 Absorb once per turn."):format(WT.shardCap) },
    hooks = {
      resCap = function(c, src, v) return v + WT.shardCap * src.rank end,
      onResource = function(c, src, delta)
        if not c.zoneScale or not c.legendary or delta >= 0 or c.result then return end
        if not (c.cardCtx and c.cardCtx.spell) or c.cls.knowledgeRound == c.round then return end
        c.cls.knowledgeRound = c.round
        c.player.mana = c.player.mana + 1
        Combat.gainBlock(c, c.player, 4)
      end,
    } },
  TC.veteransArsenal({ row = 4 }),
  -- Une fois par expédition (exp.talentState.unending, repris du combat par l'expédition). Soulstone reste le Last
  -- Breath de combat (Power : les pouvoirs passent avant les talents).
  { id = "unending_resolve", row = 4, ranks = 3, name = "Unending Resolve", icon = "spell_shadow_antimagicshell",
    text = { "Once per expedition, a hit that would kill you leaves you at 1 HP.",
      ("Once per expedition, a hit that would kill you leaves you at 1 HP with %d Absorb."):format(WT.saveAbsorb),
      ("Once per expedition, a hit that would kill you leaves you at 1 HP with %d Absorb."):format(2 * WT.saveAbsorb) },
    hooks = {
      preventDeath = function(c, src)
        local st = c.tstate
        if not st or st.unending then return false end
        st.unending = true
        c.player.hp = max(c.player.hp, 1) -- (journal : « saved », posé par Combat.kill)
        if src.rank >= 2 then Combat.gainBlock(c, c.player, WT.saveAbsorb * (src.rank - 1)) end
        return true
      end,
    } },
}

ns.Talent.define("warlock", {
  rows = { 0, 5, 10, 16 },
  nodes = nodes,
  -- Ordre de dépense du bot de simulation (tree=, un id par point ; docs/classes/warlock.md, § 7, point de départ
  -- à régler comme le Druid) et voie choisie (Affliction).
  bot = {
    order = {
      "improved_corruption", "improved_corruption", "improved_corruption", "nightfall", "toughness",
      "soul_siphon", "provisions", "improved_shadow_bolt", "toughness", "toughness",
      "specialization", "grim_ward", "field_medic", "nightfall", "improved_demon_skin",
      "improved_demon_skin", "improved_demon_skin", "demonic_knowledge", "unending_resolve", "fel_domination",
      "veterans_arsenal", "veterans_arsenal", "unending_resolve", "unending_resolve",
    },
    spec = "affliction",
    epic = {},
  },
})
