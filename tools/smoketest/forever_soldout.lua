-- WoW Forever: a sold-out Limited Supply item is missing from the merchant list
local RM = ns.RM
local M = RM.Merchant
local msgs = {}
RaidNotice_AddMessage = function(_, t) table.insert(msgs, t) end ChatTypeInfo = { RAID_WARNING = {} }
RM.Print = function(_, t) table.insert(msgs, t) end
RM.UI = RM.UI or {} RM.UI.ItemName = function(id) return "Muster: Teufelssaurierstulpen" end RM.UI.Age = function() return "1 Std." end
RM.settings = { sound = false, muted = {} }
RM.realm = { observations = {}, vendors = {}, chars = {} } RM.db = { watch = { [15758] = true }, recipeInfo = {} }
RM.Data.vendors = { [12959] = { name = "Nergal", points = {} } }
RM.Data.recipes = { [15758] = { skillLine = 165, limited = { [12959] = { 1, 7500 } } } }
RM.Data.RecipeInfo = function() return { bind = "BoE" } end
RM.Data.MergeLearned = function() end
RM.Prof.Skill = function() return 200 end
RM.Rules.Status = function() return { lux = true, limited = true } end
UnitGUID = function() return "Creature-0-23630-1-3689425-12959-5048BE57C0" end UnitName = function() return "Nergal" end
UnitFactionGroup = function() return "Horde" end
RM.PlayerWorldPos = function() return 1, 100, 100, 1, 0.5, 0.5 end
MerchantFrame = newmock("MerchantFrame") MerchantFrame.selectedTab = 1 MerchantItem9 = newmock("i9")
C_Timer.NewTicker = function() return { Cancel = function() end } end
local list = { 2287, 15758 }   -- jerky and the pattern
GetMerchantNumItems = function() return #list end
GetMerchantItemLink = function(i) return "item:" .. list[i] end
C_Item = C_Item or {} C_Item.GetItemInfoInstant = function(l) local id = tonumber(l:match("%d+")) return id, nil, nil, nil, nil, id == 15758 and 9 or 0, 1 end
RM.Data.SKILL_BY_SUBCLASS = { [1] = 165 }
C_MerchantFrame = { GetItemInfo = function(i) return { name = "x", price = 7500, stackCount = 1, numAvailable = list[i] == 15758 and 1 or -1 } end }
local now = 100000
time = function() return now end
M:Scan()                                   -- pattern in stock
now = now + 20 list = { 2287 } M:Scan()    -- bought: disappears from the list
local o = RM.realm.observations[12959][15758]
local r1 = "avail=" .. tostring(o.avail) .. " boughtAt=" .. tostring(o.boughtAt and o.boughtAt - 100000)
now = now + 8800 M:Scan()
now = now + 200 list = { 2287, 15758 } M:Scan()
local r2 = " restock=" .. tostring(o.restock)
now = now + 30 list = { 2287 } M:Scan()
return r1 .. r2 .. " | panel: " .. ((MerchantFrame.rmPanel and MerchantFrame.rmPanel.detail.title:GetText() .. " / " .. MerchantFrame.rmPanel.info:GetText() or "no panel"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\n", " / "))
