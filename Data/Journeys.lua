-- Les routes de campagne. Personnages et décors repris des rencontres locales.
local _, ns = ...

local Z = ns.Zone
local function scene(localEvent, title, text, choices, traveler)
  local model = assert(ns.Events[localEvent], localEvent)
  local person = traveler or model
  return { zone = model.zone, tier = 0, npc = person.npc, speaker = person.speaker, scene = model.scene,
    name = title, text = text, choices = choices }
end

local function choice(label, outcome, result, effects, requires)
  local when
  if requires then
    -- « card » vérifie le deck, y compris une légendaire gagnée pendant l'expédition.
    when = { { ns.Classes[requires] and "journeyClass" or "card", requires, hide = true } }
  end
  return { label = label, outcome = outcome, result = result, effects = effects, when = when }
end

local function later(branch, hint) return { "journey", branch, hint } end
local function ward(n) return { "nextCombat", { { "absorb", n } } } end
local function fire(n) return { "nextCombat", { { "damage", n, all = true } } } end
local function might(n) return { "nextCombat", { { "apply", "force", n, self = true } } } end

-- Les noms des branches font partie de la sauvegarde. Les suites sont des
-- rencontres imposées, sans tirage dans les cases « ? » de leur destination.
local function journey(key, start, branches)
  local id = "road_" .. key
  local last = start.zone
  for branch, ev in pairs(branches) do
    assert(Z.order(ev.zone) > Z.order(start.zone))
    if Z.order(ev.zone) > Z.order(last) then last = ev.zone end
    ev.journey, ev.arrival, ev.node = id, true, true
    ns.Declare.event(id .. "_" .. branch, ev)
  end
  for _, ch in ipairs(start.choices) do
    for _, e in ipairs(ch.effects) do
      if e[1] == "journey" then
        assert(branches[e[2]], e[2])
        e[2] = id .. "_" .. e[2]
      end
    end
  end
  start.journey, start.when = id, { { "journey", last } }
  ns.Declare.event(id, start)
end

-- Westfall ------------------------------------------------------------------

local trader = { npc = "westfall_trader", speaker = "Westfall Trader" }
journey("cart", scene("goblin_peddler", "The Blue Cart",
  "A trader crouches beneath a blue cart. The Defias are cutting his traces. \"Get me to Darkshire and I'll sell to you at cost!\"", {
  choice("Drive off the bandits", "-5 HP · Discount in Duskwood",
    "A knife catches your arm. The trader ties a blue ribbon around the cut so he'll know you again.",
    { { "loseHp", 5 }, later("stall") }),
  choice("Steal his purse", "+45g · Bounty in the Wetlands",
    "You duck through the wheat. A clerk at the crossroads gets a good look at you.",
    { { "gold", 45 }, later("bounty", "danger") }),
  choice("Keep walking", "Look for the cart in Duskwood",
    "You hear a wheel crack behind you.", { later("wreck", "trade") }),
  choice("Raise your shield", "Warrior · Discount in Duskwood",
    "The knives glance off your shield. The trader ties a blue ribbon to the rim.",
    { later("stall") }, "warrior"),
}, trader), {
  stall = scene("scarlet_raven_tavern", "Blue Ribbon Prices",
    "A blue cart stands outside the inn. The trader waves you over. \"That ribbon! My stock is yours at a quarter off. Or take your fee in coin.\"", {
    choice("Browse the cart", "25% off all goods", "The trader lifts the canvas.", { { "roadShop", 25 } }),
    choice("Collect your fee", "+35g", "He presses a small purse into your palm.", { { "gold", 35 } }),
  }, trader),
  bounty = scene("stoutfist_banners", "A Price on Your Head",
    "Two Dragonmaw bounty hunters corner you at the ford. One unfolds a sketch of you beside the blue cart. \"The trader wants interest.\"", {
    choice("Face the hunters", "Fight two raiders", "The hunters throw down the sketch.", { { "fight", "event_dragonmaw" } }),
    choice("Settle the debt", "Pay 60g", "They tear up the warrant.", { { "pay", 60 } }),
    choice("Swim the rapids", "-10 HP", "You crawl out downstream, bruised and gasping.", { { "loseHp", 10 } }),
  }),
  wreck = scene("webbed_watcher", "A Broken Axle",
    "You find the blue cart abandoned in a ditch. One bottle still glints under the splintered axle.", {
    choice("Reach inside", "-4 HP · A potion", "A shard cuts your hand. The bottle is intact.", { { "loseHp", 4 }, { "potion" } }),
    choice("Salvage the brass", "+12g", "The Watch buys the fittings.", { { "gold", 12 } }),
  }),
})

