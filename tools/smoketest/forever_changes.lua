-- Recipes WoW Forever moved (Data/ForeverChanges.lua): Recipe: Dragonbreath Chili (12239) is no
-- longer sold by Super-Seller 680 (12246) and drops from Searing Hatchlings (4323). GitHub #6.
-- Fails on 1.5.12 (vendor, Limited Supply and Classic price still there).
local RM = ns.RM
RM.realm = { chars = {}, observations = {}, vendors = {}, prices = {} } RM.settings = RM.settings or { muted = {} } RM.db = { recipeInfo = {}, collect = { crafts = {} } }
expect(ns.LimitedSupply[12239] == nil, "still Limited Supply")
expect(ns.VendorPrices[12239] == nil, "Classic vendor price still used for the margin")
expect(ns.LimitedSupply[12227] ~= nil, "other recipes of the same vendor lost their Limited Supply entry")
local loot = ns.LootSources[12239]
expect(loot and loot.forever and loot.n[1][1] == 4323, "no Forever drop source")
local questieVendors = { [12239] = { 12246 }, [12227] = { 12246 } }
local item = { GetAllIds = function() return { 12239, 12227 } end, class = function() return 9 end,
  subClass = function() return 5 end, name = function(id) return "Item" .. id end,
  vendors = function(id) return questieVendors[id] end, questRewards = function() return nil end, npcDrops = function() return nil end }
local npc = { GetAllIds = function() return {} end, name = function() return "N" end, spawns = function() return {} end,
  friendlyToFaction = function() return "AH" end, subName = function() return nil end }
GetLibQuestieDB = function() return { Item = item, Npc = npc, Object = { GetAllIds = function() return {} end }, Quest = { GetAllIds = function() return {} end } } end
RM.Proximity.Start = function() end RM.Proximity.BuildIndex = function() end
local pending
C_Timer.NewTicker = function(_, f) pending = f return { Cancel = function() pending = nil end } end
expect(RM.Data:QuestieAvailable(), "QuestieDB not available")
local done = false
RM.Data:Build(function() done = true end)
for _ = 1, 20 do if pending then pending() end end
expect(done, "build failed")
local chili, other = RM.Data.recipes[12239], RM.Data.recipes[12227]
expect(chili and chili.vendors == nil, "Dragonbreath Chili still has a vendor")
expect(chili and chili.limited == nil, "Dragonbreath Chili still limited")
expect(#questieVendors[12239] == 1, "QuestieDB's vendor list was changed")
expect(other and #other.vendors == 1, "the vendor's other recipes are gone")
local v = RM.Data.vendors[12246]
expect(v and #v.recipes == 1 and v.recipes[1] == 12227, "vendor still lists Dragonbreath Chili")
return Done("forever changes ok")
