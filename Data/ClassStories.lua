-- Histoires de classe (docs/feuille-de-route.md). Les objets suivent leurs propres
-- conditions en combat. Le socle gère la carte, les gains et la progression du compte.
local _, ns = ...
local C, Q = ns.Combat, ns.Quest

local function mark(c, n)
  if c.tally then c.tally.story = (c.tally.story or 0) + (n or 1) end
end

-- Les drapeaux de tour vivent sur le combat, y compris dans les branches du simulateur.
local function once(c, src)
  if c.relicState[src.id] == c.round then return false end
  c.relicState[src.id] = c.round
  return true
end

local function story(s)
  local sid = s.class .. "_" .. s.spec
  local chapters = {}
  local function card(t)
    assert(not ns.Cards[t.id], t.id)
    t.class, t.path = s.class, s.spec
    ns.Cards[t.id] = t
  end
  local function reward(t, n)
    t.rarity, t.questUnlock = n == 1 and "epic" or "rare", { sid, n }
    if n == 1 then
      t.temporary, t.noUpgrade, t.exhaust = true, true, true
      t.text = t.text .. "\nSingle use."
    else
      t.level = 1
    end
    card(t)
  end
  reward(s.boon, 1)
  reward(s.rare, 2)
  local leg = s.legend
  card({ id = leg.id, name = leg.name, cost = 0, type = "power", effects = {}, rarity = "legendary",
    noReward = true, noUpgrade = true, deckHooks = leg.hooks, text = "Legendary.\n" .. leg.text })
  assert(not ns.Enemies[s.foe.id], s.foe.id)
  s.foe.elite = true
  ns.Enemies[s.foe.id] = s.foe
  for i, t in ipairs(s.chapters) do
    local isRelic = i == 2
    if isRelic then
      assert(not ns.Relics[t.id], t.id)
      ns.Relics[t.id] = { id = t.id, name = t.name, class = s.class, rarity = "common",
        questItem = true, noPool = true, hooks = t.hooks or {}, text = t.clue }
    else
      card({ id = t.id, name = t.name, type = "skill", rarity = "basic", cost = 0, unplayable = true,
        questItem = true, noReward = true, noUpgrade = true, effects = {}, deckHooks = t.hooks,
        text = "Quest.\n" .. t.clue })
    end
    local id = "quest_" .. t.id
    local ch = { zone = t.zone, event = id, party = t.party, item = isRelic and { relic = t.id } or { card = t.id } }
    if i == 1 then
      ch.goal, ch.reward = { "trial", t.counter or "story", t.need }, { { "transform", s.boon.id } }
    elseif isRelic then
      ch.goal, ch.reward = { "count", t.counter or "story", steps = t.steps }, { { "card", s.rare.id } }
    else
      ch.goal = { "campfire", fight = { s.foe.id }, kind = "elite", cost = t.cost, label = t.action,
        survivors = t.survivors, text = t.campText or ("Lose %d HP. Fight %s."):format(t.cost, s.foe.name) }
      ch.reward = { { "removeItem" }, { "legendary", leg.id } }
    end
    chapters[i] = ch
    ns.Declare.event(id, {
      name = t.title, tier = 0, rarity = "story", node = true, quest = { sid, i },
      speaker = s.speaker, npc = s.npc, scene = t.scene or "camp", text = '"' .. t.line .. '"',
      choices = {
        { label = t.take, outcome = (isRelic and "Relic: " or "Quest card: ") .. t.name .. ".",
          result = t.result, effects = { { "questTake" } } },
        { label = "Decline", outcome = "No class quest this expedition.",
          result = t.decline, effects = { { "questDecline" } } },
      },
    })
  end
  Q.define(sid, { class = s.class, spec = s.spec, order = s.order or 1, npc = s.speaker, name = s.name,
    legendary = leg.id, alternatives = s.alternatives, chapters = chapters })
end

