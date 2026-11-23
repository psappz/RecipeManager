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
for i = 1, 30 do now = now + 60 ticks[#ticks]() end   -- 30 minutes nearby
local during = M.Duration(M:TimeAt(12959))
pos = { 1, 200, 200 } now = now + 10 ticks[#ticks]()   -- walked away
M:StayBegin(12959) now = now + 600 pos = { 1, 100, 100 } ticks[#ticks]() pos = { 2, 0, 0 } ticks[#ticks]()
return "during " .. during .. " | " .. table.concat(printed, " / ")