journey("bell", scene("lighthouse_keeper", "The Silent Buoy",
  "\"Fog's rolling in. That bell should be ringing. Can you reach the buoy before the grain ship sails?\"", {
  choice("Swim out", "-4 HP · Cargo in the Wetlands",
    "The bell rings all night. The ship turns for Menethil.", { { "loseHp", 4 }, later("grain") }),
  choice("Signal from shore", "+5 HP · Search the Wetlands",
    "You flash the lamp from the warm tower. The fog swallows the ship.", { { "heal", 5 }, later("flotsam", "trade") }),
  choice("Freeze a path", "Mage · Cargo in the Wetlands",
    "You cross the ice dry and fix the bell.", { later("grain") }, "mage"),
}), {
  grain = scene("halloran_skins", "The Last Sack",
    "\"We heard that buoy just in time. I've a sack of grain set aside in your name. Feed my crew with it and they'll show you a trick.\"", {
    choice("Feed the crew", "Upgrade a card", "The sailors teach you a knot that holds under strain.", { { "upgrade" } }),
    choice("Bake trail bread", "+3 max HP", "The crust is thick enough to knock on.", { { "maxHp", 3 } }),
  }),
  flotsam = scene("deepwater_tavern", "Low Tide",
    "The crew made shore but lost the grain. A sailor spots the purser's chest between two rocks.", {
    choice("Dive for it", "-6 HP · +40g", "The purser pays you a share.", { { "loseHp", 6 }, { "gold", 40 } }),
    choice("Warm the survivors", "Next fight · 5 Absorb", "A sailor lends you his oilskin.", { ward(5) }),
  }),
})

journey("seeds", scene("saldean_farm", "A Handful of Rye",
  "\"The Watch wants seed for Darkshire. The ground over there grows more bones than bread. Will you take some?\"", {
  choice("Buy the seed", "Pay 15g · Harvest in Duskwood",
    "Salma sews the seeds into your hem.", { { "pay", 15 }, later("crop") }),
  choice("Take the husks", "Decoys for Duskwood",
    "You load a sack of straw on the night coach.", { later("decoy", "trade") }),
  choice("Bless the roots", "Druid · Harvest in Duskwood",
    "Green shoots unfurl between your fingers.", { later("crop") }, "druid"),
}), {
  crop = scene("night_watch_wall", "A Golden Row",
    "At the wall, the rye you brought grows a foot every hour. The first loaf is yours.", {
    choice("Share it on patrol", "Next fight · 2 Strength", "The Watch marches beside you.", { might(2) }),
    choice("Trade the loaf", "Choose an uncommon card", "The baker opens her recipe book.", { { "cardChoice", rarity = "uncommon" } }),
  }),
  decoy = scene("sven_camp", "Straw Sentries",
    "\"With your straw I can keep the wolves busy. Or we could draw them out now.\"", {
    choice("Set the decoys", "Next fight · 7 Absorb", "The sentries take the first blows.", { ward(7) }),
    choice("Draw out the pack", "Fight two worgen · +25g bonus", "A howl answers Sven.", { { "fight", "event_worgen", gold = 25 } }),
  }),
})


-- Duskwood ------------------------------------------------------------------

