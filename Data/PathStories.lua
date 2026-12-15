-- Histoires des voies spécialisées. Les objets du récit prêtent la mécanique
-- nécessaire au défi avant le déblocage. Aucun état de combat sur les fiches.
local _, ns = ...
local C, Q = ns.Combat, ns.Quest
local function earn(c, n)
  if c.tally then c.tally.story = (c.tally.story or 0) + (n or 1) end
end
local function sequence(c, key)
  local s = c.relicState
  if s.storyLast and s.storyLast ~= key then earn(c) end
  s.storyLast = key
end
local function distinct(c, key)
  local s = c.relicState
  local seen = "storySeen:" .. key
  if not s[seen] then s[seen] = true; earn(c) end
end
local function hit(c, _, e, lost, blocked)
  if blocked > 0 then earn(c, blocked) end
end
local function aimed(c, _, inst, d, e)
  if not e or e.side ~= "enemy" or d.type ~= "attack" then return end
  if c.relicState.storyAim == e.uid then earn(c) end
  c.relicState.storyAim = e.uid
end
local function pair(c, _, inst, d)
  if d.type == "attack" then
    c.relicState.storyNext = not c.relicState.storyNext
    if not c.relicState.storyNext then earn(c) end
  end
end
local function changeType(c, _, inst, d)
  if d.type == "skill" or d.type == "attack" then sequence(c, d.type) end
end
local function turnOpener(c, _, inst, d)
  if c.turn.played == 1 and d.type == "attack" then earn(c) end
end
local function renew(c, _, inst, d)
  if d.type == "skill" and c.relicState.storyRound ~= c.round then
    c.relicState.storyRound = c.round
    C.heal(c, c.player, 1)
  end
end
local function loan(c)
  if c.round == 1 then c.player.mana = c.player.mana + 1
  elseif c.round == 2 then
    c.player.mana = math.max(1, c.player.mana - 1)
    earn(c)
  end
end
local function burn(c, _, inst, d)
  if d.school == "fire" or (d.original or d.id) == "fireball" then earn(c) end
end
local function spellPair(c, _, inst, d)
  if d.type ~= "attack" then return end
  if c.relicState.storySpark == c.round then
    c.relicState.storySpark = nil
    earn(c)
    c.relicState.storyBurn = inst.uid
  else c.relicState.storySpark = c.round end
end
local function release(c, _, inst)
  if c.relicState.storyBurn == inst.uid then
    c.relicState.storyBurn = nil
    C.strike(c, "embers", 2, "all", "legend_hit", nil, { kind = "other" })
  end
end
local function trap(c) earn(c) end
local function snare(c, _, inst, d)
  if (d.original or d.id) == "freezing_trap" or d.trap then earn(c) end
end

-- Le contenu de chaque chapitre suit l'ordre objet, titre, dialogue, choix,
-- réaction, indice. Une déclaration donne les trois gains et le duel du récit.
local function chapter(id, zone, a)
  return { id = id, zone = zone, name = a[1], title = a[2], line = a[3],
    take = a[4], result = a[5], clue = a[6], decline = a[7] }
end
local function path(s)
  local key = s.spec
  local first = chapter(key .. "_token", "westfall", s.first)
  first.scene, first.need, first.hooks = "ruins", s.need, s.trial
  local second = chapter(key .. "_relic", "duskwood", s.second)
  second.steps, second.hooks = s.steps, s.count
  local last = chapter(key .. "_seal", "wetlands", s.last)
  last.action, last.cost = s.action, s.cost
  local a, b = s.boon, s.rare
  local function card(t, id)
    return { id = key .. id, name = t[1], cost = t.cost or 1, type = t.target and "attack" or "skill",
      target = t.target and "enemy" or nil, school = t.school, effects = t[2], text = t[3],
      up = t[4] and { effects = t[4], text = t[5] } or nil }
  end
  local foe = s.foe
  foe.id = key .. "_keeper"
  Q.story({ class = s.class, spec = key, order = s.order, speaker = s.speaker, npc = s.npc,
    name = s.name, chapters = { first, second, last }, foe = foe,
    boon = card(a, "_boon"), rare = card(b, "_gift"),
    legend = { id = s.legend, name = s.title, text = s.name, hooks = {} } })
  ns.Quests[s.class .. "_" .. key].specialized = true
