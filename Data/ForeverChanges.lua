-- RecipeManager - recipes WoW Forever moved compared to Classic (reported by players).
-- Hand-maintained, unlike the generated Classic data before it in the TOC.
--   noVendor = { npcID = true } : this vendor no longer sells the recipe in Forever
--   drops    = { npcID, ... }   : creatures that drop it in Forever (no chance known: shown without %)
-- A recipe with no vendor left also loses its Limited Supply entry and its Classic vendor price.
local _, ns = ...
ns.ForeverChanges = {
  -- Recipe: Dragonbreath Chili: no longer at Super-Seller 680 (Desolace), drops from
  -- Searing Hatchlings (Dustwallow Marsh). GitHub #6, eniac1986
  [12239] = { noVendor = { [12246] = true }, drops = { 4323 } },
}

-- Classic tables that only describe the vendor: dropped as soon as no vendor is left
local function allVendorsGone(change)
  local left = ns.LimitedSupply[change.id]
  if not left then return true end
  for npc in pairs(left) do
    if not change.noVendor[npc] then return false end
  end
  return true
end

for id, change in pairs(ns.ForeverChanges) do
  change.id = id
  change.noVendor = change.noVendor or {}
  local limited = ns.LimitedSupply[id]
  if limited then
    local rest
    for npc, v in pairs(limited) do
      if not change.noVendor[npc] then rest = rest or {} rest[npc] = v end
    end
    if allVendorsGone(change) then
      ns.LimitedSupply[id] = nil
      if ns.VendorPrices then ns.VendorPrices[id] = nil end
    else
      ns.LimitedSupply[id] = rest
    end
  end
  if change.drops then
    local loot = { n = {} }
    for _, npc in ipairs(change.drops) do table.insert(loot.n, { npc }) end
    loot.forever = true   -- Forever source: no Classic drop chances
    ns.LootSources = ns.LootSources or {}
    ns.LootSources[id] = loot
  end
end
