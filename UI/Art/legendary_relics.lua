-- Reliques des chemins secrets. Les quatre textures sont dans Media/Icons.
local _, ns = ...
local A = ns.Art
local function icon(tga)
  return { tga = tga, icon = "Interface\\Icons\\" .. tga }
end

A.rarity.legendary = A.rarityText.legendary
A.relics.hourglass_of_eternity = icon("inv_relics_hourglass")
A.relics.black_anvil = icon("inv_mace_15")
A.relics.blood_pact = icon("inv_misc_gem_bloodstone_02")
A.relics.crown_of_the_fallen = icon("inv_crown_01")