-- Druide farouche. Le premier passage de l'état neutre à une forme ne compte pas.
story({
  class = "druid", spec = "feral", name = "The Borrowed Skin", speaker = "Rowan", npc = "rowan",
  alternatives = { "druid_of_the_claw", "druid_of_the_fang", "druid_of_the_moon" },
  chapters = {
    { zone = "westfall", id = "split_paw", name = "Split Pawprint", title = "Two Sets of Tracks", scene = "ruins",
      line = "My brother left our farm as a bear. Halfway to the river his tracks turned into a cat's. I saved this patch of clay before the rain came.",
      take = "Take the clay", result = "Two sets of claws overlap in the clay.", decline = "Rowan wraps the clay in damp leaves.",
      clue = "Win a fight after switching forms three times.", need = 3,
      hooks = {
        onShift = function(c, _, from) if from then mark(c) end end,
        onHeal = function(c) if c.cls.permanentForm == "tree" then mark(c) end end,
      } },
    { zone = "duskwood", id = "rowan_seed", name = "Rowan Seed", title = "A Voice in the Bark",
      line = "The tracks ended at a tree in Raven Hill. When I pressed my ear to its trunk I heard him ask for this seed.",
      take = "Carry the seed", result = "The seed beats like a tiny heart.", decline = "Rowan buries the seed by the road.",
      clue = "It takes root each time you enter Bear Form. Twelve roots bind a spirit.", steps = { 5, 12 },
      hooks = {
        onShift = function(c, _, from, to) if to == "bear" then mark(c) end end,
        onHeal = function(c) if c.cls.permanentForm == "tree" then mark(c) end end,
      } },
    { zone = "swamp", id = "hollow_bark", name = "Hollow Bark", title = "The Thing Inside",
      line = "My brother came home yesterday. This morning the tree called to me again, in his voice. I stripped away a piece of its face.",
      take = "Take the bark", result = "Something scratches the wood from within.", decline = "Rowan drops the bark into the mire.",
      clue = "Burn the bark at a campfire. Blood draws out the mimic.", action = "Burn the bark", cost = 8 },
  },
  boon = { id = "borrowed_hide", name = "Borrowed Hide", cost = 1, type = "skill", form = "bear",
    effects = { { "absorb", 22 }, { "res", 2 } }, text = "Gain 22 Absorb.\n+2 Frenzy." },
  rare = { id = "root_and_fang", name = "Root and Fang", cost = 1, type = "attack", form = "cat", target = "enemy",
    effects = { { "damage", 8 }, { "absorb", 6 } }, text = "Deal 8.\nGain 6 Absorb.",
    up = { effects = { { "damage", 11 }, { "absorb", 8 } }, text = "Deal 11.\nGain 8 Absorb." } },
  legend = { id = "the_wild_within", name = "The Wild Within",
    text = "Leave Bear, +4 Absorb. Other shifts draw 1. Each once per turn.",
    hooks = { onShift = function(c, src, from, to)
      ns.Druid.track(c, to)
      if not from then return end
      if from == "bear" then
        if once(c, src) then C.gainBlock(c, c.player, 4) end
      elseif c.relicState.wildDraw ~= c.round then
        c.relicState.wildDraw = c.round
        C.drawCards(c, 1)
      end
    end } },
  foe = { id = "bark_mimic", name = "The Hollow Twin", hp = 110,
    moves = {
      hide = { name = "Borrowed Hide", intent = "buff", actions = { { "block", 12 }, { "buff", "force", 1 } } },
      claws = { name = "False Claws", intent = "attack", actions = { { "attack", 6, times = 2 } } },
      roots = { name = "Strangling Roots", intent = "cast", cast = true, actions = { { "attack", 19 }, { "debuff", "demoralized", 1 } } },
    }, pattern = { "claws", "hide", "roots" } },
})

