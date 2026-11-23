local RM = ns.RM
local M = RM.Merchant
local msgs = {}
RaidNotice_AddMessage = function(_, t) table.insert(msgs, t) end ChatTypeInfo = { RAID_WARNING = {} }
RM.Print = function() end
RM.UI = RM.UI or {} RM.UI.ItemName = function(id) return "Muster " .. id end
RM.settings = { sound = false, muted = {} }
RM.realm = { observations = {}, vendors = {}, chars = {} } RM.db = { watch = { [15758] = true }, recipeInfo = {} }
RM.Data.vendors = { [12959] = { name = "Nergal", points = {} } }
RM.Data.recipes = { [15758] = { limited = { [12959] = { 1, 7500 } } } }
RM.Data.RecipeInfo = function() return { bind = "BoE" } end
RM.Prof.Skill = function() return 200 end
RM.Rules.Status = function() return { lux = true, limited = true } end
UnitGUID = function() return "Creature-0-0-0-0-12959-0" end UnitName = function() return "Nergal" end
UnitFactionGroup = function() return "Horde" end
RM.PlayerWorldPos = function() return 1, 100, 100, 1, 0.5, 0.5 end
local avail = 1
GetMerchantNumItems = function() return 1 end
GetMerchantItemLink = function() return "item:15758" end
C_Item = C_Item or {} C_Item.GetItemInfoInstant = function() return 15758, nil, nil, nil, nil, 9, 1 end
RM.Data.SKILL_BY_SUBCLASS = { [1] = 165 }
C_MerchantFrame = { GetItemInfo = function() return { name = "x", price = 7500, stackCount = 1, numAvailable = avail } end }
local now = 100000
time = function() return now end
local function scan() local ok, e = pcall(function() M:Scan() end) if not ok then table.insert(msgs, "ERR " .. tostring(e)) end end
scan()               -- in stock
now = now + 20 avail = 0 scan()   -- bought: sold out while watching
local o = RM.realm.observations[12959][15758]
local r1 = "boughtAt=" .. tostring(o.boughtAt and o.boughtAt - 100000)
now = now + 8800 scan()   -- still sold out after 146 min
now = now + 200 avail = 1 scan()  -- back after ~150 min
local r2 = " restock=" .. tostring(o.restock)
-- reminder
avail = 0 now = now + 30 scan()
local ticker
C_Timer.NewTicker = function(_, f) ticker = f return { Cancel = function() end } end
for _, fn in ipairs(RM.eventHandlers.MERCHANT_CLOSED or {}) do fn("MERCHANT_CLOSED") end
if ticker then ticker() end
return r1 .. r2 .. " | " .. table.concat(msgs, " || ")
