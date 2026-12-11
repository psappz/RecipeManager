-- Phase 2, P8: the first tooltip error is reported once; Auctionator's burst of DB updates gives one
-- price snapshot. Fails on 1.5.5.
local RM = ns.RM
local printed = {}
RM.realm = { chars = {}, observations = {}, vendors = {}, prices = {}, sales = {} } RM.db = RM.db or { recipeInfo = {} } RM.settings = RM.settings or { muted = {} } RM.char = RM.char or { focus = {} }
RM.Print = function(_, t) printed[#printed + 1] = t end
local post
TooltipDataProcessor = { AddTooltipPostCall = function(_, f) post = f end }
Enum = { TooltipDataType = { Item = 0 } }
RM.Int.AddTooltip = function() error("boom") end
RM.Int:HookTooltip()
for _ = 1, 3 do if post then post(GameTooltip, { id = 4711 }) end end
expect(#printed == 1 and printed[1]:find("4711", 1, true), "tooltip errors printed " .. #printed .. " times")
-- price snapshots
local snaps = 0
RM.Prices.SnapshotAll = function() snaps = snaps + 1 end
local cb
Auctionator = { API = { v1 = { RegisterForDBUpdate = function(_, f) cb = f end } } }
TIMERS = {}
RM:Fire("DATA_READY")
for _ = 1, 20 do if cb then cb() end end
RunTimers()
expect(snaps <= 2, "20 Auctionator updates: " .. snaps .. " snapshots")
return Done("tooltip/snapshot ok")
