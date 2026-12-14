-- Purchases that never pass BuyMerchantItem (recipe dragged from the merchant into the bags, or another
-- addon that kept its own copy of BuyMerchantItem) still become transactions: the merchant's recipes are
-- counted when the window opens and the bags show what arrived. A purchase through BuyMerchantItem is
-- counted once, not twice; the buyback tab and other items do not count.
local RM = ns.RM
local T = RM.Tx
local function fire(ev, ...) for _, fn in ipairs(RM.eventHandlers[ev] or {}) do fn(ev, ...) end end
RM.Print = function() end
RM.realm = { observations = {}, vendors = {}, chars = { ["Monaco Stenz"] = {} } }
RM.db = RM.db or {} RM.settings = RM.settings or {}
RM.UI.ItemName = function(id) return "Muster " .. id, "|cffffffff" end
RM.Data.recipes = { [5642] = {}, [5643] = {} }
RM.playerName = "Monaco Stenz"
local items = { { id = 5642, price = 1800 }, { id = 5643, price = 2000 }, { id = 159, price = 25 } }
local bags = { [5642] = 0, [5643] = 0, [159] = 0 }
GetItemCount = function(id) return bags[id] or 0 end
GetMerchantNumItems = function() return #items end
GetMerchantItemLink = function(i) return items[i] and ("item:" .. items[i].id) or nil end
C_Item = C_Item or {}
C_Item.GetItemInfoInstant = function(l)
    local id = tonumber(tostring(l):match("%d+"))
    return id, nil, nil, nil, nil, (id == 159) and 0 or 9
end
C_MerchantFrame = { GetItemInfo = function(i) local it = items[i] return it and { name = "x", price = it.price, stackCount = 1, numAvailable = -1 } end }
MerchantFrame = { IsShown = function() return true end, selectedTab = 1 }
UnitGUID = function() return "Creature-0-0-0-0-3348-0" end
UnitName = function(u) if u == "npc" then return "Kor'geld" end return "Monaco" end
fire("MERCHANT_SHOW")
-- 1) dragged from the merchant into the bags: no BuyMerchantItem call at all
bags[5642] = 1
fire("BAG_UPDATE_DELAYED")
expect(#T:List() == 1, "drag purchase not recorded: " .. #T:List())
local tx = T:List()[1]
expect(tx and tx.item == 5642 and tx.price == 1800, "drag purchase item/price wrong")
expect(tx and tx.vendor == "Kor'geld", "vendor missing: " .. tostring(tx and tx.vendor))
-- 2) bought through BuyMerchantItem (right click): exactly one transaction
BuyMerchantItem(2, 1)
bags[5643] = 1
fire("BAG_UPDATE_DELAYED")
fire("BAG_UPDATE_DELAYED")
expect(#T:List() == 2, "right-click purchase counted " .. (#T:List() - 1) .. " times")
-- 3) not a recipe: ignored
bags[159] = 5
fire("BAG_UPDATE_DELAYED")
expect(#T:List() == 2, "non-recipe recorded")
-- 4) buyback tab: buying back a recipe you sold is no new purchase
MerchantFrame.selectedTab = 2
bags[5642] = 2
fire("BAG_UPDATE_DELAYED")
expect(#T:List() == 2, "buyback recorded as purchase")
MerchantFrame.selectedTab = 1
-- 5) sold one to the vendor, then bought one: counts from the new level
bags[5642] = 1
fire("BAG_UPDATE_DELAYED")
bags[5642] = 2
fire("BAG_UPDATE_DELAYED")
expect(#T:List() == 3, "purchase after sale not recorded: " .. #T:List())
-- 6) window closed: later bag changes are no purchases
local okc, errc = pcall(fire, "MERCHANT_CLOSED") expect(okc, "close: " .. tostring(errc)) expect(#TIMERS > 0, "no timer queued")
RunTimers()
MerchantFrame.IsShown = function() return false end
bags[5643] = 3
fire("BAG_UPDATE_DELAYED")
expect(#T:List() == 3, "bag change after close recorded")
return Done("merchant snapshot ok: " .. #T:List() .. " transactions")