journey("letter", scene("weathered_grave", "Ink in the Rain",
  "A letter lies under a headstone. The address reads Menethil Harbor. Rain is washing away the name.", {
  choice("Keep it sealed", "Deliver it in the Wetlands", "You slide the letter into your coat.", { later("sealed") }),
  choice("Read it by lantern", "+20g · A clue in the Wetlands",
    "A coin falls from the fold. A map leads under the pier.", { { "gold", 20 }, later("opened", "trade") }),
  choice("Trace the holy seal", "Priest · +4 HP and deliver it",
    "The ink shines through the rain. You read the name without breaking the seal.",
    { { "heal", 4 }, later("sealed") }, "priest"),
}), {
  sealed = scene("sida_bag", "The Last Post",
    "\"My brother always sealed his letters with a thumbprint. He left his charts to whoever brought this home.\"", {
    choice("Study the charts", "Remove a card", "You cross a dead end off the route.", { { "remove" } }),
    choice("Take the postage", "+28g", "A pouch of coins hangs beneath the letterbox.", { { "gold", 28 } }),
  }),
  opened = scene("halloran_skins", "Under the Pier",
    "The map marks a loose plank. Something with a long jaw is sleeping on it.", {
    choice("Lure it away", "Pay 15g · A potion", "You buy a fish and trade it for the bottle below.", { { "pay", 15 }, { "potion" } }),
    choice("Pull the plank", "Fight at the pier · +35g bonus", "The water churns around your feet.", { { "fight", "event_crocolisk", gold = 35 } }),
    choice("Leave it sleeping", "Walk away", "You tuck the map under the plank.", {}),
  }),
})

journey("mirror", scene("viktori_monocle", "A Mirror in Two Pieces",
  "\"This glass once belonged to a captain in Booty Bay. Pick a half. I'll send the other ahead.\"", {
  choice("Take the silver half", "-3 HP · A copy in Booty Bay",
    "The shard nicks your palm. Two drops fall for every cut.", { { "loseHp", 3 }, later("silver") }),
  choice("Take the smoky half", "Hide in Booty Bay",
    "Your reflection slips out of the frame.", { later("smoke", "trade") }),
  choice("Send your shadow", "A Shadow Behind · +12g and a copy",
    "Your shadow sells the smoky half and slips aboard.", { later("silver"), { "gold", 12 } }, "shadow_behind"),
}), {
  silver = scene("bloodsail_cache", "Two of a Kind",
    "\"Hold the silver shard against the glass. Whatever I see in your hand will be in mine.\"", {
    choice("Show a card", "Copy a card", "You pocket the reflection.", { { "dupe" } }),
    choice("Show a gold piece", "+32g", "You keep at it until the glass fogs over.", { { "gold", 32 } }),
  }),
  smoke = scene("booty_bay_docks", "The Missing Passenger",
    "You step off the ship unseen. One guard counts the coins on his desk while another checks your empty berth.", {
    choice("Slip past", "Next fight · 8 Absorb", "The mist follows you up the gangway.", { ward(8) }),
    choice("Palm the coins", "50% chance of 55g or lose 5 HP", "", {
      { "gamble", 0.5, win = { { "gold", 55 } }, winText = "The coins vanish with you.",
        lose = { { "loseHp", 5 } }, loseText = "The guard catches your wrist in the till." },
    }),
  }),
})