-- Restauration. Le chapitre prête les compagnons et leur sort, même à un
-- Druide qui ne connaît encore aucun soin. Le dernier prêt est réservé au duel.
story({
  class = "druid", spec = "restoration", order = 2, name = "The Ones We Carry", speaker = "Willow", npc = "willow",
  chapters = {
    { zone = "westfall", id = "frayed_collar", name = "Frayed Collar", title = "A Small Shadow", scene = "ruins",
      line = "This cat pulled my boy from a burning barn. Now she limps behind us. Take my collar. It lets you share a little of your strength with her.",
      take = "Tend the cat", result = "The cat follows you. Lifeline replaces your spell during the trial.",
      decline = "Willow lifts the cat into her arms.",
      clue = "Use Lifeline on the cat and win a fight.", need = 1, counter = "partyHeal",
      party = { members = { false, true, false }, spell = "lifeline" } },
    { zone = "duskwood", id = "warden_bell", name = "Warden's Bell", title = "Two at the Crossing",
      line = "The cat found her brother. He is bigger than I remember. Ring this bell when danger comes and the bear will step between you and the blow.",
      take = "Ring the bell", result = "The bear listens. Intercept replaces your spell during the trial.",
      decline = "The pair melt back into the trees.",
      clue = "Have the bear intercept two hits meant for others. Only victories count.",
      steps = { 1, 2 }, counter = "partyGuard", party = { members = { true, true, false }, spell = "grove_intercept", preference = "shooter" } },
    { zone = "wetlands", id = "lost_plume", name = "Lost Plume", title = "One Still Missing",
      line = "The moonkin left this feather by the marsh. Put it in a campfire and all three will come. So will the hunter who set the snare.",
      take = "Take the feather", result = "A distant call answers the rustle of the feather.",
      decline = "Willow watches the last light fade over the marsh.",
      clue = "Call the pack at camp. Keep two alive.", action = "Call the pack", cost = 4, survivors = 2,
      campText = "Lose 4 HP. Defeat the hunter with at least two companions alive.",
      party = { members = { true, true, true }, spell = "lifeline", duel = true } },
  },
  boon = { id = "grove_balm", name = "Grove Balm", cost = 1, type = "skill", form = "tree",
    effects = { { "heal", 12 }, { "absorb", 8 } }, text = "Heal 12.\nGain 8 Absorb." },
  rare = { id = "grove_shelter", name = "Grove Shelter", cost = 1, type = "skill", form = "tree",
    effects = { { "absorb", 5 }, { "apply", "regen", 3, self = true } }, text = "Gain 5 Absorb.\nGain Regen 3",
    up = { effects = { { "absorb", 8 }, { "apply", "regen", 4, self = true } }, text = "Gain 8 Absorb.\nGain Regen 4" } },
  legend = { id = "druid_of_the_grove", name = "Druid of the Grove",
    text = "Lead three allies. Fallen allies return next zone." },
  foe = { id = "grove_poacher", name = "The Snarekeeper", hp = 90, moves = {
      trap = { name = "Spring the Trap", intent = "attack", preference = "predator", actions = { { "attack", 10 } } },
      volley = { name = "Briar Volley", intent = "attack", preference = "sweep", actions = { { "attack", 12 } } },
      shot = { name = "Aimed Shot", intent = "cast", cast = true, preference = "shooter", actions = { { "attack", 12 } } },
    }, pattern = { "trap", "volley", "trap", "shot" } },
})

-- Sort de prêt de la cloche. Une tentative d'interception ne compte que si
-- l'Ours détourne effectivement un coup destiné à un autre membre du groupe.
ns.Cards.grove_intercept = {
  id = "grove_intercept", name = "Intercept", class = "druid", classSpell = true, noReward = true,
  path = "restoration", cost = 0, type = "skill", level = 1, rarity = "basic",
  text = "The bear takes the next hit aimed at another ally.",
  spellRule = "Give the bear 5 Absorb. It takes the next direct hit aimed at another ally this turn. Once per turn.",
  canPlay = function(c) return c.party and not c.party[1].dead and c.cls.bellRound ~= c.round end,
  effects = { { "ringBell" } },
}
ns.Effects.ringBell = function(c)
  c.cls.bellRound = c.round
  ns.Party.block(c, c.party[1], 5)
  ns.Party.guard(c)
end

