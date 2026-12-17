-- Stock log: sightings of Limited Supply recipes, bought / missed / sold out, guild sightings, the tab
local RM = ns.RM
local M = RM.Merchant
local SL = RM.StockLog
RaidNotice_AddMessage = function() end ChatTypeInfo = { RAID_WARNING = {} }
RM.Print = function() end
RM.settings = { sound = false, muted = {}, shareGuild = false }
RM.realm = { observations = {}, vendors = {}, chars = {} } RM.db = { watch = { [15758] = true }, recipeInfo = {} }
RM.playerName = "Tess Amberfield"
RM.Data.vendors = { [12959] = { name = "Nergal", points = { { 1449, 0.4, 0.5 } } } }
RM.Data.recipes = { [15758] = { skillLine = 165, limited = { [12959] = { 1, 7500 } } } }
RM.Data.RecipeInfo = function() return { bind = "BoE" } end
RM.Data.MergeLearned = function() end
RM.Prof.Skill = function() return 200 end
RM.Rules.Status = function() return { lux = true, limited = true } end
UnitGUID = function() return "Creature-0-23630-1-3689425-12959-5048BE57C0" end UnitName = function() return "Nergal" end
UnitFactionGroup = function() return "Horde" end
RM.PlayerWorldPos = function() return 1, 100, 100, 1, 0.5, 0.5 end
MerchantFrame = newmock("MerchantFrame") MerchantFrame.selectedTab = 1
C_Timer.NewTicker = function() return { Cancel = function() end } end
local list = { 2287, 15758 }
GetMerchantNumItems = function() return #list end
GetMerchantItemLink = function(i) return "item:" .. list[i] end
C_Item = C_Item or {} C_Item.GetItemNameByID = function(id) return id == 15758 and "Pattern: Devilsaur Gauntlets" or "Jerky" end C_Item.GetItemQualityByID = function() return 1 end C_Item.GetItemInfoInstant = function(l) local id = tonumber(l:match("%d+")) return id, nil, nil, nil, nil, id == 15758 and 9 or 0, 1 end
RM.Data.SKILL_BY_SUBCLASS = { [1] = 165 }
C_MerchantFrame = { GetItemInfo = function(i) return { name = "x", price = 7500, stackCount = 1, numAvailable = list[i] == 15758 and 1 or -1 } end }
local now = 1797500000
time = function() return now end
-- 1. seen in stock, gone 3 minutes later without us buying: missed (one entry)
M:Scan()
now = now + 30 M:Scan()                        -- same visit, rescan: still one entry
expect(#RM.realm.stockLog == 1, "rescan made a new entry: " .. #RM.realm.stockLog)
now = now + 150 list = { 2287 } M:Scan()        -- gone
local e1 = RM.realm.stockLog[1]
expect(e1.res == "missed" and e1.gone == 180, "missed: " .. tostring(e1.res) .. " " .. tostring(e1.gone))
-- 2. next day: in stock, we buy it
now = now + 86400 list = { 2287, 15758 } M.lastNpc = 12959 M:Scan()
SL:Bought(12959, 15758, false)
list = { 2287 } now = now + 5 M:Scan()
local e2 = RM.realm.stockLog[#RM.realm.stockLog]
expect(#RM.realm.stockLog == 2 and e2.res == "bought", "bought: " .. #RM.realm.stockLog .. " " .. tostring(e2.res))
-- 3. two sold-out visits close together are one entry
now = now + 7200 M:Scan()
now = now + 600 M:Scan()
expect(#RM.realm.stockLog == 3 and RM.realm.stockLog[3].res == "out", "sold out entries: " .. #RM.realm.stockLog)
-- 4. guild sighting
SL:Sight(12959, 15758, 1, now + 60, "Rhun Calder", true)
local g = RM.realm.stockLog[4]
expect(g and g.guild and g.res == "stock", "guild sighting")
-- filters and stats
expect(#SL:List({ guild = false }) == 3, "guild filter")
expect(#SL:List({ text = "rhun" }) == 1, "search by name")
local s = SL:Stats(12959, 15758, 7)
expect(s.missed == 1 and s.bought == 1 and s.inStock == 3, "stats " .. s.missed .. "/" .. s.bought .. "/" .. s.inStock)
-- the tab: opens, lists the entries, shows the detail of a selected recipe
local saved = RM.realm
RM:InitDB()
for k, v in pairs(saved) do RM.realm[k] = v end
RM.db.watch = { [15758] = true }
RM.playerName = "Tess Amberfield"
tinsert = table.insert UISpecialFrames = {} StaticPopupDialogs = StaticPopupDialogs or {} YES, NO = "Yes", "No" GetCursorPosition = function() return 0, 0 end
local errs = {} geterrorhandler = function() return function(e) errs[#errs + 1] = tostring(e) end end
RM.UI:Toggle("stock")
expect(#errs == 0, "window: " .. table.concat(errs, " ; "))
local page = nil
for _, f in ipairs(FRAMES or {}) do end
local ok, err = pcall(function() RM.UI:Refresh() end)
expect(ok, "tab refresh: " .. tostring(err))
-- prune: 31 days later everything is gone
now = now + 31 * 86400 SL:Prune()
expect(#RM.realm.stockLog == 0, "prune")
return Done("stock log ok")
