-- 1.5.8: a recipe I already know still counts if a twink can learn it (BoE), and a hot BoE recipe is
-- worth the warning and the arrow even when nobody learns it. A known BoP recipe stays silent.
local RM = ns.RM
local R = RM.Rules
RM.playerName = "Monaco Stenz" RM.faction = "Horde"
RM.settings = { muted = {}, warnProfessions = true, warnLearnableOnly = true, learnAhead = 0 }
RM.char = { focus = {} }
RM.db = RM.db or {} RM.db.recipeInfo = {}
RM.realm = { observations = {}, vendors = {}, prices = {}, chars = {
  ["Monaco Stenz"] = { faction = "Horde", profs = { [185] = 200 }, known = { ["smoked sagefish"] = true } },
  ["Monaco Bank"]  = { faction = "Horde", profs = { [185] = 120 }, known = {} } } }
RM.Data.recipes = { [21099] = { skillLine = 185 } }
local bind, hot = "BoE", false
RM.Data.RecipeInfo = function() return { skill = 80, bind = bind } end
RM.Data.IsLimited = function() return false end
RM.Data.RecipeSeason = function() return nil end
RM.Prof.Skill = function(_, line) return line == 185 and 200 or nil end
RM.Data.BareName = function() return "smoked sagefish" end
RM.Data.KnownByPlayer = function() return true end
RM.Prices.Evaluate = function() return { hot = hot } end
RM.Prof.Twinks = function() return { "Monaco Bank" } end
local function status() R:Invalidate() return R:Status(21099) end
local s = status()
expect(s.known and s.state == "twink" and s.twink == "Monaco Bank", "known by me, twink can learn: state " .. tostring(s.state))
expect(R:ShouldWarn(s), "known by me, twink can learn: no warning/arrow")
RM.realm.chars["Monaco Bank"].known["smoked sagefish"] = true
s = status()
expect(s.state == "known" and not R:ShouldWarn(s), "everyone knows it: still warned")
hot = true s = status()
expect(R:ShouldWarn(s), "hot BoE, known by all: no warning/arrow")
bind = "BoP" s = status()
expect(not R:ShouldWarn(s), "hot BoP, known: warned")
-- on the watchlist (automatic purchase): BoE always, BoP only while learnable
RM.db.watch = { [21099] = true }
hot = false bind = "BoE" s = status()
expect(R:ShouldWarn(s), "watched BoE recipe known by all: no warning/arrow")
bind = "BoP" s = status()
expect(not R:ShouldWarn(s), "watched BoP recipe already known: warned")
RM.db.watch = nil
-- 1.5.12: "no warning for recipes this character already knows" switches all of that off
RM.settings.skipKnown = true
RM.realm.chars["Monaco Bank"].known["smoked sagefish"] = nil
bind = "BoE" hot = true s = status()
expect(s.known and not R:ShouldWarn(s), "skipKnown: known BoE (twink/hot) still warned")
RM.db.watch = { [21099] = true } s = status()
expect(not R:ShouldWarn(s), "skipKnown: watched known recipe still warned")
RM.db.watch = nil
RM.Data.KnownByPlayer = function() return false end
RM.realm.chars["Monaco Stenz"].known = {}
hot = false s = status()
expect(not s.known and R:ShouldWarn(s), "skipKnown: unknown learnable recipe no longer warned")
RM.settings.skipKnown = nil
return Done("known/twink/hot/watch ok")