-- Mage de givre. Seule la durée de Demoralized est prolongée, jamais celle de Stunned.
story({
  class = "mage", spec = "frost", name = "The Thirteenth Bell", speaker = "Elian", npc = "elian",
  chapters = {
    { zone = "westfall", id = "bell_shard", name = "Bell Shard", title = "A Frozen Minute",
      line = "When the clock struck thirteen, the mill stopped and my apprentice vanished. This piece of the bell is still rimed with frost.",
      take = "Take the shard", result = "A faint chime rings inside your pack.", decline = "Elian wraps the shard in wool.",
      clue = "Win a fight after targeting a Frozen enemy with an Attack.", need = 1,
      hooks = { beforeCard = function(c, _, inst, ctx)
        if ctx.def.type == "attack" and C.isFrozen(ctx.target) then mark(c) end
      end } },
    { zone = "duskwood", id = "still_watch", name = "Still Watch", title = "A Clock Without Hands",
      line = "The watchmaker found my apprentice's name engraved inside this case. He's been dead for a century. The engraving is fresh.",
      take = "Wind the watch", result = "A little wheel turns backwards.", decline = "Elian closes the lid.",
      clue = "Each time an enemy gains Demoralized, a minute returns. Recover thirteen minutes.", steps = { 6, 13 },
      hooks = { onStatusApplied = function(c, _, unit, id, n)
        if unit.side == "enemy" and id == "demoralized" and n > 0 then mark(c) end
      end } },
    { zone = "wetlands", id = "last_chime", name = "Last Chime", title = "The Missing Hour", scene = "ruins",
      line = "I can see the boy in the ice under the bridge. Something stands between us, keeping time with its staff. Here is the rest of the bell.",
      take = "Take the bell", result = "The clapper swings on its own.", decline = "Elian waits beside the bridge.",
      clue = "Ring it at a campfire. The keeper takes its toll in blood.", action = "Ring the bell", cost = 3 },
  },
  boon = { id = "stolen_minute", name = "Stolen Minute", cost = 0, type = "skill", school = "frost",
    effects = { { "mana", 2 }, { "draw", 2 } }, text = "+2 mana.\nDraw 2." },
  rare = { id = "bell_of_rime", name = "Bell of Rime", cost = 1, type = "attack", school = "frost", target = "enemy",
    effects = { { "damage", 7 }, { "apply", "demoralized", 2 } }, text = "Deal 7.\nApply Demoralized 2 ⌛",
    up = { effects = { { "damage", 10 }, { "apply", "demoralized", 2 } }, text = "Deal 10.\nApply Demoralized 2 ⌛" } },
  legend = { id = "eternal_winter", name = "Eternal Winter",
    text = "Frost adds +1 Demoralized.\nAttacks deal 2 more to Frozen foes.",
    hooks = {
      apply = function(c, src, n, id, t, d)
        if id == "demoralized" and d and d.school == "frost" and n > 0 then return n + 1 end
        return n
      end,
      damage = function(c, src, v, t, d)
        if d and d.type == "attack" and C.isFrozen(t) then return v + 2 end
        return v
      end,
    } },
  foe = { id = "hour_keeper", name = "The Hour Keeper", hp = 72,
    moves = {
      slow = { name = "Lost Second", intent = "debuff", actions = { { "attack", 8 }, { "debuff", "demoralized", 2 } } },
      toll = { name = "Midnight Toll", intent = "cast", cast = true, actions = { { "attack", 16 } } },
      frost = { name = "Ice Mirror", intent = "attack", actions = { { "block", 6 }, { "attack", 8 } } },
    }, pattern = { "slow", "toll", "frost" } },
})

