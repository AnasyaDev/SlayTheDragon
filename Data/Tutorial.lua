-- Texte du guide et désignation des éléments à éclairer.
local _, ns = ...
local T = ns.Tutorial
ns.Enemies.time_echo = {
  name = "Training Echo", hp = 32, modelSource = "bandit",
  tutorialHint = "A four-damage jab, then a pause to defend. The echo repeats both moves.",
  pattern = { "jab", "brace" },
  moves = {
    jab = { name = "Practice Jab", intent = "attack", actions = { { "attack", 4 } } },
    brace = { name = "Rewind", intent = "defend", actions = { { "block", 3 } } },
  },
}
-- focus, titre, dialogue, étape suivante. Une action attend le geste réel.
T.steps = {
  welcome = { "classes", "A moment of your time?", "Oh! You're here! Finally!\nI'm Anazdormi, guardian of the timelines!\nWell... one of them. A rather small one. For now!\nI've seen thousands of your possible futures, and in quite a few of them, you actually survive!", "classes" },
  classes = { "classes", "Choose your class", "Seven classes! In one future you picked... Oh, you should do that bit. Click a portrait to see how the class plays.", "profile", action = true },
  profile = { "profile", "", "", "go" },
  go = { "go", "Off we go", "Ready? Start your expedition! If you land, I'll hold our place in time.", action = true },
  map = { "map", "The road to Blackrock", "Westfall! Eight stages, then... Oh, wait. The boss is the eighth! Let's find a good route.", "paths" },
  paths = { "paths", "Your first fork", "See the glowing stops? Hover to trace a route, then pick your first fight. I'll peek ahead!", action = true },
  enemies = { "enemy", "Meet your opponent", "I borrowed this echo for practice! It jabs, then defends. Bring every enemy to zero HP to win.", "intent" },
  intent = { "intent", "Read the next move", "See that icon? A hit for %d damage is coming at the end of your turn. Look at you, reading the future already!", "health" },
  health = { "health", "Keep a little life in you", "Keep an eye on your HP! Wounds follow you into the next fight. At zero, this expedition ends.", "mana" },
  mana = { "mana", "Your turn, your mana", "Blue is mana! Each card has its cost at the top. Spend away, it refills every turn.", "attack" },
  attack = { "card", "Your first attack", "Your turn! Click %s, then the enemy. You can also drag the card straight onto the target.", "guard", action = true },
  guard = { "card", "Protect yourself", "Quick! Click %s twice to protect yourself. Absorb takes the hit before your HP does.", "class", action = true },
  class = { "resource", "", "", "practice" },
  practice = { "card", "", "", "turn", action = true },
  turn = { "turn", "Pass the turn", "Click End Turn. Watch your Absorb when the echo hits. No peeking away!", "observe", action = true },
  observe = { "health", "Time moves on", "", "free" },
  tick = { "turn", "Watch the curse", "End your turn when you're ready. Keep an eye on Corruption!" },
  ticked = { "enemy", "Every turn counts", "There it goes! Corruption hurts your target between turns. Try stacking more damage over time." },
  free = { "enemy", "Over to you", "You've got it! Finish the fight your way. I'll meet you by the loot. I promise I won't open it!", nil },
  gold = { "gold", "A little spending money", "We won! Click the purse, or leave and I'll collect the gold for you. Save some for the merchant!", "cards" },
  cards = { "offers", "Choose one reward", "Ooh, cards! Hover to read them. Take one or leave them all. The other loot is yours either way.", "skipCards" },
  skipCards = { "leave", "A smaller deck", "Want to draw your favorite card sooner? Keep your deck small! Sometimes I leave all three." },
  death = { "result", "A wrinkle in time", "Oh dear...\nThat was the timeline I was hoping we'd avoid.\nFortunately, time is a wonderfully flexible thing!\nLet's try that again, shall we?", "xp" },
  xp = { "xp", "Experience stays", "See? You earned %d experience! Your class keeps it, even when a timeline goes a little sideways.", "level" },
  level = { "level", "A stronger start", "Your %s is level %d! Every level after the first grants a permanent talent point.", "point" },
  point = { "point", "A gift for your next self", "Open Talents to spend your points before you set out. Changed your mind? You can rearrange them between expeditions!" },
}
T.tips = {
  firstPoint = { "point", "Your first talent point", "Your first point! Open Talents to spend it. You can try another build between expeditions." },
  camp = { "camp", "A night by the fire", "A fire! Rest to recover HP or Train to improve a card for this expedition. Even I can only fit one into a night." },
  merchant = { "merchant", "A fair price", "Cards, relics, potions... Oh! You can also pay to remove a card. A smaller deck brings your favorites back sooner." },
  elite = { "enemy", "An elite opponent", "Oh! An elite!\nNow THIS is going to be interesting!\nFor me, at least.\nWin and you'll earn an extra relic!" },
  potion = { "potion", "A bottle for later", "Bottled help! Click a filled slot in combat to drink it. Some potions need a target. Save room for new ones!" },
  boss = { "enemy", "The zone boss", "Careful! Check the boss's intent first. %s" },
  quest = { "quest", "A story of your own", "Oh, I love how this ends! Er... follow the clue on your quest item. You keep completed chapters even after defeat." },
  weather = { "weather", "A change in the air", "%s! %s Two stops from now, you can change this rule for the rest of the zone, boss included." },
  secret = { "secret", "A hidden path", "Psst! A guardian hides under that crown. Pick a legendary relic to fight for, or keep the original battle and its loot." },
  legendary = { "legendary", "A new way to play", "You did it! YOU ACTUALLY DID IT!\nDo you have any idea how many timelines I've watched you fail this quest in?!\n...Forget I said that!\nEquip it before you set out to change how your class plays." },
  heroic = { "difficulty", "Heroic", "Heroic! Bosses have new reactions. Hover over the boss on the map for its rule. Watch for warnings in battle!" },
  mythic = { "difficulty", "Mythic · Dread Ward", "Mythic?!\nAre you absolutely certain?\nI mean... I've already prepared several replacement timelines, but still!\nEvery other turn, break the marked foe's Absorb or hit its HP to avoid losing %d HP." },
}
T.help = {
  start = { "classes", "Choose a class", "Pick a portrait, then a difficulty and an optional legendary. Progress shows your talents, discoveries and class stories." },
  map = { "paths", "Read the map", "Glowing stops are reachable now. Hover over one to preview your route. Hover over the boss for tactics." },
  combat = { "enemy", "Read the battlefield", "Check intents, spend mana and protect your HP. Click a card and its target, or click a self card twice. Right-click to cancel." },
  reward = { "offers", "Loot and cards", "Choose up to one card from each offer. Leaving collects available loot and skips any unclaimed cards." },
  event = { "choices", "A choice on the road", "Read each outcome before you commit. A dimmed choice has a requirement you haven't met yet." },
  transit = { "center", "A new zone", "Your deck and equipment travel with you. Recover some HP and check the new zone's rule before setting out." },
  startRelic = { "choices", "Starting relic", "Choose a relic for this expedition. Hover over each one to see its effect." },
  choice = { "choices", "Choose a path", "Read the offers and pick one, or skip if the option is available." },
  deck = { "center", "Your deck", "Hover over a card for details. During an upgrade or removal, choose a legal card or return to the previous screen." },
  select = { "center", "Choose a card", "Select an eligible card for the indicated change. Hover over it to read the details." },
  upgrade = { "center", "Meditation", "Choose a card to improve for the rest of this expedition. Check its next rank before deciding." },
  remove = { "center", "Thin your deck", "Choose a card to remove from this expedition. Locked cards must stay." },
  classProgress = { "center", "Class progress", "Switch tabs to inspect cards, zones, talents, stories and your collection. Spend talent points between expeditions." },
  meta = { "center", "Expedition log", "Check your recent expeditions and account discoveries here." },
  ["end"] = { "level", "Expedition results", "Your experience and unlocks carry over. Check your class level and spend available talent points before setting out again." },
  defeat = { "center", "Review defeat", "Review the last turn, damage taken and cards played. Look for an attack you could have interrupted or absorbed." },
}
T.help.merchant, T.help.campfire = T.tips.merchant, T.tips.camp
T.help.talentEpic = T.help.choice
