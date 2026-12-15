-- Rencontres des routes. Les variantes sont assemblées à l'entrée du combat,
-- jamais ajoutées aux tableaux historiques (reprises et relectures).
local _, ns = ...
local C, R = ns.Combat, ns.Roads
local function move(name, intent, ...)
  return { name = name, intent = intent, cast = intent == "cast" or nil, actions = { ... } }
end
local function hit(name, n, times, kick)
  return move(name, "attack", { "attack", n, times = times, interrupts = kick })
end
local function enemy(id, name, model, hp, hint, moves, extra)
  local def = extra or {}
  def.name, def.hp, def.modelSource, def.roadHint = name, hp, model, hint
  def.moves, def.pattern = {}, {}
  for i, m in ipairs(moves) do
    local key = "move" .. i
    def.moves[key], def.pattern[i] = m, key
  end
  if def.ai then def.pattern = nil end
  assert(not ns.Enemies[id], id)
  ns.Enemies[id] = def
end
local function allies(c, self, fn)
  for _, e in ipairs(c.enemies) do
    if not e.dead and e ~= self then fn(c, e) end
  end
end
local function guard(n)
  return function(c, self) allies(c, self, function(c, e) C.gainBlock(c, e, n) end) end
end
local function vengeance(n)
  return function(c, self) C.applyStatus(c, self, "force", n) end
end

-- Marche de l'Ouest : interrompre le signal ou tuer l'escorte avant qu'il sonne.
enemy("field_bugler", "Defias Bugler", "sorcerer", 16,
  "The opening signal gives the whole group Strength. Interrupt it or thin the ranks.", {
  move("Rallying Call", "cast", { "buff_allies", "force", 2 }),
  hit("Hilt Strike", 5), hit("Quick Cut", 3, 2),
})
enemy("hedge_warden", "Hedge Warden", "bandit", 27,
  "Leaves 7 Absorb on each survivor when killed. Save him for last.", {
  hit("Hook", 6), move("Brace", "defend", { "block", 8 }), hit("Shove", 8, nil, true),
}, { onDeath = guard(7) })
R.groups.westfall = {
  easy = { { "field_bugler", "murloc" }, { "hedge_warden" } },
  normal = { { "field_bugler", "hedge_warden" }, { "field_bugler", "gnoll", "murloc" },
    { "hedge_warden", "mystic" } },
  elite = { { "hedge_warden", "field_bugler", "bandit" } },
}

-- Bois de la Pénombre : éviter les dégâts dispersés ou couper une incantation.
enemy("grave_lantern", "Grave Lantern", "shadow_weaver", 18,
  "Each ally lost gives it 2 Strength. Its third move hits three times.", {
  hit("Cold Light", 4), move("Last Rites", "cast", { "debuff", "pain", 3 }), hit("Flicker", 2, 3),
}, { onAllyDeath = vengeance(2) })
enemy("hollow_hound", "Hollow Hound", "vile_fang", 30,
  "Below half HP it alternates a draining bite with a quick snap. Finish it in one turn.", {
  hit("Snap", 7), move("Drain", "attack", { "attack", 9 }, { "heal_self", 7 }),
}, { ai = function(_, e) return e.hp * 2 < e.maxHp and e.mem.last ~= "move2" and "move2" or "move1" end })
R.groups.duskwood = {
  easy = { { "grave_lantern", "pygmy_spider" }, { "hollow_hound" } },
  normal = { { "grave_lantern", "hollow_hound" }, { "grave_lantern", "pygmy_spider", "pygmy_spider" },
    { "hollow_hound", "plague_spreader" } },
  elite = { { "grave_lantern", "hollow_hound", "rotted_one" } },
}

