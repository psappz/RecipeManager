local RM = ns.RM
local M = RM.Merchant
local printed = {}
RM.Print = function(_, t) table.insert(printed, t) end
RM.UI = RM.UI or {} RM.UI.ItemName = function(id) return "Muster " .. id end
RM.settings = { autoBuy = true, autoBuyMax = 5, autoBuyQty = 2 }
RM.db = RM.db or {} RM.db.watch = { [101] = true, [102] = true, [104] = true, [105] = true }
local items = { { id = 101, price = 40000, avail = 3 }, { id = 102, price = 90000, avail = 1 }, { id = 103, price = 100, avail = 1 },
  { id = 104, price = 20000, avail = 3 }, { id = 105, price = 10000, avail = -1 } }
RM.Data.RecipeInfo = function(_, id) return { bind = id == 104 and "BoP" or "BoE" } end
RM.Rules.Status = function(_, id) return { hot = id == 101, margin = 300000, bind = "BoE" } end
RM.Prof.Knows = function() return false end
GetItemCount = function() return 0 end
GetMerchantNumItems = function() return #items end
GetMerchantItemLink = function(i) return "item:" .. items[i].id end
C_Item = C_Item or {} C_Item.GetItemInfoInstant = function(l) return tonumber(l:match("%d+")), nil, nil, nil, nil, 9 end
C_Timer.After = function() end
RaidNotice_AddMessage = function() end ChatTypeInfo = { RAID_WARNING = {} }
C_MerchantFrame = { GetItemInfo = function(i) local it = items[i] return { name = "x", price = it.price, stackCount = 1, numAvailable = it.avail } end }
GetMoney = function() return 1000000 end
M.highlight = {} M.bop = {}
BUY_LOG = {}
local t = 1000
GetTime = function() return t end
M:SetTarget(105, 5) RM.db.watchTarget[105].bought = 4
for k = 1, 3 do M:AutoBuy() t = t + 1 end   -- merchant updates after the purchases: nothing more
local first = table.concat(BUY_LOG, ",")
-- money for only one more piece of 101 on a new visit
RM:Fire("NONE")
GetMoney = function() return 50000 end
M.ResetVisit()
BUY_LOG = {}
M:AutoBuy()
local strip = function(x) return (x:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
for k, v in ipairs(printed) do printed[k] = strip(v) end
return "first visit: " .. first .. " | second visit: " .. table.concat(BUY_LOG, ",") .. " | target 105: " .. RM.db.watchTarget[105].bought .. "\n" .. table.concat(printed, "\n")
