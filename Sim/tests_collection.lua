-- Découverte persistante sans récompense rétroactive pour un simple survol.
local root = arg[0]:match("^(.*)/Sim/[^/]*$") or "."
local ns = dofile(root .. "/Sim/load.lua")(root)
local S, M, U = ns.Save, ns.Meta, ns.Util
local db = S.new()
local function seen(id) return M.discovered(db.meta, id) end
assert(seen("shadow_bolt") and not seen("chaos_bolt") and not seen("unknown"))
assert(not seen("black_sun") and not seen("destruction_shadow_bolt"))
local ex = assert(S.start(db, { class = "warlock", seed = 25 }))
ex.phase, ex.reward = "reward", { kind = "combat", cards = { "immolate", "chaos_bolt" } }
assert(not S.act(db, { "pickCard", 4 }) and not seen("immolate"))
assert(S.act(db, { "pickCard", 1 }) and seen("immolate") and not seen("chaos_bolt"))
table.remove(ex.deck)
S.settle(db)
assert(seen("immolate"))
db = S.migrate(U.copy(db))
assert(seen("immolate"))
db.meta.quests.warlock_destruction = 2
assert(seen("destruction_gift") and not seen("black_sun"))
db.meta.quests.warlock_destruction = 3
assert(seen("black_sun") and seen("destruction_shadow_bolt") and seen("destruction_immolate"))
assert(not seen("destruction_summon_imp"))
db.meta.quests.warrior_fury = 3
assert(seen("fury_left_strike"))
db = S.new()
db.meta.discovered = nil
db.journal = { { deck = { { id = "chaos_bolt" }, { id = "rough_dynamite" }, { id = "gone" } } } }
db = S.migrate(db)
assert(seen("rough_dynamite") and seen("chaos_bolt") and not seen("gone"))
assert(not seen("black_sun") and not seen("destruction_shadow_bolt") and S.validate(db))
local fromFuture = { version = S.VERSION + 1, meta = {} }
assert(S.migrate(fromFuture) == fromFuture and not fromFuture.meta.discovered)
print("Collection ALL PASS")
