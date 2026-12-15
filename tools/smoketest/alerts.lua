-- 1.5.8: focus professions are strict, warnings can be paused, at most one warning every n minutes,
-- a vendor whose arrow was closed by hand stays quiet. Fail on 1.5.7.
local RM = ns.RM
local PX, R = RM.Proximity, RM.Rules
local said = {}
RaidNotice_AddMessage = function(_, t) said[#said + 1] = t end ChatTypeInfo = { RAID_WARNING = {} }
RM.Print = function() end PlaySound = function() end SOUNDKIT = {}
RM.settings = { muted = {}, warnDistance = 1000, warnProfessions = true, alertCooldown = 5 }
RM.char = { focus = { [185] = true } }               -- focus: Cooking
RM.Data.ready = true
-- focus strict: a hot BoE Blacksmithing recipe for a twink is not worth a warning any more
local bs = { id = 1, skillLine = 164, bind = "BoE", state = "twink", hot = true }
expect(not R:ShouldWarn(bs), "focus on Cooking, still warned for Blacksmithing")
local lim = { id = 2, skillLine = 164, bind = "BoE", state = "other", limited = true }
expect(R:ShouldWarn(lim), "Limited Supply outside the focus is no longer warned")
-- cooldown and dismissal
RM.Data.vendors, RM.Data.vendorsByMap = {}, { [1] = {} }
for n = 1, 3 do RM.Data.vendors[n] = { name = "V" .. n, points = { { 1, 0.5, 0.5 } }, recipes = { n } } table.insert(RM.Data.vendorsByMap[1], n) end
local nearest = 1
PX.Nearest = function() return nearest, 50, { 1, 0.5, 0.5 } end
PX.Relevant = function() return { { id = 1 } }, 0 end
PX.UpdateZoneDot = function() end PX.BuildIndex = function() end
local pointed
RM.Arrow = { Target = function() return nil end, Point = function(_, npc) pointed = npc end, Hide = function() end }
local now = 1000 time = function() return now end
PX:Check()
expect(#said == 1, "first warning missing")
nearest = 2 now = now + 30 PX:Check()
expect(#said == 1, "second vendor warned 30 s later (cooldown 5 min)")
now = now + 300 PX:Check()
expect(#said == 2, "after the cooldown: no warning")
-- arrow to vendor 2 closed by hand: quiet for that vendor, and a new cooldown
RM:Fire("ARROW_DISMISSED", 2)
nearest = 3 now = now + 60 PX:Check()
expect(#said == 2, "warned right after the arrow was closed")
nearest = 2 now = now + 900 PX:Check()
expect(#said == 2, "dismissed vendor warned again within the hour")
nearest = 3 PX:Check()
expect(#said == 3, "other vendor after the cooldown: no warning")
-- pause
PX:SetPaused(true) nearest = 1 now = now + 4000 PX:Check()
expect(#said == 3, "warned while paused")
PX:SetPaused(false) PX:Check()
expect(#said == 4, "no warning after resuming")
return Done("alerts ok")
