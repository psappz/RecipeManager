-- Phase 2, P4: vendor correctness. Regressions with assertions; fail on 1.5.5.
local RM = ns.RM
local M = RM.Merchant
RM.Print = function() end RaidNotice_AddMessage = function() end ChatTypeInfo = { RAID_WARNING = {} }
RM.UI = RM.UI or {} RM.UI.ItemName = function(id) return "Muster " .. id end RM.UI.ProfName = function() return "Schneiderei" end RM.UI.Age = function() return "1" end
RM.settings = { sound = false, muted = {} }
RM.realm = { observations = {}, vendors = {}, chars = {} } RM.db = { watch = {}, recipeInfo = {} }
RM.Data.vendors = { [12959] = { name = "Nergal", points = {} } }
RM.Data.recipes = { [15758] = { skillLine = 165, limited = { [12959] = { 1, 7500 } } } }
RM.Data.RecipeInfo = function() return { bind = "BoE" } end
RM.Data.MergeLearned = function() end
RM.Prof.Skill = function() return 200 end
RM.Rules.Status = function() return { limited = true } end
local guid = "Creature-0-23630-1-3689425-12959-5048BE57C0"
UnitGUID = function() return guid end UnitName = function() return "Nergal" end
RM.PlayerWorldPos = function() return 1, 100, 100, 1, 0.5, 0.5 end
MerchantFrame = newmock("MerchantFrame") MerchantFrame.selectedTab = 1
local list = { 2287, 15758 }
local unloaded = {}
GetMerchantNumItems = function() return #list end
GetMerchantItemLink = function(i) if unloaded[i] then return nil end return list[i] and ("item:" .. list[i]) end
C_Item = C_Item or {} C_Item.GetItemInfoInstant = function(l) local id = tonumber(l:match("%d+")) if not id then return nil end return id, nil, nil, nil, nil, id == 15758 and 9 or 0, 1 end
RM.Data.SKILL_BY_SUBCLASS = { [1] = 165 }
C_MerchantFrame = { GetItemInfo = function(i) return { name = "x", price = 7500, stackCount = 1, numAvailable = list[i] == 15758 and 1 or -1 } end }
local now = 100000 time = function() return now end

-- 1. a recipe whose link is not loaded yet is not sold out (1.5.5: marked avail 0)
M:Scan()
local o = RM.realm.observations[12959][15758]
expect(o.avail == 1, "first scan: avail " .. tostring(o.avail))
now = now + 1 unloaded[2] = true M:Scan()
expect(o.avail == 1, "unloaded link counted as sold out (avail " .. tostring(o.avail) .. ")")
expect(#TIMERS > 0, "no rescan queued while a link is missing")
unloaded[2] = nil list = { 2287 } now = now + 1 M:Scan()
expect(o.avail == 0, "really missing: still detected as sold out (avail " .. tostring(o.avail) .. ")")

-- 2. BoP dialog: accepted after the vendor changed -> no purchase (1.5.5: bought whatever sat in slot 3)
local shown, hidden
StaticPopup_Show = function(name, text, _, data) shown = { name = name, data = data } end
StaticPopup_Hide = function(name) hidden = name end
list = { 1, 2, 4321 }
M.lastNpc = 12959
M.bop = { [3] = { id = 4321, skill = 197 } }
BUY_LOG = {}
BuyMerchantItem(3, 1)
expect(shown and #BUY_LOG == 0, "BoP: no dialog or bought without asking")
list = { 1, 2, 9999 }
if shown then shown.data.buy() end
expect(#BUY_LOG == 0, "BoP: bought a different item after the list changed")
list = { 1, 2, 4321 } guid = "Creature-0-23630-1-3689425-11111-5048BE57C0"
if shown then shown.data.buy() end
expect(#BUY_LOG == 0, "BoP: bought at another vendor")
guid = "Creature-0-23630-1-3689425-12959-5048BE57C0"
if shown then shown.data.buy() end
expect(#BUY_LOG == 1, "BoP: same vendor and item, confirmed, not bought (" .. #BUY_LOG .. ")")
for _, f in ipairs(RM.eventHandlers.MERCHANT_CLOSED or {}) do pcall(f, "MERCHANT_CLOSED") end
expect(hidden == "RECIPEMANAGER_BUY_BOP", "BoP dialog stays open after the vendor window closed")
return Done("merchant p4 ok")