journey("silk", scene("webbed_watcher", "A Trail of Silk",
  "\"I'm cutting cocoons off the trees. The dwarves in the Wetlands will buy good silk. Can you tell which sacs are still alive?\"", {
  choice("Sort them by hand", "-5 HP · Silk in the Wetlands",
    "A hatchling bites you. The rest of the bale is clean.", { { "loseHp", 5 }, later("spool") }),
  choice("Sell the lot", "+33g · Trouble in the Wetlands",
    "The buyer winces as the bale begins to kick.", { { "gold", 33 }, later("hatch", "danger") }),
  choice("Track the hatchlings", "Hunter · Silk in the Wetlands",
    "You follow the tiny tracks to the empty sacs.", { later("spool") }, "hunter"),
}), {
  spool = scene("ormers_revenge", "The Weaver's Cut",
    "\"The silk from Duskwood held fast. I've enough left for a lining or a bowstring.\"", {
    choice("Line your cloak", "+3 max HP", "The silk weighs almost nothing.", { { "maxHp", 3 } }),
    choice("String the bow", "Upgrade two random cards", "Ormer shows you how to test the tension.", { { "upgradeRandom", 2 } }),
    choice("Weave a golden strand", "The Golden Thread · Upgrade and +1 max HP",
      "The silk glows beneath the lining.", { { "maxHp", 1 }, { "upgrade" } }, "golden_thread"),
  }),
  hatch = scene("dun_modr_camp", "Eight Little Feet",
    "Hundreds of spiders have eaten through the buyer's tent. He waves your receipt at you.", {
    choice("Replace the tent", "Pay 28g", "The buyer hands over your receipt.", { { "pay", 28 } }),
    choice("Clear the nest", "-6 HP", "The swarm scatters up your sleeves.", { { "loseHp", 6 } }),
  }),
})

-- Wetlands ------------------------------------------------------------------

journey("anchor", scene("deepwater_tavern", "The Brass Anchor",
  "A sailor taps a brass token on the bar. \"My berth on the southbound ship. Want to buy it or work your passage?\"", {
  choice("Buy the berth", "Pay 20g · Rest in Booty Bay",
    "You fall asleep to the creak of the rigging.", { { "pay", 20 }, later("berth") }),
  choice("Sign on as crew", "Wages in Booty Bay",
    "The quartermaster signs you up for the night shift.", { later("wages", "trade") }),
  choice("Forge a ticket", "Rogue · Rest in Booty Bay",
    "No one checks the ink.", { later("berth") }, "rogue"),
}), {
  berth = scene("booty_bay_docks", "A Quiet Crossing",
    "\"Up already? A paid berth includes breakfast and the captain's morning lesson. Which first?\"", {
    choice("Stay for breakfast", "+3 max HP", "The captain fries eggs in a dented pan.", { { "maxHp", 3 } }),
    choice("Climb the rigging", "Upgrade a card", "The captain teaches you to keep your balance.", { { "upgrade" } }),
  }),
  wages = scene("bloodsail_cache", "One Watch Too Many",
    "The captain counts your wages. \"There's an extra purse for whoever clears the pirates off the pier.\"", {
    choice("Take your wages", "+18g", "The quartermaster crosses your name off the list.", { { "gold", 18 } }),
    choice("Clear the pier", "Fight pirates · +50g bonus", "Two cutlasses flash in the sun.", { { "fight", "event_bloodsail", gold = 50 } }),
    choice("Flip your coin", "The Loaded Coin · +38g", "The captain calls tails. You show him heads.", { { "gold", 38 } }, "loaded_coin"),
  }),
})

journey("egg", scene("ormers_revenge", "A Warm Egg",
  "\"This egg's too warm for a raptor. A troll down south buys them. Or we could find the mother.\"", {
  choice("Carry it south", "A buyer in Stranglethorn",
    "You tuck the egg into a wool cap.", { later("buyer", "trade") }),
  choice("Follow the tracks", "-4 HP · A nest in the Swamp",
    "A forked tail has carved a trail through the reeds.", { { "loseHp", 4 }, later("nest") }),
  choice("Scout with imps", "Legion's Call · Nest in the Swamp",
    "Your imps return covered in green mud.", { later("nest") }, "legion_call"),
}), {
  buyer = scene("zandalar_envoy", "A Tiny Crack",
    "The trader holds the egg to his ear. A beak punches through the shell. \"Better decide quickly.\"", {
    choice("Take his offer", "+22g", "The trader settles the hatchling on his shoulder.", { { "gold", 22 } }),
    choice("Let it go", "Next fight · 5 damage to all", "The hatchling circles above you.", { fire(5) }),
  }),
  nest = scene("temple_steps", "The Mother's Hoard",
    "The mother takes the egg and uncurls her tail. You see a cache of scrolls beside a pool of warm amber.", {
    choice("Read a scroll", "Choose a rare card", "You unroll a sheet of cured hide.", { { "cardChoice", rarity = "rare" } }),
    choice("Collect amber", "Next fight · 15 Absorb", "The amber hardens over your coat.", { ward(15) }),
  }),
})