story({
  class = "warrior", spec = "protection", name = "The Last Watch", speaker = "Sergeant Vale", npc = "vale",
  chapters = {
    { zone = "westfall", id = "dented_boss", name = "Dented Shield Boss", title = "The Empty Post",
      line = "At dawn we found seven shields in the dirt. All the dents were on the inside. If you take this one, keep your ear to the metal.",
      take = "Take the shield boss", result = "You hear a fist pounding against iron.", decline = "Vale stacks the shields.",
      clue = "Win a fight after fully absorbing two hits.", need = 2,
      hooks = { afterHit = function(c, _, e, loss, absorbed) if loss == 0 and absorbed > 0 then mark(c) end end } },
    { zone = "duskwood", id = "watch_badge", name = "Watch Badge", title = "Roll Call",
      line = "The names of my missing soldiers appeared on this badge. There is room for one more. I know whose name belongs there.",
      take = "Pin on the badge", result = "The metal warms against your chest.", decline = "Vale pins it to his own coat.",
      clue = "Every blow you absorb leaves a mark. Stand firm through 80 damage.", steps = { 35, 80 },
      hooks = { afterHit = function(c, _, e, loss, absorbed) if absorbed > 0 then mark(c, absorbed) end end } },
    { zone = "swamp", id = "watch_standard", name = "Torn Standard", title = "Orders From the Dead",
      line = "The men are trapped inside their armor. Their old commander still has them on watch. I need someone to relieve him.",
      take = "Raise the standard", result = "A distant voice calls your name.", decline = "Vale folds the standard.",
      clue = "Plant it beside a campfire. Pay in blood to challenge the commander.", cost = 9, action = "Stand watch" },
  },
  boon = { id = "last_bastion", name = "Last Bastion", type = "skill", cost = 0,
    effects = { { "absorb", 24 } }, text = "Gain 24 Absorb." },
  rare = { id = "watch_relief", name = "Relief Guard", type = "skill", cost = 1,
    effects = { { "absorb", 9 }, { "res", 2 } }, text = "Gain 9 Absorb.\n+2 Rage.",
    up = { effects = { { "absorb", 13 }, { "res", 2 } }, text = "Gain 13 Absorb.\n+2 Rage." } },
  legend = { id = "immovable_object", name = "The Immovable Object",
    text = "Start with 8 Absorb. Keep up to 10. Fully blocked hits give 1 Rage.",
    hooks = {
      onCombatStart = function(c) C.gainBlock(c, c.player, 8) end,
      blockKeep = function(c, _, v) return math.max(v, 10) end,
      afterHit = function(c, _, e, loss, absorbed)
        if loss == 0 and absorbed > 0 then C.gainRes(c, 1, "guard") end
      end,
    } },
  foe = { id = "hollow_captain", name = "The Hollow Captain", hp = 112,
    moves = {
      drill = { name = "Shield Drill", intent = "attack", actions = { { "attack", 6, times = 2 }, { "block", 7 } } },
      breach = { name = "Breach", intent = "debuff", actions = { { "attack", 8 }, { "debuff", "armor_broken", 1 } } },
      charge = { name = "Final Charge", intent = "cast", cast = true, actions = { { "attack", 20 } } },
    }, pattern = { "drill", "breach", "charge" } },
})

