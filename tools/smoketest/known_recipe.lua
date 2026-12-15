-- 1.5.8: a learned recipe is never shown as learnable. The learned list counts even when the tooltip
-- lacks "Already known"; an unloaded item's tooltip is not remembered as "not known".
local RM = ns.RM
RM.playerName = "Monaco Stenz"
RM.realm = { chars = { ["Monaco Stenz"] = { known = { ["smoked sagefish"] = true } } } }
ITEM_SPELL_KNOWN = "Bereits bekannt"
local loaded, lines = false, { { leftText = "Rezept: Geräucherter Salbeifisch" } }
C_Item = C_Item or {}
C_Item.GetItemNameByID = function(id) return id == 21099 and "Recipe: Smoked Sagefish" or "Recipe: Other" end
C_Item.IsItemDataCachedByID = function() return loaded end
C_Item.RequestLoadItemDataByID = function() end
C_TooltipInfo = { GetItemByID = function() return { lines = lines } end }
RM.Data.ClearKnown()
expect(RM.Prof:Knows(21099), "learned list ignored: Smoked Sagefish shown as learnable")
-- another recipe, not in the list: item not loaded -> unknown now, but not remembered as unknown
expect(RM.Data:KnownByPlayer(4711) == nil, "unloaded item judged")
loaded = true lines = { { leftText = "Rezept: X" }, { leftText = "Bereits bekannt" } }
expect(RM.Data:KnownByPlayer(4711) == true, "after loading: 'Already known' not seen")
return Done("known recipe ok")