-- Paluns : rompre un cycle de soins ou percer une carapace.
enemy("reed_singer", "Reed Singer", "mosshide_mystic", 17,
  "Channels a group heal on turn two. Focus one target or interrupt the song.", {
  hit("Reed Dart", 5), move("Spring Chorus", "cast", { "heal_allies", 9 }), hit("Shell Cut", 6),
})
enemy("silt_snapper", "Silt Snapper", "wetlands_crocolisk", 31,
  "Armors up before a heavy bite. Prepare your defense while its shell is up.", {
  move("Bury", "defend", { "block", 11 }), hit("Ambush", 13), hit("Tail Lash", 5),
})
R.groups.wetlands = {
  easy = { { "reed_singer", "bluegill_raider" }, { "silt_snapper" } },
  normal = { { "reed_singer", "silt_snapper" }, { "reed_singer", "mosshide_brute", "bluegill_raider" },
    { "silt_snapper", "mottled_screecher" } },
  elite = { { "reed_singer", "silt_snapper", "wetlands_crocolisk" } },
}

-- Strangleronce : le tambour récompense la première mise à mort ; le traqueur guette les sorts.
enemy("vine_drummer", "Vine Drummer", "bloodscalp_witch_doctor", 22,
  "Its death grants you 8 Absorb. Time the final blow before a heavy hit.", {
  move("War Beat", "buff", { "buff_allies", "force", 1 }), hit("Drumsticks", 3, 2), hit("Rebound", 6),
}, { onDeath = function(c) C.gainBlock(c, c.player, 8) end })
enemy("canopy_stalker", "Canopy Stalker", "shadowmaw_panther", 34,
  "Its first double strike can interrupt a Cast. Shield both hits or wait for the pounce.", {
  hit("Rake", 4, 2, true), hit("Pounce", 9), move("Vanish", "defend", { "block", 10 }),
})
R.groups.stranglethorn = {
  easy = { { "vine_drummer", "lashtail_raptor" }, { "canopy_stalker" } },
  normal = { { "vine_drummer", "canopy_stalker" }, { "vine_drummer", "bloodscalp_headhunter" },
    { "canopy_stalker", "skullsplitter_mystic" } },
  elite = { { "vine_drummer", "canopy_stalker", "mistvale_gorilla" } },
}

-- Marais : punition des dégâts en plusieurs coups et fenêtre de dissipation.
enemy("peat_husk", "Peat Husk", "swampwalker", 38,
  "After taking HP damage, gains 2 Absorb. Prefer a single heavy blow.", {
  hit("Root Slam", 8), move("Entangle", "attack", { "attack", 5 }, { "debuff", "demoralized", 1 }),
  hit("Crush", 11),
}, { onDamaged = function(c, e, loss) if loss > 0 and e.hp > 0 then C.gainBlock(c, e, 2) end end })
enemy("mist_caller", "Mist Caller", "marsh_oracle", 27,
  "A veil protects every enemy on turn two. Stop the Cast to keep attacking.", {
  hit("Briar", 6), move("Veil of Mist", "cast", { "block_allies", 10 }), hit("Sting", 4, 2),
})
R.groups.swamp = {
  easy = { { "peat_husk" }, { "marsh_inkspewer", "mist_caller" } },
  normal = { { "peat_husk", "mist_caller" }, { "peat_husk", "lost_one_muckdweller" },
    { "sawtooth_crocolisk", "mist_caller" } },
  elite = { { "peat_husk", "green_scalebane", "mist_caller" } },
}

-- Steppes : se couvrir avant de tuer le porteur de braises.
enemy("ember_carrier", "Ember Carrier", "flamekin_torcher", 17,
  "On death, gives you 2 Pain. Keep a way to cleanse it or kill it last.", {
  hit("Scorch", 6), move("Unstable Flame", "cast", { "attack", 13 }), hit("Spark", 5),
}, { onDeath = function(c) C.applyStatus(c, c.player, "pain", 2) end })
enemy("slag_mauler", "Slag Mauler", "firegut_brute", 36,
  "Breaks armor before its double strike. Save Absorb for the second turn.", {
  move("Dent", "attack", { "attack", 4 }, { "debuff", "armor_broken", 1 }),
  hit("Hammerfall", 6, 2), move("Cool Off", "defend", { "block", 9 }),
})
R.groups.steppes = {
  easy = { { "ember_carrier", "blackrock_worg" }, { "slag_mauler" } },
  normal = { { "ember_carrier", "slag_mauler" }, { "ember_carrier", "blackrock_soldier", "flamekin_torcher" },
    { "slag_mauler", "black_wyrmkin" } },
  elite = { { "ember_carrier", "slag_mauler", "firegut_brute" } },
}