end
local function blow(name, n, times)
  return { name = name, intent = "attack", actions = { { "attack", n, times = times } } }
end
local function cast(name, n, effect)
  return { name = name, intent = "cast", cast = true, actions = { { "attack", n }, effect } }
end
local function ward(name, n, power)
  return { name = name, intent = "defend", actions = { { "block", n }, { "buff", "force", power } } }
end
local function foe(name, hp, first, second, third, order)
  return { name = name, hp = hp, moves = { first = first, second = second, third = third },
    pattern = order or { "first", "second", "third" } }
end

path({
  class = "mage", spec = "fire", order = 2, speaker = "Elian", npc = "elian",
  legend = "phoenix_crown", title = "The Phoenix Crown", name = "The Last Ember",
  first = { "Warm Ash", "A Nest in the Chimney",
    "The nest is cold. See that speck of gold in the soot? If you can get it hot enough, we may still hear a heartbeat.",
    "Cup the ash", "The gold moves against your palm.", "Win after playing a Fire card or Fireball.", "The ash goes back into the nest." },
  trial = { onCardCommitted = burn }, need = 1,
  second = { "Ember Cage", "Breathing Lessons",
    "Our little guest eats flame. It nearly took my eyebrows this morning. Will you feed it on the road?",
    "Feed the ember", "A beak taps the wire.", "Feed it four Fire cards. Fireball counts in any form.", "Elian puts on a pair of heavy gloves." },
  count = { onCardCommitted = burn }, steps = { 2, 4 },
  last = { "Hollow Egg", "A Crack of Light",
    "It moulted during the crossing. That shell is all fire and hunger. Put it in a campfire and face what comes out.",
    "Take the egg", "The shell glows through your pack.", "Hatch it at camp with a drop of blood.", "Elian buries the shell in wet sand." },
  cost = 5, action = "Hatch the egg",
  boon = { "First Spark", { { "damage", 14, all = true } }, "Deal 14 to all.", school = "fire" },
  rare = { "Ember Wing", { { "damage", 9 }, { "draw", 1 } }, "Deal 9.\nDraw 1.",
    { { "damage", 13 }, { "draw", 1 } }, "Deal 13.\nDraw 1.", target = true, school = "fire" },
  foe = foe("Ashwing", 83, blow("Cinder Rain", 3, 3), cast("Blaze", 16),
    { name = "Rekindle", intent = "heal", actions = { { "heal_ally", 8 }, { "buff", "force", 2 } } }),
})

path({
  class = "mage", spec = "arcane", order = 3, speaker = "Elian", npc = "elian",
  legend = "borrowed_hour", title = "The Borrowed Hour", name = "The Missing Minute",
  first = { "Missing Cog", "The Clock That Owes",
    "My clock skips a minute at dawn. Here, have tomorrow's minute now. See if you can stay ahead when it comes to collect.",
    "Borrow a minute", "Your heartbeat races ahead of the ticking.", "First turn +1 mana. Next turn repay 1 and win.", "The hands slip back into place." },
  trial = { onTurnStart = loan }, need = 1,
  second = { "Clock Spring", "A Short Tomorrow",
    "The clock has started lending to strangers. Help me settle three accounts before the watchman finds us.",
    "Wind the spring", "Four ticks, then two.", "Borrow 1 mana on turn one. Repay on turn two in three victories.", "The ticking fades into the woods." },
  count = { onTurnStart = loan }, steps = { 1, 3 },
  last = { "Missing Hand", "Closing Time",
    "He found us. Put the hand back beside a fire and the watchman will step through to collect his due.",
    "Take the hand", "Your shadow moves a second too early.", "Set the clock at camp. Pay in blood.", "Elian stops his clock." },
  cost = 4, action = "Set the clock",
  boon = { "Spare Minute", { { "mana", 2 }, { "draw", 2 } }, "Gain 2 mana.\nDraw 2.", cost = 0, school = "arcane" },
  rare = { "Turn Back", { { "absorb", 7 }, { "draw", 1 } }, "Gain 7 Absorb.\nDraw 1.",
    { { "absorb", 10 }, { "draw", 1 } }, "Gain 10 Absorb.\nDraw 1.", school = "arcane" },
  foe = foe("The Watchman", 90, cast("Borrowed Strike", 15), ward("Stop Time", 8, 1), blow("Second Hand", 6, 2)),
})

