local RM = ns.RM
local M = RM.Merchant
RM.realm = { observations = { [1] = {
  [10] = { limited = true, avail = 0, soldOutSince = 1000, lastSoldOut = 1000, boughtAt = 1000 },        -- seen selling out
  [11] = { limited = true, avail = 0, soldOutSince = 1000, lastSoldOut = 5000 },                         -- sold out at two checks
  [12] = { limited = true, avail = 0, soldOutSince = 1000, lastSoldOut = 1000 },                         -- check long ago
} }, vendors = {}, chars = {} }
RM.Data.RestockSeconds = function() return 7500 end
time = function() return 9000 end
date = function(f, t) return tostring(t) end
local out = {}
for _, id in ipairs({ 10, 11, 12 }) do table.insert(out, id .. ": " .. tostring(M.RestockText(1, id))) end
return table.concat(out, " | ")
