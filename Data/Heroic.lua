-- Réactions des sept boss. Les techniques reposent sur les actions de combat
-- ordinaires et les règles locales de chaque zone.
local _, ns = ...
local Combat, H = ns.Combat, ns.Heroic

ns.Enemies.defias_sapper = {
  name = "Defias Sapper", minion = true, hp = 16,
  moves = {
    fuse = { name = "Light the Fuse", intent = "cast", cast = true,
      actions = { { "attack", 9 } } },
    smoke = { name = "Smoke Screen", intent = "defend", actions = { { "block_boss", 6 } } },
  },
  pattern = { "fuse", "smoke" },
}

-- Le miroir emprunte la nature de la légendaire équipée, jamais ses crochets.
-- Pas de relance du sort, ni de dépense supplémentaire de ressources du joueur.
local mirrors = {
  drain = { line = "Drain 7", heal = true },
  guard = { line = "8 Absorb", action = { "block", 8 } },
  life = { line = "Heal 5", action = { "heal_self", 5 } },
  bone = { line = "Raise bone", action = { "summon", "bone_construct", max = 1 } },
  strike = { line = "Strike 4", action = { "attack", 4 } },
}
local echoes = {
  druid_of_the_claw = "guard", immovable_object = "guard", golden_thread = "guard",
  eternal_winter = "guard", last_snare = "guard",
  druid_of_the_grove = "drain", unanswered_prayer = "life", red_tempo = "life",
  everlasting_affliction = "life", surrender_to_madness = "life",
  legion_call = "bone", pack_echo = "bone", shadow_behind = "bone",
}

local function living(c, id)
  local n = 0
  for _, other in ipairs(c.enemies) do
    if not other.dead and other.id == id then n = n + 1 end
  end
  return n
end

function H.mirror(c, e)
  if e.mem.phase ~= 1 or not c.legendary or not c.spell then return end
  return mirrors[echoes[c.legendary.id] or "strike"]
end

function H.shadowHit(c, e)
  if e.mem.phase == 2 then return 6 + 2 * living(c, "bone_construct") end
  return 9
end

local function warded(e) return (e.st.unholy_shield or 0) > 0 end
local function reward(c, label)
  ns.ZoneRule.float(c, "player", label, "healText")
end

