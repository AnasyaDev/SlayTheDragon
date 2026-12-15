-- Choix de récompenses et bibelots de Westfall. Lancer avec lua5.1 ou luajit.
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local C, X = ns.Combat, ns.Expedition

-- Deux échelles de notes, un nombre pair et impair de références, une carte
-- d'une autre classe dans les notes, une variante et une note explicite.
local function rare(class, quest, variant)
  return { class = class, rarity = "rare", questUnlock = quest, variant = variant }
end
local sample = {
  Classes = {
    a = { bot = { rating = { x = 4, y = 8, explicit = 2, variant = 1, foreign = 1 } } },
    b = { bot = { rating = { u = 10, v = 13, w = 11 } } },
  },
  Cards = {
    x = rare("a"), y = rare("a"), u = rare("b"), v = rare("b"), w = rare("b"),
    explicit = rare("a", true), variant = rare("a", nil, true), foreign = rare("b"),
    chapterA = rare("a", true), chapterB = rare("b", true),
    chapterVariant = rare("a", true, true), unrated = rare("a"),
  },
}
local scores = dofile(root .. "/Sim/run.lua")(sample).RATING
assert(scores.chapterA == 6 and scores.chapterB == 11 and scores.explicit == 2)
assert(scores.chapterVariant == nil and scores.unrated == nil)

-- Même avec toutes les histoires terminées, aucune récompense de combat
-- hors classe, neutre ou variante. Vérifier les notes des cartes réellement offertes.
local unlock = ns.Meta.allUnlocked()
unlock.quests = {}
for id, story in pairs(ns.Quests) do unlock.quests[id] = #story.chapters end
for class in pairs(ns.Classes) do
  local exp = { class = class, unlock = unlock }
  local offered = {}
  for _, id in ipairs(X.cardPool(exp)) do
    local d = ns.Cards[id]
    assert(d.class == class and not d.neutral and not d.variant, class .. " / " .. id)
    offered[id] = true
  end
  for id, d in pairs(ns.Cards) do
    if d.class == class and d.rarity == "rare" and d.questUnlock and not d.variant then
      assert(offered[id] and ns.Run.RATING[id], id)
    end
  end
end

ns.Enemies.audit_dummy = { name = "Dummy", hp = 100, pattern = { "wait" },
  moves = { wait = { name = "Wait", intent = "buff", actions = {} } } }
local function rounds(relics, draw, mana)
  local deck = {}
  for i = 1, 40 do deck[i] = { id = "rough_dynamite" } end
  local c = C.new({ seed = 17, class = "mage", hp = 50, maxHp = 50,
    encounter = { "audit_dummy" }, deck = deck, relics = relics })
  for i = 1, 6 do
    assert(c.round == i and #c.hand == C.DRAW_PER_TURN + (draw[i] or 0), "pioche tour " .. i)
    assert(c.player.mana == C.BASE_MANA + (mana[i] or 0), "mana tour " .. i)
    C.endTurn(c)
  end
end
rounds({ "lookouts_spyglass" }, { [2] = 1, [4] = 1 }, {})
rounds({ "smugglers_lantern" }, { [3] = 1 }, { [3] = 1 })
rounds({ "lookouts_spyglass", "smugglers_lantern", "brilliant_mana_oil" },
  { [2] = 1, [3] = 1, [4] = 1 }, { [3] = 2, [6] = 1 })
print("Audit des récompenses et bibelots de Westfall — ALL PASS")