journey("bone", scene("flagongut_fossil", "The Hollow Bone",
  "\"A whistle carved from a raptor bone! The marks on it match a shrine in Stranglethorn. Help me get it there?\"", {
  choice("Wrap it in oilcloth", "Pay 15g · A ritual at the shrine",
    "The whistle survives the spray on deck.", { { "pay", 15 }, later("song") }),
  choice("Try it here", "+6 HP · A hunt in Stranglethorn",
    "The tune steadies your breath. Something answers from the trees.", { { "heal", 6 }, later("hunt", "trade") }),
  choice("Bind a spirit to it", "Warlock · A ritual at the shrine",
    "A spirit guides the whistle out of the rain.", { later("song") }, "warlock"),
}), {
  song = scene("stranglethorn_fever", "Call and Response",
    "The shrine repeats the tune you play on the hollow bone, changing one note each time.", {
    choice("Echo the tune", "Copy a card", "You master the refrain.", { { "dupe" } }),
    choice("Change the ending", "Remove a card", "The echo dies away.", { { "remove" } }),
    choice("Put down the whistle", "+18g", "The keeper pays you for the instrument.", { { "gold", 18 } }),
  }),
  hunt = scene("bangalash_hunt", "A Pair of Shadows",
    "Two panthers have followed the whistle all the way from the coast. Ajeck offers to buy the lure.", {
    choice("Sell the whistle", "+12g", "She hides it in a leather pouch.", { { "gold", 12 } }),
    choice("Sound it again", "Fight panthers · +35g bonus", "The cats step out of the shade.", { { "fight", "event_panthers", gold = 35 } }),
    choice("Set the last snare", "The Last Snare · +30g and a potion",
      "You deliver both cats alive.", { { "gold", 30 }, { "potion" } }, "last_snare"),
  }),
})


-- Stranglethorn --------------------------------------------------------------

journey("reed", scene("fishing_extravaganza", "A Bottle of Rain",
  "A cork pops out of Riggle's bottle. Inside, a reed bends towards the Swamp. \"Grows wherever it hears fresh water.\"", {
  choice("Give it fresh water", "Pay 15g · A garden in the Swamp",
    "The reed drinks the whole barrel.", { { "pay", 15 }, later("garden") }),
  choice("Feed it seawater", "A crossing in the Swamp",
    "The reed stiffens into a pole.", { later("pole", "trade") }),
  choice("Call on the Grove", "Druid of the Grove · A garden",
    "Raindrops gather on every leaf.", { later("garden") }, "druid_of_the_grove"),
}), {
  garden = scene("fallow_sanctuary", "A Floating Garden",
    "Your reed puts down roots as soon as it touches the marsh. A bed of fragrant herbs floats to the surface.", {
    choice("Pick the herbs", "A potion and +12g", "Magtoor buys the stems and bottles the sap.", { { "potion" }, { "gold", 12 } }),
    choice("Eat the roots", "+3 max HP", "The roots taste of ginger.", { { "maxHp", 3 } }),
  }),
  pole = scene("misty_reed_strand", "The Long Way Round",
    "Your reed reaches the bottom of the channel. The fisherman points out a short crossing and a sandbar covered in shells.", {
    choice("Take the crossing", "Next fight · 9 Absorb", "The pole keeps you out of the mud.", { ward(9) }),
    choice("Gather shells", "-4 HP · +36g", "The broken shells cut through your boots.", { { "loseHp", 4 }, { "gold", 36 } }),
  }),
})