path({
  class = "warlock", spec = "destruction", order = 3, speaker = "Pip the Collector", npc = "pip",
  legend = "black_sun", title = "The Black Sun", name = "A Sun Below Ground",
  first = { "Cold Coal", "An Unlit Furnace",
    "The miners brought this up at noon. Been cold ever since. Throw two attacks together and watch the sparks meet.",
    "Pocket the coal", "The coal leaves a circle of frost.", "Play two Attacks in one turn and win.", "Pip wipes the soot off his hands." },
  trial = { onCardCommitted = spellPair, onCardPlayed = release }, need = 1,
  second = { "Twin Crucible", "Light Under the Door",
    "There are two bowls. The second catches whatever the first one spills. Give me three good flares and I can trace the seam.",
    "Fill both bowls", "Two flames lean towards each other.", "Pairs of Attacks in one turn deal 2 to all. Make three pairs.", "The flames sink into the metal." },
  count = { onCardCommitted = spellPair, onCardPlayed = release }, steps = { 1, 3 },
  last = { "Sunless Coal", "A Miner in the Dark",
    "All the shadows in this tunnel point down. Burn this coal in your campfire. You'll see who owns the mine.",
    "Carry the coal", "Your pack casts a shadow on the sky.", "Burn it at camp. The mine demands blood.", "Pip seals the shaft." },
  cost = 7, action = "Burn the coal",
  boon = { "Coal Burst", { { "damage", 16 }, { "res", 2 } }, "Deal 16.\n+2 Soul Shards.", target = true, school = "shadow" },
  rare = { "Black Cinder", { { "damage", 10 }, { "apply", "pain", 3 } }, "Deal 10.\nApply DoT 3",
    { { "damage", 14 }, { "apply", "pain", 4 } }, "Deal 14.\nApply DoT 4", target = true, school = "shadow" },
  foe = foe("The Pit Owner", 94, blow("Hot Iron", 9), ward("Stoke the Kiln", 7, 2), cast("Black Dawn", 18)),
})

