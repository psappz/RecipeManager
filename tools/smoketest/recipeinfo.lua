-- Phase 2, P6: recipe info states. Fails on 1.5.5.
local RM = ns.RM
RM.db = RM.db or {} RM.db.recipeInfo = {}
ITEM_MIN_SKILL = "Benötigt %s (%d)" ITEM_BIND_ON_PICKUP = "Wird beim Aufheben gebunden" ITEM_BIND_ON_EQUIP = "Wird beim Anlegen gebunden"
local cached, calls = { [1] = false, [2] = true, [3] = true }, 0
local lines = {
  [1] = { { leftText = "Muster: X" } },
  [2] = { { leftText = "Muster: Y" }, { leftText = "Wird beim Aufheben gebunden" }, { leftText = "Benötigt Schneiderei (250)" } },
  [3] = { { leftText = "Formel: Z" }, { leftText = "Lehrt dich etwas." } },
}
C_Item = C_Item or {}
C_Item.IsItemDataCachedByID = function(id) return cached[id] end
C_Item.RequestLoadItemDataByID = function() end
C_TooltipInfo = { GetItemByID = function(id) calls = calls + 1 return { lines = lines[id] } end }
local i1 = RM.Data:RecipeInfo(1)
expect(not (i1 and i1.bind), "not loaded: bind assumed " .. tostring(i1 and i1.bind))
cached[1] = true lines[1][2] = { leftText = "Wird beim Aufheben gebunden" } lines[1][3] = { leftText = "Benötigt Schneiderei (100)" }
local i1b = RM.Data:RecipeInfo(1)
expect(i1b and i1b.bind == "BoP" and i1b.skill == 100, "after loading: " .. tostring(i1b and i1b.bind) .. " " .. tostring(i1b and i1b.skill))
local i2 = RM.Data:RecipeInfo(2)
expect(i2.bind == "BoP" and i2.skill == 250, "complete recipe misread")
calls = 0
for _ = 1, 20 do RM.Data:RecipeInfo(3) end
expect(calls == 1, "recipe without skill line: tooltip read " .. calls .. " times")
local i3 = RM.Data:RecipeInfo(3)
expect(i3.noSkill and i3.bind == "BoE", "no skill line: state not marked")
RM.Data.recipes = RM.Data.recipes or {} RM.Data.recipes[4] = { skillLine = 197 }
RM.settings = RM.settings or {} RM.settings.autoBuy = true RM.settings.autoBuyMax = 100 RM.settings.autoBuyQty = 3 GetItemCount = function() return 0 end
cached[4] = false
local n = RM.Merchant:BuyPlan(4, 100, nil)
expect(n == 0, "autobuy with unknown binding plans " .. tostring(n))
return Done("recipeinfo ok")
