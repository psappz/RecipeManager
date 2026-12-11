-- Phase 2, P1: proximity check. Relevance is cached, nothing is computed in combat, a vendor visit
-- without a new vendor does not rebuild the position index. Fails on 1.5.5.
local RM = ns.RM
local PX = RM.Proximity
RM.Print = function() end RaidNotice_AddMessage = function() end ChatTypeInfo = { RAID_WARNING = {} }
RM.settings = { muted = {}, warnDistance = 1000, warnProfessions = true }
RM.Data.ready = true
RM.Data.vendors, RM.Data.vendorsByMap = {}, { [1] = {} }
for n = 1, 40 do
  RM.Data.vendors[n] = { name = "V" .. n, points = { { 1, 0.5, 0.5 } }, recipes = { n * 10, n * 10 + 1 } }
  table.insert(RM.Data.vendorsByMap[1], n)
end
RM.Data.VendorAllowed = function() return true end
RM.WorldPos = function(_, m, x, y) return 1, x * 10000, y * 10000 end
RM.PlayerWorldPos = function() return 1, 1, 1 end            -- far away: no alert, only the dot
local statusCalls, worldCalls = 0, 0
RM.Rules.Status = function(_, id) statusCalls = statusCalls + 1 return { id = id, state = "learnable", inScope = false, bind = "BoE" } end
local wp = RM.WorldPos RM.WorldPos = function(...) worldCalls = worldCalls + 1 return wp(...) end
local combat = false InCombatLockdown = function() return combat end
local now = 1000 GetTime = function() return now end

PX:Check()
expect(statusCalls > 0, "first check computed nothing")
statusCalls = 0 now = now + 5 PX:Check()
expect(statusCalls == 0, "unchanged state: " .. statusCalls .. " status calls")
combat = true statusCalls = 0 now = now + 61 PX:Check()
expect(statusCalls == 0, "in combat: " .. statusCalls .. " status calls")
combat = false
-- a vendor visit merges observations but adds no vendor: the index stays
worldCalls = 0 RM:Fire("OBSERVATIONS_CHANGED") now = now + 5 PX:Check()
expect(worldCalls == 0, "index rebuilt after a visit (" .. worldCalls .. " conversions)")
-- a new vendor: rebuilt
RM.Data.vendorGen = (RM.Data.vendorGen or 0) + 1 worldCalls = 0 PX:Check()
expect(worldCalls > 0, "new vendor: index not rebuilt")
-- a status change (new generation) is seen at once
if RM.Rules.Invalidate then RM.Rules:Invalidate() end statusCalls = 0 PX:Check()
expect(statusCalls > 0, "after invalidation: relevance not recomputed")
return Done("proximity ok")
