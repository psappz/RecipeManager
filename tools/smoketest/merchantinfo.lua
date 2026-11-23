local RM = ns.RM
local M = RM.Merchant
RM.Print = function() end
RM.UI = RM.UI or {} RM.UI.ItemName = function(id) return "Muster " .. id end RM.UI.Age = function() return "2 Std." end
RM.realm = { observations = { [12959] = { [15758] = { limited = true, avail = 0, soldOutSince = 1000, lastAvail = 500 }, [15759] = { limited = true, avail = 1 } } }, vendors = {}, chars = {} }
RM.db = { watch = { [15758] = true } }
RM.Data.vendors = { [12959] = { name = "Nergal", points = {} } }
RM.Data.recipes = { [15758] = { limited = { [12959] = { 1, 7500 } } } }
MerchantFrame = newmock("MerchantFrame") MerchantFrame.selectedTab = 1 MerchantItem9 = newmock("item9")
RM.PlayerWorldPos = function() return 1, 100, 100 end
C_Timer.NewTicker = function() return { Cancel = function() end } end
time = function() return 2000 end
M.lastNpc = 12959
M:StayBegin(12959)
local captured
local orig = RM.W.Panel
RM.W.Panel = function(...) local p = orig(...) local ok = p ~= nil return p end
local ok, err = pcall(M.ShowInfo)
return (M.InfoText() or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. " || show " .. tostring(ok) .. " " .. tostring(err)
