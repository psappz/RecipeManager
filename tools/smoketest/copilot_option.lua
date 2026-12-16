local RM = ns.RM
RM.settings = RM.settings or {}
local s = RM.settings
s.copilot = true s.copilotLearned = true s.muted = {}
RM.db = RM.db or {}
RM.db.collect = { crafts = { r3915 = { name="Braunes Leinenhemd", out=4344, rea={[2996]=1}, lineName="Schneiderei", learned=true }, r12087 = {name="Sturmstoffschultern", out=10038, lineName="Schneiderei"} }, trainers = {} }
RM.db.recipeInfo = {}
RM.realm = RM.realm or { chars = {}, observations = {}, vendors = {}, prices = {} }
RM.char = RM.char or { focus = {} }
RM.W = RM.W
_G.ProfessionsFrame = newmock("ProfessionsFrame")
C_TradeSkillUI = {
  GetAllRecipeIDs = function() return {3915, 12087, 1257479, 435841} end,
  GetRecipeInfo = function(id) return { name = "R"..id, learned = id == 3915, relativeDifficulty = 0, icon = 1 } end,
  GetRecipeSchematic = function(id) return { outputItemID = id+1, reagentSlotSchematics = {} } end,
  GetTradeSkillLine = function() return 197, "Schneiderei", 202, 300 end,
  GetRecipeSourceText = function() return nil end,
}
-- 1.5.10: the Copilot can be switched off completely (button and panel), and on again
local function shown(f) return f and f.IsShown and f:IsShown() end
RM.Copilot:Refresh()
local host = _G.ProfessionsFrame
expect(host.rmCopilotButton and shown(host.rmCopilot), "copilot not shown when enabled")
s.copilotEnabled = false RM.Copilot:Refresh()
expect(not shown(host.rmCopilotButton), "button still shown when switched off")
expect(not shown(host.rmCopilot), "panel still shown when switched off")
s.copilotEnabled = true RM.Copilot:Refresh()
expect(shown(host.rmCopilotButton) and shown(host.rmCopilot), "not back after switching on")
-- the "x" on the panel hides it for good, also after a reload (saved setting, defaults don't override)
host.rmCopilot.close:GetScript("OnClick")(host.rmCopilot.close)
expect(s.copilot == false, "x did not switch the panel off")
expect(not shown(host.rmCopilot), "panel still shown after x")
expect(shown(host.rmCopilotButton), "button gone after x")
RecipeManagerDB = { settings = { copilot = false } }
RM:InitDB()
expect(RM.settings.copilot == false, "copilot=false not kept by InitDB")
RM.Copilot:Refresh()
expect(not shown(host.rmCopilot), "panel back after reload")
return Done("copilot option ok")