path({
  class = "warrior", spec = "arms", order = 2, speaker = "Sergeant Vale", npc = "vale",
  legend = "final_measure", title = "The Final Measure", name = "Three Notches",
  first = { "Notched Hilt", "The First Lesson",
    "Three notches, three lessons. My old teacher made us earn them all before he would even tell us his name.",
    "Study the hilt", "Three marks catch the light.", "Win after playing three different cards.", "Vale wraps the hilt in cloth." },
  trial = { onCardCommitted = function(c, _, inst, d) distinct(c, d.original or d.id) end }, need = 3,
  second = { "Duelist's Cord", "Keep Your Eye In",
    "The cord is a measure of patience. It shortens each time you strike the same foe twice in a row.",
    "Tie the cord", "The first knot bites into the leather.", "Repeat an Attack target six times. Skills do not break focus.", "Vale loops it round his wrist." },
  count = { onCardCommitted = aimed }, steps = { 3, 6 },
  last = { "Blank Medal", "A Name at Last",
    "Heat the medal by the fire. His name will show and he will come to claim it.",
    "Take the medal", "The metal feels heavier than gold.", "Heat it at camp. Pay the duel fee in blood.", "Vale salutes." },
  cost = 6, action = "Read the name",
  boon = { "Perfect Opening", { { "damage", 24 } }, "Deal 24.", target = true },
  rare = { "Long Measure", { { "damage", 10 }, { "absorb", 6 } }, "Deal 10.\nGain 6 Absorb.",
    { { "damage", 13 }, { "absorb", 9 } }, "Deal 13.\nGain 9 Absorb.", target = true },
  foe = foe("Master Fen", 96, ward("High Guard", 10, 1), blow("Countercut", 10), cast("Final Lesson", 18)),
})
path({
  class = "warrior", spec = "fury", order = 3, speaker = "Sergeant Vale", npc = "vale",
  legend = "red_tempo", title = "The Red Tempo", name = "The Second Glove",
  first = { "Left Glove", "The Empty Corner",
    "Found this in the ring after the champion vanished. Feel that pulse? Try matching it for two pairs of blows.",
    "Put it on", "The glove tightens around your fist.", "Win after two pairs of Attacks.", "Vale hangs it on a post." },
  trial = { onCardCommitted = pair }, need = 2,
  second = { "Corner Bell", "On the Ropes",
    "The right glove answers that bell. Let the sound carry through the woods. Strike, cover, strike again.",
    "Carry the bell", "A second bell answers.", "Switch between Attacks and Skills eight times.", "The second bell falls silent." },
  count = { onCardCommitted = changeType }, steps = { 4, 8 },
  last = { "Right Glove", "One Last Round",
    "Found its mate. Now set both gloves by the fire. The champion always comes back for an encore.",
    "Take the pair", "The pulse skips a beat.", "Pay blood at camp for one last round.", "Vale lays them on the ropes." },
  cost = 5, action = "Ring the bell",
  boon = { "Second Windfall", { { "heal", 15 }, { "draw", 2 } }, "Heal 15.\nDraw 2." },
  rare = { "One Two", { { "damage", 5, times = 2 } }, "Deal 5 twice.",
    { { "damage", 7, times = 2 } }, "Deal 7 twice.", target = true },
  foe = foe("The Red Champion", 88, blow("Left Hook", 7), blow("Double Jab", 5, 2),
    ward("Find the Beat", 9, 2), { "first", "second", "third", "second" }),
})
path({
  class = "priest", spec = "discipline", order = 2, speaker = "Sister Meriel", npc = "meriel",
  legend = "golden_thread", title = "The Golden Thread", name = "A Debt of Mercy",
  first = { "Gold Filament", "The Chapel Door",
    "This thread held our chapel door against the night. Wrap it around your shield and feel it catch the blows.",
    "Wind the thread", "It shines against your skin.", "Block 6 damage in one victory.", "Meriel knots the thread." },
  trial = { afterHit = hit }, need = 6,
  second = { "Woven Sling", "The Price of Shelter",
    "I used the thread to bind a wounded traveller. Someone has been collecting a fee for every stitch. Help me keep him safe.",
    "Carry the sling", "The thread winds around your shield.", "Block 36 damage to shelter the wounded traveller.", "Meriel stays by the traveller." },
  count = { afterHit = hit }, steps = { 15, 36 },
  last = { "Gilded Bill", "Payment Due",
    "The collector sends his bill. Burn it in your fire and he must come in person. Make him answer for the names on it.",
    "Take the bill", "A new name appears at the bottom.", "Burn it at camp and pay in blood.", "Meriel folds the bill away." },
  cost = 6, action = "Burn the bill",
  boon = { "Safe Haven", { { "absorb", 22 }, { "heal", 6 } }, "Gain 22 Absorb.\nHeal 6.", school = "holy" },
  rare = { "Repayment", { { "damage", 8 }, { "heal", 4 } }, "Deal 8.\nHeal 4.",
    { { "damage", 11 }, { "heal", 6 } }, "Deal 11.\nHeal 6.", target = true, school = "holy" },
  foe = foe("The Collector", 86, blow("Rising Tithe", 4, 2),
    { name = "Seize Assets", intent = "buff", actions = { { "buff", "force", 2 }, { "heal_ally", 6 } } }, cast("Foreclose", 15)),
})
path({
  class = "priest", spec = "holy", order = 3, speaker = "Sister Meriel", npc = "meriel",
  legend = "unanswered_prayer", title = "The Unanswered Prayer", name = "Three Voices",
  first = { "Torn Hymn", "A Song in Pieces",
    "A novice tore up our last copy of the hymn. I know the opening. The next three notes belong to three different voices.",
    "Learn the opening", "You hum the first note.", "Win after playing three different cards.", "Meriel gathers the pieces." },
  trial = { onCardCommitted = function(c, _, inst, d) distinct(c, d.original or d.id) end }, need = 3,
  second = { "Silver Pitchpipe", "A Breath Between Verses",
    "The witnesses remember a pause in each verse. Rest there and the tune will mend itself. The first skill each turn heals you.",
    "Play the pipe", "Three voices join in.", "The first Skill each turn heals 1. Receive six heals, even at full HP.", "The tune trails off." },
  count = { onCardCommitted = renew, onHeal = function(c) earn(c) end }, steps = { 3, 6 },
  last = { "Last Refrain", "An Answer",
    "The choir still waits for an answer. Sing at your fire and listen for the voice that never draws breath.",
    "Learn the refrain", "A fourth voice joins yours.", "Offer blood and sing the answer at camp.", "Meriel lets the choir wait." },
  cost = 5, action = "Answer the choir",
  boon = { "Bright Chorus", { { "damage", 12, all = true }, { "heal", 8 } }, "Deal 12 to all.\nHeal 8.", school = "holy" },
  rare = { "Quiet Verse", { { "absorb", 6 }, { "apply", "regen", 3, self = true } }, "Gain 6 Absorb.\nGain Regen 3",
    { { "absorb", 9 }, { "apply", "regen", 4, self = true } }, "Gain 9 Absorb.\nGain Regen 4", school = "holy" },
  foe = foe("The Breathless Voice", 80, cast("Hold the Note", 18), blow("Round", 4, 3), ward("Refrain", 7, 1)),
})

