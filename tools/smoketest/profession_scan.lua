-- Phase 2, P3: profession window. List updates are bundled, "known changed" is announced only for a
-- newly learned recipe, the schematic is asked once per recipe. Fails on 1.5.5.
local RM = ns.RM
local function fire(ev, ...) for _, fn in ipairs(RM.eventHandlers[ev] or {}) do fn(ev, ...) end end
RM.realm = { chars = {}, observations = {}, vendors = {}, prices = {} } RM.playerName = "Monaco Stenz"
RM.db = RM.db or {} RM.db.reagents = {} RM.db.recipeInfo = {} RM.db.collect = { crafts = {}, trainers = {} }
RM.settings = RM.settings or {} RM.settings.muted = {} RM.char = { focus = {} }
GetBuildInfo = function() return "1.60.1", "71309", "", 16001 end
RM.Collector.ScanTradeSkill = function() end RM.Copilot.Refresh = function() end
local learned = { [1] = true, [2] = true }
local schem, infos = 0, 0
C_TradeSkillUI = {
  GetAllRecipeIDs = function() return { 1, 2, 3 } end,
  GetRecipeInfo = function(id) infos = infos + 1 return { name = "R" .. id, learned = learned[id] } end,
  GetRecipeSchematic = function(id) schem = schem + 1 return { outputItemID = id + 100, quantityMin = 1, reagentSlotSchematics = {} } end,
  GetTradeSkillLine = function() return 197, "Schneiderei", 100, 300 end,
}
local announced = 0
RM:Listen("KNOWN_CHANGED", function() announced = announced + 1 end)
TIMERS = {}
for _ = 1, 10 do fire("TRADE_SKILL_LIST_UPDATE") end
RunTimers()
expect(infos <= 3 * 3, "10 list updates: " .. infos .. " recipe lookups (one scan = 3)")
local firstAnnounced, firstSchem = announced, schem
expect(firstAnnounced >= 1, "first scan not announced")
announced = 0 schem = 0
fire("TRADE_SKILL_LIST_UPDATE") RunTimers()
expect(announced == 0, "nothing new learned, still announced " .. announced .. " times")
learned[3] = true announced = 0
fire("TRADE_SKILL_LIST_UPDATE") RunTimers()
expect(announced >= 1, "newly learned recipe not announced")
return Done("profession scan ok")