journey("survey", scene("hexed_partner", "The Surveyor's Chain",
  "\"The old road forks near the marsh. Can you measure the eastern stretch for me? I pay by the mile.\"", {
  choice("Mark every mile", "-5 HP · Payment in the Swamp",
    "You drag the chain over a mile of thorns.", { { "loseHp", 5 }, later("mile") }),
  choice("Trace the old map", "+25g · Audit in the Steppes",
    "You collect an advance on a perfectly straight road.", { { "gold", 25 }, later("audit", "danger") }),
  choice("Count the notches", "The Final Measure · Payment in the Swamp",
    "Three carefully spaced cuts give you the distance.", { later("mile") }, "final_measure"),
}), {
  mile = scene("stonard_outpost", "The Missing Mile",
    "\"Good thing you measured twice. The old map runs straight through a bog. You've earned your pay.\"", {
    choice("Collect the full fee", "+50g", "The commander counts out every mile.", { { "gold", 50 } }),
    choice("Study the new route", "Upgrade a card and gain 12g", "A scout marks the safe crossings.", { { "upgrade" }, { "gold", 12 } }),
  }),
  audit = scene("marshal_maxwell", "Boots Full of Mud",
    "\"Your straight road cost my scouts a pair of boots apiece. You can pay the cobbler or join the next patrol.\"", {
    choice("Pay the cobbler", "Pay 20g", "Maxwell signs the receipt.", { { "pay", 20 } }),
    choice("Join the patrol", "Fight two ogres · +30g bonus", "The patrol heads into Firegut territory.", { { "fight", "event_firegut", gold = 30 } }),
    choice("Repair the boots", "-4 HP", "You finish stitching with bleeding fingers.", { { "loseHp", 4 } }),
  }),
})

-- Swamp of Sorrows -----------------------------------------------------------

journey("ember", scene("lost_one_cook", "An Ember in a Jar",
  "\"My brother keeps a forge in the Steppes. Take him a coal from our father's hearth. Please keep it warm.\"", {
  choice("Hold the jar close", "-5 HP · Forge in the Steppes",
    "The clay burns your side.", { { "loseHp", 5 }, later("forge") }),
  choice("Pack it in moss", "Ashes in the Steppes",
    "The coal goes dark. You keep the jar.", { later("ash", "trade") }),
  choice("Rekindle the coal", "The Phoenix Crown · A hot forge",
    "The flame drinks the rain.", { later("forge") }, "phoenix_crown"),
}), {
  forge = scene("yuka_ribbly", "The Family Forge",
    "The smith lights his furnace with the old coal. \"One piece of work on the house. My father would insist.\"", {
    choice("Temper your gear", "Upgrade two random cards", "Two clear notes ring out.", { { "upgradeRandom", 2 } }),
    choice("Forge a new tool", "Choose a rare card", "The smith lays out his patterns.", { { "cardChoice", rarity = "rare" } }),
  }),
  ash = scene("tinkee_incarcinatrix", "A Pinch of Ash",
    "The smith keeps a pinch of his father's ashes. Tinkee wants the rest for a smoke test.", {
    choice("Run the test", "Next fight · 10 Absorb", "Tinkee hands you a smoke bomb.", { ward(10) }),
    choice("Sell the jar", "+20g", "The clay is still warm.", { { "gold", 20 } }),
  }),
})

journey("prison", scene("galen_escape", "A Chain of Names",
  "\"I scratched the prisoners' names on this shackle. Get it to the marshal in Blackrock. Hide it well.\"", {
  choice("Bribe a courier", "Pay 24g · Allies in Blackrock",
    "The courier hides the iron in a sack of nails.", { { "pay", 24 }, later("rescue") }),
  choice("Sell the list", "+42g · Pursuit in Blackrock",
    "The buyer wears an Anvilrage signet.", { { "gold", 42 }, later("guards", "danger") }),
  choice("Borrow a minute", "The Borrowed Hour · Allies in Blackrock",
    "You slip past the patrol between two ticks.", { later("rescue") }, "borrowed_hour"),
}), {
  rescue = scene("jail_break", "Roll Call",
    "The marshal reads the names off Galen's shackle. Three freed prisoners volunteer to help you.", {
    choice("Take the front line", "Next fight · 18 Absorb", "They lock shields at your side.", { ward(18) }),
    choice("Ask for covering fire", "Next fight · 9 damage to all", "They climb to the gallery.", { fire(9) }),
  }),
  guards = scene("kharan_mighthammer", "The Last Name",
    "The buyer added your name to the shackle. Two Anvilrage guards are coming down the stairs.", {
    choice("Stand your ground", "Fight two guards · +25g bonus", "The cell door swings open.", { { "fight", "event_jail", gold = 25 } }),
    choice("Crawl through the grate", "-9 HP", "The iron leaves a deep gash.", { { "loseHp", 9 } }),
    choice("Buy back the list", "Pay 55g", "You drop the shackle into the lava.", { { "pay", 55 } }),
  }),
})

