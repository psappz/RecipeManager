-- Phase 2, decision 2: a BoE recipe one of my characters already owns is skipped, unless it is hot or
-- very lucrative. Fails on 1.5.5 (hot/lux owned recipes were skipped too).
local RM = ns.RM
RM.settings = { skipOwned = true, warnProfessions = true, muted = {} }
RM.Int = RM.Int or {} RM.Int.Owned = function() return true end
local R = RM.Rules
local base = { id = 1, bind = "BoE", state = "twink", known = false }
local function s(extra) local t = {} for k, v in pairs(base) do t[k] = v end for k, v in pairs(extra or {}) do t[k] = v end return t end
expect(not R:ShouldWarn(s()), "owned, ordinary: warned")
expect(R:ShouldWarn(s({ hot = true })), "owned but hot: skipped")
expect(R:ShouldWarn(s({ lux = true })), "owned but very lucrative: skipped")
RM.Int.Owned = function() return false end
expect(R:ShouldWarn(s()), "not owned: skipped")
return Done("owned rule ok")
