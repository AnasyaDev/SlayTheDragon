-- Ordre de pioche et leçons. Les cartes gardent leurs coûts et leurs effets réels.
local _, ns = ...
ns.Tutorial.classes = {
  warrior = {
    hand = { "strike", "defend", "bloodrage", "heroic_strike", "strike" },
    title = "Build and spend Rage",
    text = "Getting angry? Good! Attacks and lost HP build Rage. Save 2 for Heroic Strike and it spends them for 5 extra damage.",
    plays = {
      { "bloodrage", "Bloodrage costs 2 HP but no mana. Play it to build Rage and draw a card." },
      { "heroic_strike", "Now hit them with Heroic Strike! Watch the Rage counter drop as you hit harder." },
    },
  },
  mage = {
    solo = { { "arcane_blast", "Start with Arcane Blast. Look beside your mana for the first Charge." },
      { "frostbolt", "Try Frostbolt. Your Charge adds damage to this hit too." } },
    hand = { "arcane_blast", "mana_shield", "frostbolt", "fireball", "mana_shield" },
    title = "Arcane Charges",
    text = "Count with me! Arcane Blast builds a Charge. Each Charge adds 1 damage to every Attack hit. Keep up to four, or spend them with Surge.",
    plays = { { "frostbolt", "Frostbolt next! Your Charge makes it hit harder and the chill weakens the enemy's attack." } },
  },
  warlock = {
    hand = { "shadow_bolt", "demon_skin", "corruption", "malefic_grasp", "shadow_bolt" },
    title = "A little Corruption",
    text = "A tiny sacrifice! Corruption trades 3 HP for damage over time. Watch the curse tick when the turn ends. Soul Shards fuel Siphon Life.",
    plays = { { "corruption", "Put Corruption on the enemy. It costs no mana. Let that little purple mark do the work!" } },
    observe = "Watch the enemy's health. Corruption dealt damage even after you stopped playing cards.",
  },
  priest = {
    hand = { "smite", "inner_fire", "sw_pain", "pw_shield", "smite" },
    title = "A touch of Insanity",
    text = "Hear that whisper? Shadow spells build Insanity. Shadow Word: Pain gives you 1 and leaves damage ticking on your target.",
    plays = { { "sw_pain", "Play SW: Pain on the enemy. See that extra point of Insanity beside your mana?" } },
  },
  rogue = {
    solo = { { "sinister_strike", "Open with Sinister Strike to build Combo." },
      { "backstab", "Backstab costs no mana. Add a second point." },
      { "eviscerate", "Now spend both points with Eviscerate." } },
    hand = { "sinister_strike", "rugged_armor_kit", "backstab", "eviscerate", "feint" },
    loan = "rugged_armor_kit",
    title = "Set up a finisher",
    text = "One, two... Build Combo with Sinister Strike and Backstab. Eviscerate spends the whole stack for 4 extra damage per point.",
    plays = {
      { "backstab", "Backstab costs no mana. Play it to add another Combo point." },
      { "eviscerate", "And... Eviscerate! The more Combo you saved, the harder it hits." },
    },
  },
  hunter = {
    solo = { { "arcane_shot", "Play Arcane Shot. Your pet joins the attack and gains Frenzy." },
      { "arcane_shot", "Play Arcane Shot again and watch your pet hit harder." } },
    hand = { "arcane_shot", "disengage", "arcane_shot", "serpent_sting", "freezing_trap" },
    title = "Two against one",
    text = "You brought a friend! Arcane Shot calls your pet. Each pet hit builds Frenzy for the next one. Your pet attacks again when you end your turn.",
    plays = { { "arcane_shot", "Arcane Shot again! Watch your pet follow your target and build Frenzy." } },
    observe = "Your pet attacks on its own at the end of your turn. Frenzy fades by 1 each round.",
  },
  druid = {
    solo = { { "wrath", "Use Wrath to shift into Moonkin Form." },
      { "thick_hide", "Play Thick Hide and watch your form and resource change." },
      { "maul", "Stay in Bear Form with Maul. Your reserve makes it stronger." } },
    hand = { "wrath", "thick_hide", "maul", "ferocious_bite", "wrath" },
    title = "One reserve, many forms",
    text = "Feathers first! Wrath takes Moonkin Form. Thick Hide shifts you to Bear for protection. Your reserve follows you. Extra shifts can cost mana.",
    plays = { { "maul", "Stay furry! Maul keeps Bear Form and hits harder with your reserve. Cat and Bear can swap without a mana tax." } },
  },
}

-- Dans ce combat seulement, mettre les vraies cartes au-dessus de la pioche
-- avant le premier tirage. Les autres cartes gardent leur ordre mélangé.
ns.ZoneRule.define("tutorial_hand", {
  always = function(o) return o and o.tutorial end,
  hooks = {
    onCombatStart = function(c)
      local lesson = ns.Tutorial.classes[c.class]
      if lesson.loan and c.enemies[1].id == "time_echo" then ns.Combat.addCard(c, lesson.loan, "draw") end
      local first = {}
      for _, id in ipairs(lesson.hand) do
        for i = #c.draw, 1, -1 do
          if c.draw[i].id == id then first[#first + 1] = table.remove(c.draw, i) break end
        end
      end
      for i = #first, 1, -1 do c.draw[#c.draw + 1] = first[i] end
    end,
  },
})
