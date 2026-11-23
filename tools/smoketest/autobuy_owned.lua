local RM = ns.RM
local M = RM.Merchant
local printed = {}
RM.Print = function(_, t) table.insert(printed, t) end
RM.UI = RM.UI or {} RM.UI.ItemName = function(id) return "Muster " .. id end
RM.settings = { autoBuy = true, autoBuyMax = 5, autoBuyQty = 3 }
RM.db = RM.db or {} RM.db.watch = { [101] = true, [102] = true, [103] = true }
local items = { { id = 101, price = 10000, avail = -1 }, { id = 102, price = 10000, avail = -1 }, { id = 103, price = 10000, avail = 5 } }
local bags = { [101] = 3, [102] = 1, [103] = 0 }
GetItemCount = function(id) return bags[id] or 0 end
RM.Data.RecipeInfo = function() return { bind = "BoE" } end
RM.Rules.Status = function() return { bind = "BoE" } end
GetMerchantNumItems = function() return #items end
GetMerchantItemLink = function(i) return "item:" .. items[i].id end
C_Item = C_Item or {} C_Item.GetItemInfoInstant = function(l) return tonumber(tostring(l):match("%d+")), nil, nil, nil, nil, 9 end
RaidNotice_AddMessage = function() end ChatTypeInfo = { RAID_WARNING = {} }
C_MerchantFrame = { GetItemInfo = function(i) local it = items[i] return { name = "x", price = it.price, stackCount = 1, numAvailable = it.avail } end }
GetMoney = function() return 1000000 end
M.highlight = {} M.bop = {}
BUY_LOG = {}
local buy = BuyMerchantItem
M.ResetVisit()
M:AutoBuy()
-- the purchases arrive in the bags; the merchant list updates and AutoBuy runs again
for _, i in ipairs(BUY_LOG) do bags[items[i].id] = bags[items[i].id] + 1 end
M:AutoBuy()
local count = {}
for _, i in ipairs(BUY_LOG) do count[items[i].id] = (count[items[i].id] or 0) + 1 end
local strip = function(x) return (x:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
for k, v in ipairs(printed) do printed[k] = strip(v) end
return string.format("101 (had 3): %d, 102 (had 1): %d, 103 (had 0): %d\n%s", count[101] or 0, count[102] or 0, count[103] or 0, table.concat(printed, "\n"))
