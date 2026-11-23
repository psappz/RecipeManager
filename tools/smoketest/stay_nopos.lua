local RM = ns.RM
local M = RM.Merchant
local printed = {}
RM.Print = function(_, t) table.insert(printed, t) end
RM.realm = { observations = {}, vendors = {}, chars = {} }
RM.Data.vendors = { [12959] = { name = "Nergal", points = {} } }
local pos = { 1, 100, 100 }
RM.PlayerWorldPos = function() return pos[1], pos[2], pos[3] end
local ticks = {}
C_Timer.NewTicker = function(_, f) table.insert(ticks, f) return { Cancel = function() end } end
local now = 1000
time = function() return now end
M:StayBegin(12959)
-- position lookup flaky: every other tick has no position; window reopened in between
for i = 1, 30 do
  now = now + 10
  pos = (i % 2 == 0) and { nil } or { 1, 101, 100 }
  ticks[#ticks]()
  if i % 6 == 0 then M:StayBegin(12959) end
end
return "after 5 min: " .. M:TimeAt(12959) .. " s, " .. M.Duration(M:TimeAt(12959)) .. " | " .. table.concat(printed, " / ")