story({
  class = "priest", spec = "shadow", name = "A Prayer in Reverse", speaker = "Sister Meriel", npc = "meriel",
  chapters = {
    { zone = "westfall", id = "backward_prayer", name = "Reversed Prayer", title = "The Wrong Voice", scene = "ruins",
      line = "The congregation went silent at the last verse. A voice under the floor finished it for us. This is what I heard.",
      take = "Read the verse", result = "The ink runs from right to left.", decline = "Meriel closes her hymnal.",
      clue = "Win a fight after playing both Holy and Shadow cards in one turn.", need = 1,
      hooks = { onCardCommitted = function(c)
        if c.turn.bySchool.holy and c.turn.bySchool.shadow then mark(c) end
      end } },
    { zone = "duskwood", id = "hushed_bell", name = "Silent Bell", title = "The Stolen Choir",
      line = "I can hear every missing voice inside this bell. One of them is mine. You can hear me speaking, but my lips haven't moved.",
      take = "Take the bell", result = "A whisper follows your pulse.", decline = "Meriel holds the bell against her heart.",
      clue = "It rings each time you gain Insanity. Gather eight points in all.", steps = { 3, 8 },
      hooks = { onResource = function(c, _, n) if n > 0 then mark(c, n) end end } },
    { zone = "swamp", id = "final_verse", name = "Final Verse", title = "The Eighth Voice",
      line = "Seven voices belong to my choir. The eighth belongs to the thing that took them. It has written a verse for you.",
      take = "Take the verse", result = "Your own handwriting covers the page.", decline = "Meriel tears the page in half.",
      clue = "Sing it beside a campfire. The eighth voice demands blood.", cost = 5, action = "Sing the verse" },
  },
  boon = { id = "chorus_of_dusk", name = "Dusk Chorus", type = "skill", cost = 1, school = "shadow",
    effects = { { "apply", "pain", 8, all = true }, { "res", 3 } }, text = "+3 Insanity.\nApply DoT 8 to all" },
  rare = { id = "echoing_prayer", name = "Echoing Prayer", type = "skill", cost = 1, school = "shadow",
    effects = { { "absorb", 8 }, { "res", 2 } }, text = "Gain 8 Absorb.\n+2 Insanity.",
    up = { effects = { { "absorb", 11 }, { "res", 3 } }, text = "Gain 11 Absorb.\n+3 Insanity." } },
  legend = { id = "surrender_to_madness", name = "Surrender to Madness",
    text = "Start with SWP+.\nFirst Shadow each turn, -1 HP, +1 mana, draw 1.",
    hooks = { onTurnStart = function(c)
        if c.round == 1 then C.addCard(c, "sw_pain", "hand", { up = 1 }) end
      end,
      onCardCommitted = function(c, src, inst, d)
        local p = c.player
        if d.school == "shadow" and p.hp >= 2 and once(c, src) then
          C.loseHp(c, 1, src.id)
          p.mana = p.mana + 1
          C.drawCards(c, 1)
        end
      end } },
  foe = { id = "eighth_voice", name = "The Eighth Voice", hp = 94,
    moves = {
      hymn = { name = "Broken Hymn", intent = "debuff", actions = { { "attack", 6 }, { "debuff", "pain", 3 } } },
      echo = { name = "Echo", intent = "attack", actions = { { "attack", 4, times = 3 } } },
      hush = { name = "Silence", intent = "cast", cast = true, actions = { { "attack", 17 } } },
    }, pattern = { "hymn", "echo", "hush" } },
})

story({
  class = "rogue", spec = "assassination", name = "The Silent Ledger", speaker = "Nell", npc = "nell",
  chapters = {
    { zone = "westfall", id = "blank_contract", name = "Blank Contract", title = "A Name in Wax",
      line = "Somebody paid me to deliver this contract to you. Blank page, real gold. I've seen worse offers.",
      take = "Break the seal", result = "Two fine cuts appear on the paper.", decline = "Nell pockets the contract.",
      clue = "Win a fight after parrying twice.", need = 2, hooks = { onParry = function(c) mark(c) end } },
    { zone = "duskwood", id = "venom_vial", name = "Glass Vial", title = "Invisible Ink",
      line = "The page is covered in names now. Yours is next to mine. This vial held the ink. I think we can make it talk.",
      take = "Take the vial", result = "A green bead rolls across the glass.", decline = "Nell replaces the stopper.",
      clue = "The ink returns as you earn Combo. Collect thirty points in all.", steps = { 12, 30 },
      hooks = { onResource = function(c, _, n) if n > 0 then mark(c, n) end end } },
    { zone = "swamp", id = "spider_seal", name = "Spider Seal", title = "The Last Signature",
      line = "Every name in that ledger belongs to someone the Widow betrayed. The seal is hers. Send it back and she'll come to collect.",
      take = "Take the seal", result = "The wax twitches between your fingers.", decline = "Nell grinds the wax into the mud.",
      clue = "Melt it over a campfire with a drop of blood.", cost = 7, action = "Melt the seal" },
  },
  boon = { id = "widows_ink", name = "Widow's Ink", type = "skill", cost = 0,
    effects = { { "apply", "pain", 7, all = true, icon = "poison" } }, text = "Apply DoT 7 to all" },
  rare = { id = "green_signature", name = "Green Signature", type = "attack", cost = 1, target = "enemy",
    effects = { { "damage", 5 }, { "apply", "pain", 4, icon = "poison" } }, text = "Deal 5.\nApply DoT 4",
    up = { effects = { { "damage", 7 }, { "apply", "pain", 5, icon = "poison" } }, text = "Deal 7.\nApply DoT 5" } },
  legend = { id = "last_whisper", name = "The Last Whisper",
    text = "First Attack each turn adds DoT 3.\nDeaths spread up to 5 DoT to all.",
    hooks = {
      beforeCard = function(c, src, inst, ctx)
        if ctx.def.type == "attack" and ctx.target and not ctx.target.dead and once(c, src) then
          C.applyStatus(c, ctx.target, "pain", 3, "poison")
        end
      end,
      onEnemyDeath = function(c, src, dead)
        local n = math.min(5, dead.st.pain or 0)
        if n > 0 then
          for _, e in ipairs(c.enemies) do if not e.dead then C.applyStatus(c, e, "pain", n, "poison") end end
        end
      end,
    } },
  foe = { id = "ledger_widow", name = "The Ledger Widow", hp = 102,
    moves = {
      stab = { name = "Pinprick", intent = "attack", actions = { { "attack", 4, times = 3 } } },
      ink = { name = "Spilled Ink", intent = "debuff", actions = { { "debuff", "pain", 4 }, { "block", 8 } } },
      fang = { name = "Fang", intent = "attack", actions = { { "attack", 17 } } },
    }, pattern = { "stab", "ink", "fang" } },
})