-- Pic : compter les coups avant la salve et interrompre les renforts.
enemy("vault_sentinel", "Vault Sentinel", "anvilrage_guardsman", 39,
  "Every third hit to its HP grants 2 Strength. Avoid feeding it small hits.", {
  hit("Shield Bash", 8, nil, true), hit("Barrage", 3, 3), hit("Cleaver", 10),
}, { onDamaged = function(c, e, loss)
  if e.hp <= 0 or loss <= 0 then return end
  e.mem.hits = (e.mem.hits or 0) + 1
  if e.mem.hits % 3 == 0 then C.applyStatus(c, e, "force", 2) end
end })
enemy("brood_whistler", "Brood Whistler", "firebrand_pyromancer", 25,
  "Calls a whelp on turn two. Interrupt the whistle to keep the room clear.", {
  hit("Brand", 6), move("High Whistle", "cast", { "summon", "rookery_whelp", count = 1 }),
  hit("Blister", 4, 2),
})
R.groups.blackrock = {
  easy = { { "vault_sentinel" }, { "brood_whistler", "rookery_whelp" } },
  normal = { { "vault_sentinel", "brood_whistler" }, { "vault_sentinel", "anvilrage_medic" },
    { "brood_whistler", "firebrand_grunt" } },
  elite = { { "vault_sentinel", "brood_whistler", "blazing_fireguard" } },
}

-- Trois passages. Le nom et le texte des deux reliques sont résolus sur une
-- copie lors de la lecture des réponses, jamais dans la définition partagée.
local function secret(zone, sceneId, name, text, group, escort, mythicText)
  ns.Enemies[group[1]].elite = true
  local base = ns.Events[sceneId]
  local id = "secret_" .. zone
  R.secrets[zone] = { event = id, group = group, name = name, escort = escort,
    mythic = { group[1], group[2], escort } }
  ns.Declare.event(id, {
    node = true, secret = true, zone = zone, tier = 0, name = name, speaker = base.speaker, npc = base.npc, scene = base.scene,
    mythicText = mythicText,
    text = text .. " Choose a relic to claim on victory, or stay on the road.",
    choices = {
      { label = "First relic", outcome = "Defeat the guardian.", effects = { { "secret", 1 } } },
      { label = "Second relic", outcome = "Defeat the guardian.", effects = { { "secret", 2 } } },
      { label = "Stay on the road", outcome = "Keep the original fight.", effects = { { "secret", 3 } } },
    },
  })
end
-- La lumière est vérifiée à chaque prévision et de nouveau à la frappe.
-- Éteindre la lanterne fait tomber le bonus, mais déclenche la vengeance.
local function lanternLight(c)
  if ns.ZoneRule.active(c, "mythic") then
    for _, e in ipairs(c.enemies) do
      if not e.dead and e.id == "grave_lantern" then return 7 end
    end
  end
  return 0
end
enemy("bell_keeper", "The Bell Keeper", "morladim", 74,
  "Gains 3 Strength per fallen ally. Interrupt the toll. Mythic: +7 per hit while the lantern burns.", {
  move("Grave Cut", "attack", { "attack", 7, bonus = lanternLight }),
  move("Midnight Toll", "cast", { "attack", 15, bonus = lanternLight }),
  move("Echo", "attack", { "attack", 4, times = 2, bonus = lanternLight }),
}, { onAllyDeath = vengeance(3) })
secret("duskwood", "scarlet_raven_tavern", "The Silent Belfry",
  "A stair under the tavern leads to the Bell Keeper. Break his lantern and he grows stronger.",
  { "bell_keeper", "grave_lantern" }, "hollow_hound",
  "The lantern adds 7 to each of the Bell Keeper's hits. Each fallen ally gives him 3 Strength. Choose a relic to win or stay on the road.")