path({
  class = "rogue", spec = "combat", order = 2, speaker = "Nell", npc = "nell",
  legend = "loaded_coin", title = "The Loaded Coin", name = "Heads I Win",
  first = { "Marked Copper", "A Telltale Scratch",
    "See that nick by the king's ear? I paid for my supper with this very coin last night. Now it's back in my purse.",
    "Flip the copper", "Two heads. No tail.", "Win after switching twice between Attack and Skill.", "Nell pockets the coin." },
  trial = { onCardCommitted = changeType }, need = 2,
  second = { "False Bottom", "The House Cut",
    "Every time the dealer changes hands, another coin slips through the table. Follow his rhythm. I'll watch his feet.",
    "Match the dealer", "A hidden drawer slides open.", "Switch nine times between Attack and Skill in fights you win.", "The dealer calls for bets." },
  count = { onCardCommitted = changeType }, steps = { 4, 9 },
  last = { "House Marker", "Double or Nothing",
    "The house owes you a small fortune. Burn this at your fire and the collector will come to settle up. He plays for blood.",
    "Call the debt", "The marker feels warm.", "Burn the marker at camp. Pay in blood.", "The house keeps its cut." },
  cost = 5, action = "Burn the marker",
  boon = { "House Money", { { "damage", 16 }, { "draw", 1 } }, "Deal 16.\nDraw 1.", target = true },
  rare = { "False Shuffle", { { "draw", 1 }, { "apply", "parry", 1, self = true } }, "Draw 1.\nGain Parry 1",
    { { "draw", 2 }, { "apply", "parry", 1, self = true } }, "Draw 2.\nGain Parry 1" },
  foe = foe("The High Roller", 86, blow("Double", 6, 2), ward("House Rules", 7, 1), cast("Settle Up", 18)),
})
path({
  class = "rogue", spec = "subtlety", order = 3, speaker = "Nell", npc = "nell",
  legend = "shadow_behind", title = "A Shadow Behind", name = "The Other Footsteps",
  first = { "Stolen Heel", "One Step Late",
    "Walk a few paces. Hear that? Someone is wearing the other boot, and they're learning to walk exactly like you.",
    "Change your stride", "The other steps falter.", "Win after opening two turns with an Attack.", "The footsteps fade away." },
  trial = { onCardCommitted = turnOpener }, need = 2,
  second = { "Silver Mirror", "The Wrong Hand",
    "My reflection drew a blade with its left hand. I'm right-handed. Strike first, before yours learns the trick.",
    "Look closer", "Your reflection blinks.", "Open six turns with an Attack in fights you win.", "Nell covers the mirror." },
  count = { onCardCommitted = turnOpener }, steps = { 3, 6 },
  last = { "Mirror Shard", "A Place by the Fire",
    "Set a second place at your fire. One drop on the glass should do it. Whatever sits down will know your every move.",
    "Keep the shard", "A second pulse beats in your hand.", "Bleed on the shard at camp.", "Nell buries the shard." },
  cost = 6, action = "Call your double",
  boon = { "First Blood", { { "damage", 22 } }, "Deal 22.", target = true },
  rare = { "Split Image", { { "damage", 5, times = 2 } }, "Deal 5 twice.",
    { { "damage", 7, times = 2 } }, "Deal 7 twice.", target = true },
  foe = foe("The Quiet Double", 82, ward("Mirror", 8, 1), blow("Echo", 6, 2), cast("Perfect Copy", 19)),
})
path({
  class = "hunter", spec = "marksmanship", order = 2, speaker = "Bram", npc = "bram",
  legend = "perfect_shot", title = "One Perfect Shot", name = "A Feather in the Wind",
  first = { "White Feather", "Reading the Wind",
    "This feather fell straight down in a gale. Something out there can still the air. Pick one target and keep your eyes on it.",
    "Watch the feather", "The quill points east.", "Win after two Attacks in a row on one foe.", "Bram lets it drift away." },
  trial = { onCardCommitted = aimed }, need = 1,
  second = { "Glass Eye", "A Steady Gaze",
    "Through this lens I see a bird where the clouds part. Look away for a moment and it vanishes. Keep your aim steady.",
    "Take the lens", "A pale wing crosses the glass.", "Five times, hit the target of your previous Attack in fights you win.", "The bird vanishes." },
  count = { onCardCommitted = aimed }, steps = { 2, 5 },
  last = { "Hollow Quill", "The Eye of the Storm",
    "The bird roosts above the clouds. At camp, mark the quill with your blood. It will think you're wounded and come down to feed.",
    "Prepare the lure", "Wind whistles through the quill.", "Mark the quill with blood at camp.", "Bram snaps the quill." },
  cost = 5, action = "Lure the bird",
  boon = { "Still Air", { { "damage", 20, pierce = true } }, "Deal 20.\nPierce.", target = true },
  rare = { "True Flight", { { "damage", 9, pierce = true } }, "Deal 9.\nPierce.",
    { { "damage", 13, pierce = true } }, "Deal 13.\nPierce.", target = true },
  foe = foe("Cloudwing", 84, blow("Dive", 12), ward("Crosswind", 8, 1), cast("Squall", 19)),
})
path({
  class = "hunter", spec = "survival", order = 3, speaker = "Bram", npc = "bram",
  legend = "last_snare", title = "The Last Snare", name = "The Empty Cage",
  first = { "Bent Latch", "An Inside Job",
    "No tracks outside. No fur caught in the door. Something big opened this cage from the inside. Let's see how it did it.",
    "Study the latch", "The metal snaps back.", "Win after playing a Trap.", "Bram locks the door." },
  trial = { onCardCommitted = snare }, need = 1,
  second = { "Brass Bell", "A Ring in the Dark",
    "I tied a bell to the latch. Last night I heard three chimes. I want to hear them again while I'm awake.",
    "Set the bell", "The clapper trembles.", "Trigger three Traps in fights you win.", "Bram muffles the bell." },
  count = { onTrapTriggered = trap }, steps = { 1, 3 },
  last = { "Broken Collar", "Back to the Cage",
    "I made this collar for a pup. I left him in the woods when the frost came. Give him my scent and a little blood at camp.",
    "Take the collar", "You hear a distant howl.", "Bait the collar with blood at camp.", "Bram turns away." },
  cost = 5, action = "Bait the collar",
  boon = { "Snap Shut", { { "damage", 14 }, { "absorb", 10 } }, "Deal 14.\nGain 10 Absorb.", target = true },
  rare = { "Cage Door", { { "absorb", 10 } }, "Gain 10 Absorb.",
    { { "absorb", 14 } }, "Gain 14 Absorb." },
  foe = foe("Bram's Hound", 88, blow("Bite", 11), cast("Pounce", 18), blow("Claw", 4, 3)),
})