story({
  class = "hunter", spec = "beast_mastery", name = "The Third Whistle", speaker = "Bram", npc = "bram",
  chapters = {
    { zone = "westfall", id = "twin_whistle", name = "Split Whistle", title = "A Distant Answer",
      line = "One note for the hound, two to call her home. Yesterday I heard a third note from the fields. She's been missing ever since.",
      take = "Try the whistle", result = "Your companion pricks up its ears.", decline = "Bram calls again.",
      clue = "Win a fight with five pet attacks.", need = 5, hooks = { onPetAttack = function(c) mark(c) end } },
    { zone = "duskwood", id = "silver_collar", name = "Silver Collar", title = "The Empty Collar",
      line = "I found her collar fastened around a fence post. Listen closely. You can still hear her running.",
      take = "Carry the collar", result = "The silver links rattle in time with your steps.", decline = "Bram knots it to his belt.",
      clue = "Twenty points of Frenzy will wake the silver hound.", steps = { 8, 20 },
      hooks = { onResource = function(c, _, n) if n > 0 then mark(c, n) end end } },
    { zone = "swamp", id = "bone_reed", name = "Bone Reed", title = "The Pack Thief",
      line = "The black wolf learned to imitate our calls through this reed. My hound broke it loose. Help me bring the rest of the pack home.",
      take = "Take the reed", result = "The pack is waiting for a signal.", decline = "Bram whistles for his hound.",
      clue = "Sound the third note at a campfire. Its echo costs blood.", cost = 8, action = "Call the pack" },
  },
  boon = { id = "pack_rally", name = "Pack Rally", type = "skill", cost = 0,
    effects = { { "res", 5 }, { "draw", 2 } }, text = "+5 Frenzy.\nDraw 2." },
  rare = { id = "silver_trail", name = "Silver Trail", type = "skill", cost = 1,
    effects = { { "res", 2 }, { "absorb", 8 } }, text = "+2 Frenzy.\nGain 8 Absorb.",
    up = { effects = { { "res", 3 }, { "absorb", 11 } }, text = "+3 Frenzy.\nGain 11 Absorb." } },
  legend = { id = "pack_echo", name = "Echo of the Pack",
    text = "Pet strikes on first Attack after a Skill each turn.\nSolo draws 1, +2 Frenzy.",
    hooks = { onCardPlayed = function(c, src, inst, ctx)
      if ctx.def.type == "attack" and c.turn.byType.skill and once(c, src) then
        ns.Effects.packEcho(c)
        if ns.Hunter.petPresent(c) then ns.Hunter.petAttack(c, "pack")
        else C.drawCards(c, 1); C.gainRes(c, 2, "pack") end
      end
    end } },
  foe = { id = "pack_thief", name = "The Pack Thief", hp = 108,
    moves = {
      bite = { name = "Bite", intent = "attack", actions = { { "attack", 13 } } },
      howl = { name = "Stolen Call", intent = "buff", actions = { { "buff", "force", 2 }, { "block", 8 } } },
      rush = { name = "Pack Rush", intent = "attack", actions = { { "attack", 4, times = 3 } } },
    }, pattern = { "bite", "howl", "rush" } },
})

