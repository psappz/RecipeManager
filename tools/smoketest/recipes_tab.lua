-- Phase 2, P2/P7: what the recipe tab asks for on every refresh is kept: recipe status (until
-- something it depends on changes) and loaded item names. Fails on 1.5.5.
local RM = ns.RM
local R = RM.Rules
RM.settings = RM.settings or {} RM.settings.muted = {}
RM.char = { focus = {} } RM.realm = { chars = {}, observations = {}, vendors = {}, prices = {} } RM.db = RM.db or { recipeInfo = {} }
RM.Data.recipes = { [100] = { skillLine = 197 } }
local infoCalls = 0
RM.Data.RecipeInfo = function() infoCalls = infoCalls + 1 return { skill = 50, bind = "BoE" } end
RM.Data.IsLimited = function() return false end
RM.Prof.Skill = function() return 60 end RM.Prof.Knows = function() return false end
local now = 1000 GetTime = function() return now end
for _ = 1, 10 do R:Status(100) end
expect(infoCalls == 1, "status computed " .. infoCalls .. " times for 10 identical requests")
RM:Fire("KNOWN_CHANGED") R:Status(100)
expect(infoCalls == 2, "status not recomputed after a change")
now = now + 61 R:Status(100)
expect(infoCalls == 3, "status older than 60 s still used")
-- incomplete data (no skill line yet) is never kept
RM.Data.RecipeInfo = function() infoCalls = infoCalls + 1 return { bind = "BoE" } end
RM.Data.recipes[101] = { skillLine = 197 } infoCalls = 0
R:Status(101) R:Status(101)
expect(infoCalls == 2, "incomplete status was cached")
-- item names: asked from the game once per session
local nameCalls = 0
C_Item = C_Item or {}
C_Item.GetItemNameByID = function(id) nameCalls = nameCalls + 1 return "Muster " .. id end
C_Item.GetItemQualityByID = function() return 1 end
C_Item.RequestLoadItemDataByID = function() end
for _ = 1, 50 do RM.UI.ItemName(4711) end
expect(nameCalls == 1, "loaded item name asked " .. nameCalls .. " times")
return Done("recipes tab ok")
