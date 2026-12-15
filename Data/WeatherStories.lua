-- Après deux étapes, une décision change le phénomène jusqu'au boss inclus.
-- Un identifiant stable par issue et un seul jeu de crochets par combat.
local _, ns = ...
local R, C = ns.Roads, ns.Combat
local function story(source, title, text, branches, result, ending)
  local base = assert(ns.Events[source])
  local zone = base.zone
  local original = assert(R.weather[zone])
  local id = "weather_" .. zone
  local list = { id = id }
  R.stories[zone] = list
  local choices = {}
  for i, b in ipairs(branches) do
    local key = b.key
    local rule = id .. "_" .. key
    ns.ZoneRule.define(rule, {
      always = function(o) return o and o.zone == zone and o.weatherRule == rule end,
      hooks = b.hooks,
    })
    list[key] = { rule = rule, name = b.name, text = b.text, ending = b.ending }
    choices[i] = { label = b.label, outcome = b.text, result = b.result,
      effects = { { "weatherChoice", key } } }
  end
  list.keep = { name = original.name, text = original.text, ending = ending }
  choices[3] = { label = "Keep " .. original.name, outcome = original.text, result = result,
    effects = { { "weatherChoice", "keep" } } }
  ns.Declare.event(id, { node = true, weather = true, zone = zone, tier = 0,
    name = title, npc = base.npc, speaker = base.speaker, scene = base.scene,
    text = text .. "\nChoose one rule for the rest of the zone, boss included.", choices = choices })
end

local function ward(c, n) C.gainBlock(c, c.player, n) end
local function armor(c, n)
  for _, e in ipairs(C.aliveEnemies(c)) do C.gainBlock(c, e, n) end
end
local function strength(c)
  for _, e in ipairs(C.aliveEnemies(c)) do C.applyStatus(c, e, "force", 1) end
end

story("harvest_watcher", "The Runaway Mill",
  "The storm has snapped the brake on Saldean's mill. \"My boy's up there! Give me a hand with the sails!\"", {
  { key = "sails", label = "Turn the sails", name = "Tailwind",
    text = "Turn 1 gives you 1 extra mana and each foe 6 Absorb.",
    result = "You swing the mill into the wind. The boy rides a sail down into the straw.",
    ending = "A sail dips in salute as the boy takes the mill wheel.",
    hooks = { onTurnStart = function(c)
      if c.round == 1 then R.gainMana(c) armor(c, 6) end
    end } },
  { key = "canvas", label = "Cut the canvas", name = "Canvas Shelter",
    text = "Play at most 2 cards on turn 1 to gain 9 Absorb at its end.",
    result = "You catch the boy in a sheet of canvas. Saldean shows you how to stake it against the wind.",
    ending = "By dusk, every family on the hill has a canvas roof.",
    hooks = { onTurnEnd = function(c)
      if c.round == 1 and c.turn.played <= 2 then ward(c, 9) end
    end } },
}, "You brace the ladder while Saldean brings his boy down. Dust swallows the mill.",
  "Saldean's boy is already drawing plans for a better brake.")

story("madame_eva", "A Knock at Midnight",
  "Two knocks at Eva's door. Your own voice begs to come in. Eva holds out a silver bell. \"How shall we answer?\"", {
  { key = "echo", label = "Knock twice", name = "Echoing Door",
    text = "If your first 2 cards each turn share a type, draw 2.",
    result = "The door stays shut. Each time you knock, two pairs of footsteps hurry ahead of you.",
    ending = "Your double slips back into the mirror, out of breath.",
    hooks = { onCardCommitted = function(c, z, _, d)
      local t = d.type or "skill"
      if c.turn.played == 1 then z.first = t
      elseif c.turn.played == 2 and z.first == t then C.drawCards(c, 2) end
    end } },
  { key = "bell", label = "Ring the bell", name = "Silver Chime",
    text = "If your first card each turn is a Skill, gain 4 Absorb and draw 1.",
    result = "A pale hand slides back under the door. Eva presses the bell into your palm.",
    ending = "Eva hangs the bell above a very quiet door.",
    hooks = { onCardCommitted = function(c, _, _, d)
      if c.turn.played == 1 and d.type == "skill" then ward(c, 4) C.drawCards(c, 1) end
    end } },
}, "You wait. The thing outside counts your heartbeats until the moon sets.",
  "The last set of footprints ends at Eva's door.")

story("stoutfist_banners", "The Lock at Menethil",
  "A ferry full of miners is pinned against the lock. Stoutfist puts a hand on each lever. \"Pick one. Quickly.\"", {
  { key = "flood", label = "Open the sea gate", name = "Flood Tide",
    text = "Even turns give you 1 extra mana and each foe 5 Absorb.",
    result = "A wall of water lifts the ferry clean over the lock. The miners cheer. Stoutfist turns green.",
    ending = "The miners bring the captain a new pair of dry boots.",
    hooks = { onTurnStart = function(c)
      if c.round % 2 == 0 then R.gainMana(c) armor(c, 5) end
    end } },
  { key = "ebb", label = "Drain the lock", name = "Low Water",
    text = "Odd turns give you 4 Absorb. On even turns, draw 1 extra.",
    result = "The ferry settles on the mud. The miners walk ashore along a row of sunken carts.",
    ending = "The miners have built a footbridge from the old carts.",
    hooks = { onTurnStart = function(c)
      if c.round % 2 == 1 then ward(c, 4) else C.drawCards(c, 1) end
    end } },
}, "You throw the miners a towline. The whole garrison hauls until the tide turns.",
  "A coil of good rope waits for you at the pier.")