-- Un second récit pour le Démoniste. Sa légendaire modifie les cartes et le sort de classe.
story({
  class = "warlock", spec = "demonology", order = 2, name = "A Choir of Cinders",
  speaker = "Pip the Collector", npc = "pip",
  chapters = {
    { zone = "westfall", id = "cinder_egg", name = "Cinder Egg", title = "A Warm Pocket",
      line = "I bought a dozen eggs at the market. Eleven hatched into chickens. This one asked to see my contract.",
      take = "Take the egg", result = "A small voice asks about wages.", decline = "Pip and the egg resume negotiations.",
      clue = "Pay six HP with cards in a single victory.", need = 6,
      hooks = { onPayHp = function(c, _, n) mark(c, n) end } },
    { zone = "duskwood", id = "cinder_roll", name = "Tiny Paybook", title = "The Union",
      line = "Your little friend has brought his cousins. They want a cut of every soul that comes through here. Could you keep the books?",
      take = "Keep the books", result = "Thirty tiny hands reach for your pen.", decline = "Pip sighs and starts counting again.",
      clue = "Record twelve Soul Shards as you earn them.", steps = { 5, 12 },
      hooks = { onResource = function(c, _, n) if n > 0 then mark(c, n) end end } },
    { zone = "swamp", id = "cinder_contract", name = "Infernal Writ", title = "Breach of Contract",
      line = "The foreman claims every imp in the brood. They asked me to name a champion. I may have volunteered you.",
      take = "Sign the writ", result = "The imps break into cheers.", decline = "Pip crosses out your name.",
      clue = "Feed the writ to a campfire. Sign the challenge in blood.", cost = 10, action = "Call the foreman" },
  },
  boon = { id = "imp_riot", name = "Imp Riot", type = "attack", school = "fire", cost = 1,
    effects = { { "damage", 14, all = true }, { "res", 2 } }, text = "Deal 14 to all.\n+2 Soul Shards." },
  rare = { id = "infernal_payday", name = "Infernal Payday", type = "skill", school = "shadow", cost = 1,
    effects = { { "res", 2 }, { "draw", 1 } }, text = "+2 Soul Shards.\nDraw 1.",
    up = { effects = { { "res", 2 }, { "draw", 2 } }, text = "+2 Soul Shards.\nDraw 2." } },
  legend = { id = "legion_call", name = "Legion's Call",
    text = "Start with 2 Imps.\nDoT cards call Imps.\nUse Implosion.",
    hooks = { onCombatStart = function(c) c.cls.imps = 2 end,
      onTurnEnd = function(c) ns.Warlock.impVolley(c) end } },
  foe = { id = "fel_foreman", name = "The Fel Foreman", hp = 114,
    moves = {
      collect = { name = "Collect Dues", intent = "attack", actions = { { "attack", 11 }, { "block", 6 } } },
      lash = { name = "Lash", intent = "attack", actions = { { "attack", 5, times = 3 } } },
      dismiss = { name = "Mass Dismissal", intent = "cast", cast = true, actions = { { "attack", 22 } } },
    }, pattern = { "collect", "lash", "dismiss" } },
})

-- Les autres récits emploient les mêmes conventions de récompense.
ns.Quest.story = story
