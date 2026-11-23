local RM = ns.RM
local M = RM.Merchant
RM.Print = function(_, t) print(t) end
RM.UI = RM.UI or {} RM.UI.ItemName = function(id) return "Muster " .. id, "|cff1eff00" end RM.UI.Age = function() return "2 Std." end
RM.UI.ProfName = function() return "Lederverarbeitung" end
RM.realm = { observations = { [12959] = { [15758] = { limited = true, avail = 0, soldOutSince = 1000, lastAvail = 500, price = 40000 }, [15759] = { limited = true, avail = 1 } } }, vendors = {}, chars = {} }
RM.db = RM.db or {} RM.db.watch = { [15758] = true } RM.db.recipeInfo = RM.db.recipeInfo or { [15758] = { skill = 290, bind = "BoE" }, [15759] = { skill = 285, bind = "BoP" } }
RM.Data.vendors = { [12959] = { name = "Nergal", points = {} } }
RM.Data.recipes = { [15758] = { skillLine = 165, product = 15063, limited = { [12959] = { 1, 7500 } } }, [15759] = { skillLine = 165 } }
MerchantFrame = newmock("MerchantFrame") MerchantFrame.selectedTab = 1
RM.PlayerWorldPos = function() return 1, 100, 100 end
C_Timer.NewTicker = function() return { Cancel = function() end } end
time = function() return 2000 end
RM.Rules.Status = function(_, id) return { id = id, req = 290, bind = id == 15759 and "BoP" or "BoE", color = "|cff1eff00", text = "lernbar", state = "learnable", limited = true, ahPrice = 500000, margin = 460000, hot = id == 15758 } end
RM.realm.chars = {} RM.Int = RM.Int or {} RM.Int.OwnedText = function() return nil end
RM.settings = { autoBuy = true, autoBuyMax = 50, autoBuyQty = 3 } RM.db.reagents = {} RM.Int.Owned = function() return nil end RM.Prices.AHPrice = function(_, id) return ({ [8170] = 3000, [15417] = 40000, [15063] = 130000 })[id] end
RM.Prof.Skill = function() return 300 end RM.Prof.Knows = function() return false end GetItemCount = function() return 0 end
M.lastNpc = 12959
M:StayBegin(12959)
local ok, err = pcall(RM.MerchantPanel.Refresh, RM.MerchantPanel)
local p = MerchantFrame.rmPanel
local strip = function(t) return ((t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "*")) end
local rows = {} for _, it in ipairs(p.table.data) do table.insert(rows, strip(it.name) .. "=" .. strip(it.buy)) end
return tostring(ok) .. " " .. tostring(err) .. "\nAUTO " .. strip(p.auto.text:GetText()) .. "\nROWS " .. table.concat(rows, ", ") .. "\nTITLE " .. strip(p and p.title:GetText()) .. "\nINFO " .. strip(p and p.info:GetText())
  .. "\nDETAIL " .. strip(p and p.detail.title:GetText()) .. "\n" .. strip(p and p.detail.text:GetText())