story("nesingwary_expedition", "A Trail in Red",
  "A wounded panther drags a broken snare into the brush. Nesingwary lowers his rifle. \"Those tracks behind her belong to cubs.\"", {
  { key = "trail", label = "Follow the tracks", name = "Blood Trail",
    text = "Draw 2 when a foe first falls to half HP or less and lives, once per turn.",
    result = "The trail leads to a poacher's camp. Now you know where every snare is set.",
    ending = "Three small sets of tracks cross the abandoned camp.",
    hooks = { onEnemyBloodied = function(c, z)
      if z.paid ~= c.round then z.paid = c.round C.drawCards(c, 2) end
    end } },
  { key = "snare", label = "Spring the snares", name = "Snare Line",
    text = "Your first kill each turn grants 10 Absorb during your play phase.",
    result = "You break the traps one by one. The panther watches you gather the wire, then limps away.",
    ending = "The panther leaves a dead viper beside your pack.",
    hooks = { onEnemyDeath = function(c, z)
      if c.step == "play" and z.kill ~= c.round then z.kill = c.round ward(c, 10) end
    end } },
}, "You back away. The cubs dart across the road after their mother.",
  "Four pairs of eyes watch you leave the jungle.")

story("fallow_sanctuary", "The Last Dry Bed",
  "Rainwater spills through the infirmary roof. Magtoor is holding a basin over a sleeping child. \"She's finally stopped coughing.\"", {
  { key = "basin", label = "Catch the rain", name = "Rain Basin",
    text = "At the start of turn 3, heal 8 HP. Foes get no rain.",
    result = "You line the rafters with bowls. Magtoor fills a small flask for the road.",
    ending = "A child waves from the doorway, your empty flask in hand.",
    hooks = { onTurnStart = function(c)
      if c.round == 3 then C.heal(c, c.player, 8) end
    end } },
  { key = "roof", label = "Weave a reed roof", name = "Reed Canopy",
    text = "End a turn with mana left for 7 Absorb. No rain heals.",
    result = "You leave a gap for the smoke. For the first time in weeks, the bedding is dry.",
    ending = "Warm bread cools on the windowsill beneath your roof.",
    hooks = { onTurnEnd = function(c)
      if c.player.mana > 0 then ward(c, 7) end
    end } },
}, "You move the bed under the eaves. Magtoor opens the doors to let the rain wash the floor.",
  "Small bare feet splash through the puddles outside.")

story("tinkee_incarcinatrix", "A Mouthful of Sparks",
  "Tinkee's ash engine coughs up a glowing screw. \"That held the governor on. You can have a short burn or a long one. Decide!\"", {
  { key = "burn", label = "Pull the throttle", name = "Flash Fire",
    text = "Turn 1 gives you 1 extra mana. On turn 2, foes gain 1 Strength.",
    result = "A jet of flame clears a path through the ash. Something on the far side roars.",
    ending = "Tinkee has already fitted a second throttle.",
    hooks = { onTurnStart = function(c)
      if c.round == 1 then R.gainMana(c) elseif c.round == 2 then strength(c) end
    end } },
  { key = "vent", label = "Open the vents", name = "Steam Cycle",
    text = "Your third card each turn gives 5 Absorb. Every third turn, foes gain 1 Strength.",
    result = "You tap out a rhythm on the valves. Every third beat, steam hides you from sight.",
    ending = "A line of soot-streaked engineers taps out your rhythm.",
    hooks = {
      onTurnStart = function(c) if c.round % 3 == 0 then strength(c) end end,
      onCardCommitted = function(c) if c.turn.played == 3 then ward(c, 5) end end,
    } },
}, "You shove the screw back in with the heel of your boot. The engine resumes its familiar wheeze.",
  "Tinkee hands you a spare screw, still warm.")

story("dark_iron_legacy", "The Apprentice's Mark",
  "A crooked hammer is stamped into the last ingot. Franclorn traces it with a thumb. \"My apprentice made this. Never got to see it struck.\"", {
  { key = "temper", label = "Strike it once", name = "First Hammer",
    text = "If your first card each turn is upgraded, gain 5 Absorb.",
    result = "You strike the mark into your armor. The dent fits the curve of your palm.",
    ending = "The crooked hammer gleams on a hundred shields.",
    hooks = { onCardCommitted = function(c, _, inst)
      if c.turn.played == 1 and ns.Card.level(inst) > 0 then ward(c, 5) end
    end } },
  { key = "pair", label = "Take turns at the anvil", name = "Twin Hammers",
    text = "Play an upgraded and an unupgraded card in one turn for 1 mana, once per turn.",
    result = "You strike low, Franclorn strikes high. The old dwarf hums along with the ringing iron.",
    ending = "A second hammer answers from deep beneath the mountain.",
    hooks = { onCardCommitted = function(c, z, inst)
      if ns.Card.level(inst) > 0 then z.up = c.round else z.plain = c.round end
      if z.up == c.round and z.plain == c.round and z.paid ~= c.round then
        z.paid = c.round
        R.gainMana(c)
      end
    end } },
}, "You set the ingot on the mantel, crooked mark facing out. Franclorn lights the forge.",
  "Someone has polished the ingot and left fresh flowers.")
