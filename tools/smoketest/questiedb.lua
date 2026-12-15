-- QuestieDB by contract (GetLibQuestieDB, contract 6): the LibQuestieDB global and a foreign ItemDB
-- global are not read; corrections published later (contract 7) rebuild the extract once, without
-- duplicates. Fails on 1.5.8 (global only).
local RM = ns.RM
RM.realm = { chars = {}, observations = {}, vendors = {}, prices = {} } RM.settings = RM.settings or { muted = {} } RM.db = { recipeInfo = {}, collect = { crafts = {} } }
local vendorsOf = { [2] = { 77 } }
local item = { GetAllIds = function() return { 1, 2 } end, class = function(id) return id == 2 and 9 or 0 end,
  subClass = function() return 2 end, name = function(id) return "Item" .. id end,
  vendors = function(id) return vendorsOf[id] end, questRewards = function() return nil end, npcDrops = function() return nil end }
local npc = { GetAllIds = function() return {} end, name = function() return "N" end, spawns = function() return {} end,
  friendlyToFaction = function() return "AH" end, subName = function() return nil end }
local listener
local lib = { Item = item, Npc = npc, Object = { GetAllIds = function() return {} end }, Quest = { GetAllIds = function() return {} end },
  RegisterCorrectionsChangedCallback = function(name, f) listener = name == "RecipeManager" and f end }
local asked
GetLibQuestieDB = function(contract, name) asked = { contract, name } return lib end
_G.LibQuestieDB = setmetatable({}, { __index = function() error("LibQuestieDB global read") end })
_G.ItemDB = { foreign = true }
RM.Proximity.Start = function() end RM.Proximity.BuildIndex = function() end
local pending
C_Timer.NewTicker = function(_, f) pending = f return { Cancel = function() pending = nil end } end
local function runTicks() for _ = 1, 20 do if pending then pending() end end end
expect(RM.Data:QuestieAvailable(), "QuestieDB not available")
expect(asked and asked[1] == 6 and asked[2] == "RecipeManager", "not asked by contract and name")
expect(ns.Q.Item == item, "entities not taken from the library")
local done = false
RM.Data:Build(function() done = true end) runTicks()
expect(done and RM.Data.recipes[2] ~= nil, "build failed")
expect(listener ~= nil, "no correction listener registered")
-- Questie corrects items: one rebuild, a new vendor appears, nothing doubled
vendorsOf[2] = { 77, 88 }
TIMERS = {}
listener({ Item = true }) listener({ Npc = true })
RunTimers() runTicks()
local rec = RM.Data.recipes[2]
expect(rec and #rec.vendors == 2, "correction not picked up: " .. tostring(rec and #rec.vendors))
expect(RM.Data.vendors[77] and #RM.Data.vendors[77].recipes == 1, "vendor recipes doubled after rebuild")
-- other types are ignored
TIMERS = {} listener({ Quest = true })
expect(#TIMERS == 0, "rebuild for a quest correction")
return Done("questiedb ok")