-- Une réaction sur engagement précède la résolution de la carte, même un piège ou
-- une incantation. Les copies et résolutions différées ne la déclenchent pas.
H.rules = {
  westfall = {
    boss = "vancleef", name = "Ambush",
    text = "Before your third card each turn, VanCleef strikes for 5 base damage. The first strike calls a Sapper. Kill him to end Ambush.",
    every = 3,
    trigger = function(c, d, e, z) return not z.disarmed end,
    react = function(c, e, z)
      Combat.enemyAction(c, e, { "attack", 5 })
      if not c.result and not e.dead and not z.called then
        z.called = Combat.spawn(c, "defias_sapper", e) ~= nil
      end
    end,
    death = function(c, e, z, dead)
      if dead.id == "defias_sapper" then
        z.disarmed = true
        reward(c, "Ambush foiled!")
      end
    end,
  },
  duskwood = {
    boss = "morbent_fel", name = "Plague Script",
    text = "Unholy Shield grants 6 Absorb each turn and curses your second Skill with Fevered Plague. Use Morbent's Bane first. Interrupt the recast.",
    every = 2, cardType = "skill",
    start = function(c, e)
      if not warded(e) then return false end
      Combat.gainBlock(c, e, 6)
    end,
    trigger = function(c, d, e) return warded(e) end,
    react = function(c, e) Combat.enemyAction(c, e, { "curse", "fevered_plague", to = "hand" }) end,
  },
  wetlands = {
    boss = "nekrosh", name = "Blood Oath",
    text = "Each living ally grants Nek'rosh 5 Absorb at the start of your turn. Killing his last ally breaks his armor for one turn.",
    start = function(c, e)
      local n = #Combat.aliveEnemies(c) - 1
      if n < 1 then return false end
      Combat.gainBlock(c, e, n * 5)
    end,
    death = function(c, e)
      if #Combat.aliveEnemies(c) == 1 then
        Combat.applyStatus(c, e, "armor_broken", 1)
        reward(c, "Oath broken!")
      end
    end,
  },
  stranglethorn = {
    boss = "jindo", name = "Twisted Offering",
    text = "Before your third card, Jin'do Hexes the most expensive card left in hand. Play Hexed as one of the first three to stop him this turn.",
    every = 3,
    prepare = function(c, e, z, d)
      if d.id == ns.Stranglethorn.HEXED and c.turn.played <= 3 and z.offering ~= c.round then
        z.offering = c.round
        reward(c, "Offering accepted!")
      end
    end,
    trigger = function(c, d, e, z) return z.offering ~= c.round and #c.hand > 0 end,
    react = function(c, e) ns.Stranglethorn.hexNow(c, e) end,
  },
  swamp = {
    boss = "somnus", name = "Nightmare",
    text = "Your third card costs 5 HP while Somnus sleeps. Wake him or kill a Dreaming Whelp first to keep him asleep and avoid the cost this turn.",
    every = 3,
    death = function(c, e, z, dead)
      if dead.id == "somnus_whelp" and ns.Swamp.asleep(e) and c.turn.played < 3 and z.dream ~= c.round then
        z.dream = c.round
        reward(c, "Sweet dreams")
      end
    end,
    trigger = function(c, d, e, z) return z.dream ~= c.round and ns.Swamp.asleep(e) end,
    react = function(c) Combat.loseHp(c, 5, "nightmare") end,
  },
  steppes = {
    boss = "grark_lorkrub", name = "Flashpoint",
    text = "Every fourth card each turn advances Wildfire by 1, or adds 2 Blaze if lit. Kill an Ember Worg to cancel the next Flashpoint this turn.",
    every = 4, repeatable = true,
    death = function(c, e, z, dead)
      if dead.id == "ember_worg" and z.doused ~= c.round then
        z.doused = c.round
        reward(c, "Firebreak ready")
      end
    end,
    trigger = function(c, d, e, z)
      if z.doused == c.round then z.doused = nil return false end
      return true
    end,
    react = function(c, e) ns.Wildfire.stoke(c, 1, e) end,
  },
  blackrock = {
    boss = "nefarian", name = "Shadow Echo",
    text = "Repeat a card type in a row to trigger a strike for 9 once per turn. At 75% he mirrors your legendary spell instead (Grove: first direct heal). At 25% the strike returns for 6 plus 2 per Bone Construct.",
    phase = function(c, e, z)
      -- Le coup qui change la phase ne déclenche jamais la réaction suivante.
      z.last, z.crossed = nil, c.fxId
    end,
    spell = function(c, e, z)
      local mirror = H.mirror(c, e)
      if not mirror or mirror.heal or z.echo == c.round or (z.crossed and c.fxId and z.crossed >= c.fxId) then return end
      if mirror == mirrors.bone and living(c, "bone_construct") > 0 then return end
      z.echo = c.round
      Combat.enemyAction(c, e, mirror.action)
      return true
    end,
    heal = function(c, e, z)
      if H.mirror(c, e) ~= mirrors.drain or z.echo == c.round then return end
      if z.crossed and c.fxId and z.crossed >= c.fxId then return end
      z.echo = c.round
      local n = Combat.loseHp(c, 7, "mirror")
      if not c.result then Combat.heal(c, e, n) end
      return true
    end,
    trigger = function(c, d, e, z)
      if H.mirror(c, e) then return false end
      local repeatType = z.last == d.type
      z.last = d.type
      return repeatType and z.echo ~= c.round
    end,
    react = function(c, e, z)
      z.echo = c.round
      Combat.enemyAction(c, e, { "attack", H.shadowHit(c, e) })
    end,
  },
}
