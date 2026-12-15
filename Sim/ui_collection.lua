-- Progress sur un compte partiellement avancé, puis sur chaque classe.
return function(T)
  local H, check, snap = T.H, T.check, T.snap
  local pick, UI, R = T.clickOption, T.UI, T.R
  local ns = H.boot(nil)
  local meta = ns.Persist.db.meta
  meta.quests = { warlock_affliction = 3, warlock_demonology = 2, druid_feral = 3 }
  meta.discovered = { immolate = true, summon_imp = true, haunt = true, life_tap = true, chaos_bolt = true,
    incinerate = true, soul_link = true, shadow_ward = true, spell_lock = true, rough_dynamite = true }
  H.slash("")
  H.settle()
  pick("class:warlock")
  pick("ui:progress")
  pick("ptab:stories")
  H.settle()
  local cp = UI().current
  local v = cp.collection
  local function shown(b) return b and b:IsVisible() end
  local function click(b)
    local ok, why = H.mouseClick(b)
    check("UC clic réel", ok, why)
    H.settle()
  end
  local function clean()
    local t = ns.Widgets.truncatedNow()
    return #t == 0, table.concat(t, " | ")
  end
  local last = R.rect(cp.bar)[3]
  for _, b in ipairs(cp.tabBtns) do
    local rr = R.rect(b)
    check("UC onglet distinct " .. b.label._text, shown(b) and rr[1] > last and b.label:GetStringWidth() < b:GetWidth())
    last = rr[3]
  end
  check("UC Stories, chapitre suivant du compte et PNJ", v.sid == "warlock_demonology" and v.speaker._text:find("Pip")
    and shown(v.slots[1].card) and shown(v.slots[2].card) and shown(v.slots[3].back) and not shown(cp.cards[1]))
  check("UC légendaire verrouillée avec sceau et condition", shown(v.slots[3].back.seal)
    and table.concat(H.hover(v.slots[3].back)):find("Complete chapter 3"))
  check("UC histoires sans troncature", clean())
  snap("stories", true)
  click(v.stories[1])
  check("UC histoire terminée", v.sid == "warlock_affliction" and shown(v.slots[3].card) and not shown(v.slots[3].back))
  click(v.toCollection)
  check("UC passage aux légendaires", v.filter == "legends" and shown(v.library) and not shown(v.storyFrame)
    and shown(v.slots[1].card) and shown(v.slots[2].back) and not shown(v.pages))
  snap("collection-legends", true)
  click(v.owners[1])
  check("UC variantes d'une légendaire", v.filter == "everlasting_affliction" and v.slots[1].id == "soul_tithe"
    and v.slots[1].seen and not shown(v.toStories))
  click(v.owners[2])
  check("UC variantes verrouillées", not v.slots[1].seen and shown(v.slots[1].back))
  click(v.filters[1])
  check("UC classe, cartes découvertes et navigation", shown(v.slots[1].card) and v.pageCount >= 3 and shown(v.next))
  snap("collection", true)
  click(v.next)
  check("UC page suivante", v.page == 2 and not v.slots[16].seen)
  click(v.prev)
  check("UC page précédente", v.page == 1)
  for _, widget in ipairs({ v.slots[1].card, v.slots[1].back, v.library }) do
    widget:GetScript("OnMouseWheel")(widget, -1)
  end
  check("UC défilement borné sur cartes, dos et panneau", v.page == v.pageCount and not v.next.active)
  click(v.filters[2])
  check("UC carte neutre", v.slots[1].id == "rough_dynamite" and v.slots[1].seen and not v.slots[2].seen)
  pick("pclass:druid")
  click(v.owners[2])
  check("UC quatre voies de la même histoire", v.filter == "druid_of_the_claw" and v.slots[1].seen
    and v.slots[1].id == "pulverize" and v.owners[4].unlocked and not v.owners[5].unlocked)
  snap("collection-variants", true)
  pick("ptab:zones")
  check("UC onglet Zones indépendant", not shown(v.frame) and shown(cp.campaign))
  pick("ptab:cards")
  check("UC retour aux cartes par niveau", not shown(v.frame) and shown(cp.cards[1]))
  for _, cid in ipairs({ "druid", "hunter", "mage", "priest", "rogue", "warrior", "warlock" }) do
    pick("pclass:" .. cid)
    pick("ptab:stories")
    for i, sid in ipairs(ns.Quest.stories(cid)) do
      click(v.stories[i])
      local st = ns.Quests[sid]
      check("UC " .. sid .. " chapitres", v.title._text == st.name and v.slots[3].id == st.legendary)
      check("UC " .. sid .. " mise en page", clean())
    end
    pick("ptab:collection")
    for _, b in ipairs(v.owners) do
      if shown(b) then
        click(b)
        check("UC " .. b.id .. " variantes", v.slots[1].id and v.filter == b.id)
      end
    end
    pick("ptab:cards")
  end
  -- Toutes les voies disponibles, avec un exemplaire de chaque carte de base.
  -- Les variantes de Fureur et les faces du Vide passent par des tables distinctes.
  for sid in pairs(ns.Quests) do meta.quests[sid] = 3 end
  for id, d in pairs(ns.Cards) do
    if not d.variant and d.class then meta.discovered[id] = true end
  end
  local shownIds = {}
  for _, cid in ipairs({ "druid", "hunter", "mage", "priest", "rogue", "warrior", "warlock" }) do
    pick("pclass:" .. cid)
    pick("ptab:collection")
    for _, b in ipairs(v.owners) do
      if shown(b) then
        H.click(b)
        for page = 1, v.pageCount do
          if page > 1 then H.click(v.next) end
          for _, slot in ipairs(v.slots) do
            if slot.id and slot.seen then shownIds[slot.id] = true end
          end
          check("UC cartes visibles " .. b.id .. " page " .. page, clean())
        end
      end
    end
  end
  local missing = {}
  for _, d in pairs(ns.Cards) do
    if d.class and d.transforms then
      if d.spellOverride and not shownIds[d.spellOverride] then table.insert(missing, d.spellOverride) end
      for _, field in ipairs({ "transforms", "alternates", "faces" }) do
        for _, id in pairs(d[field] or {}) do
          if not shownIds[id] then table.insert(missing, id) end
        end
      end
    end
  end
  check("UC toutes les variantes et sorts des légendaires", #missing == 0, table.concat(missing, ", "))
end