enemy("pit_champion", "The Red Champion", "bloodscalp_headhunter", 95,
  "The drummer's death grants 8 Absorb. Time it for the champion's triple strike.", {
  move("Challenge", "debuff", { "debuff", "armor_broken", 1 }), hit("Three Thorns", 5, 3),
  hit("Pommel", 9, nil, true), move("Salute", "defend", { "block", 10 }),
})
secret("stranglethorn", "hexed_partner", "The Sunken Ring",
  "The Red Champion waits below the stands. Silence his drummer just before the triple strike for 8 Absorb.",
  { "pit_champion", "vine_drummer" }, "lashtail_raptor")

enemy("forge_master", "The Cinder Smith", "panzor", 111,
  "Interrupt the tempering Cast. Each completed Cast adds 3 Strength to every hit.", {
  hit("Anvil Blow", 12), move("Temper", "cast", { "block", 15 }, { "buff", "force", 3 }),
  hit("Sparks", 4, 3), hit("Quench", 10),
})
secret("blackrock", "grim_guzzler_lager", "The Sealed Forge",
  "Behind the ale casks, the Cinder Smith works his bellows. Interrupt Temper before the sparks fly.",
  { "forge_master", "ember_carrier" }, "vault_sentinel")

-- Un seul phénomène par expédition. Chaque règle possède un état local au
-- combat, sérialisé par ZoneRule y compris dans les branches du simulateur.
local function phenomenon(zone, name, text, hooks)
  R.weather[zone] = { name = name, text = text }
  ns.ZoneRule.define("roads_" .. zone, {
    always = function(o) return o and o.phenomenon and not o.weatherRule and o.zone == zone end,
    hooks = hooks,
  })
end
local function mana(c)
  c.player.mana = c.player.mana + 1
  if not c.quiet then C.log(c, { t = "mana", n = 1, total = c.player.mana }) end
end
R.gainMana = mana
phenomenon("westfall", "Dust Storm", "Everyone starts each fight with 4 Absorb.", {
  onTurnStart = function(c)
    if c.round ~= 1 then return end
    C.gainBlock(c, c.player, 4)
    for _, e in ipairs(c.enemies) do C.gainBlock(c, e, 4) end
  end,
})
phenomenon("duskwood", "Hunter's Moon", "Play an Attack and a Skill in one turn for 5 Absorb, once per turn.", {
  onCardCommitted = function(c, z, _, def)
    local k = def.type
    if k == "attack" or k == "skill" then z[k] = c.round end
    if z.attack == c.round and z.skill == c.round and z.paid ~= c.round then
      z.paid = c.round
      C.gainBlock(c, c.player, 5)
    end
  end,
})
phenomenon("wetlands", "Spring Tide", "On even turns, gain 6 Absorb. Each foe gains 3.", {
  onTurnStart = function(c)
    if c.round % 2 == 0 then
      C.gainBlock(c, c.player, 6)
      for _, e in ipairs(C.aliveEnemies(c)) do C.gainBlock(c, e, 3) end
    end
  end,
})
phenomenon("stranglethorn", "Blood Hunt", "Your first kill each turn grants 1 mana during your play phase.", {
  onEnemyDeath = function(c, z)
    if c.step == "play" and z.kill ~= c.round then z.kill = c.round mana(c) end
  end,
})
phenomenon("swamp", "Healing Rain", "Every third turn, you and all surviving foes heal 4 HP.", {
  onTurnStart = function(c)
    if c.round % 3 == 0 then
      C.heal(c, c.player, 4)
      for _, e in ipairs(C.aliveEnemies(c)) do C.heal(c, e, 4) end
    end
  end,
})
phenomenon("steppes", "Ashfall", "Every third turn, gain 1 mana. Each foe gains 1 Strength.", {
  onTurnStart = function(c)
    if c.round % 3 == 0 then
      mana(c)
      for _, e in ipairs(C.aliveEnemies(c)) do C.applyStatus(c, e, "force", 1) end
    end
  end,
})
phenomenon("blackrock", "Living Forge", "The first upgraded card you play each turn draws a card.", {
  onCardCommitted = function(c, z, inst)
    if ns.Card.level(inst) > 0 and z.drew ~= c.round then
      z.drew = c.round
      C.drawCards(c, 1)
    end
  end,
})