-- Burning Steppes ------------------------------------------------------------

journey("glass", scene("cyrus_taste_of_flame", "The Glass Bridge",
  "\"I've a lens that reveals a hidden path into Blackrock. The glass is cracked. We can repair it or split it into smaller pieces.\"", {
  choice("Polish the lens", "Pay 25g · A path into Blackrock",
    "A fine line of light spills across the ash.", { { "pay", 25 }, later("path") }),
  choice("Break it apart", "A signal in Blackrock",
    "Each shard catches a different color.", { later("shards", "trade") }),
  choice("Eclipse the sun", "The Black Sun · Reveal the path",
    "The path appears in the shadow of your spell.", { later("path") }, "black_sun"),
}), {
  path = scene("dark_iron_legacy", "Over the Crucible",
    "Through Cyrus's lens you see a narrow bridge above the molten iron. A cache sits halfway across.", {
    choice("Open the cache", "Choose a rare card", "The papers inside are hot to the touch.", { { "cardChoice", rarity = "rare" } }),
    choice("Study the bridge", "Upgrade a card", "You trace a rune in the glass.", { { "upgrade" } }),
    choice("Sell the lens", "+35g", "Franclorn buys the lens for his apprentices.", { { "gold", 35 } }),
  }),
  shards = scene("molten_core", "A Flash Across the Span",
    "Lothos waves back at the flash of your broken lens. \"Aim those shards at the lava, or trade them to me.\"", {
    choice("Focus the light", "Next fight · 6 damage to all", "The shards trap a spark apiece.", { fire(6) }),
    choice("Trade the shards", "A potion", "Lothos hands you a stoppered vial.", { { "potion" } }),
  }),
})

journey("drum", scene("helendis_dragonkin", "A Drum Without a Beat",
  "A scout has stolen a signal drum. \"We heard the code just once. Will you stay up and learn it?\"", {
  choice("Practice until dawn", "-5 HP · Orders in Blackrock",
    "Your hands are raw by sunrise.", { { "loseHp", 5 }, later("orders") }),
  choice("Cut the drumhead", "Supplies in Blackrock",
    "You roll up the leather and tie it to your pack.", { later("hide", "trade") }),
  choice("Follow the Red Tempo", "The Red Tempo · Give orders",
    "Left, right, left. The scout nods.", { later("orders") }, "red_tempo"),
}), {
  orders = scene("jail_break", "The Wrong Orders",
    "\"That drum! Call their guards away or send the prisoners a signal. We have time for one beat.\"", {
    choice("Scatter the guards", "Next fight · 3 Strength", "The guards charge in the wrong direction.", { might(3) }),
    choice("Signal the prisoners", "Upgrade two random cards", "Two veterans slip out and drill you on the stairs.", { { "upgradeRandom", 2 } }),
  }),
  hide = scene("thorium_brotherhood", "A Second Skin",
    "\"Good leather on that drum. Enough for a shield strap or a pair of gloves.\"", {
    choice("Fit the strap", "Next fight · 12 Absorb", "The buckle sits snug against your arm.", { ward(12) }),
    choice("Sew the gloves", "+2 max HP", "The leather keeps the heat off your fingers.", { { "maxHp", 2 } }),
  }),
})
