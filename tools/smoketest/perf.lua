-- Developer build: /rm perf measures wrapped functions and stores named reports.
local RM = ns.RM
local printed = {}
RM.Print = function(_, t) printed[#printed + 1] = t end
RM.db = RM.db or {} RM.settings = { muted = {} }
RM.Perf:Command("x1")
expect(not (RM.db.perfReports and RM.db.perfReports.x1), "report stored while measuring is off")
RM.Perf:Command("on")
RM.Perf:Command("reset")
RM.Data.recipes = RM.Data.recipes or {}
for _ = 1, 5 do pcall(RM.Rules.ShouldWarn, RM.Rules, { id = 1, bind = "BoP", state = "other" }) end
RM.Perf:Command("x2")
local r = RM.db.perfReports and RM.db.perfReports.x2
expect(r and #r.lines >= 3, "no report lines")
local found = false
for _, l in ipairs(r and r.lines or {}) do if l:find("Rules:ShouldWarn", 1, true) and l:find("n=5", 1, true) then found = true end end
expect(found, "ShouldWarn not counted 5 times")
RM.Perf:Command("off")
return Done("perf ok: " .. (r and #r.lines or 0) .. " report lines")
