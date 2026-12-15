-- RecipeManager - Proximity: 5 s check against vendors, raid-warning style alert, minimap dot
-- Copyright (C) 2026 psappz - GPL-3.0-or-later
local _, ns = ...
local RM = ns.RM
local L = ns.L

local PX = {}
RM.Proximity = PX

local INTERVAL = 5          -- design decision: fixed, not configurable
local REALERT = 600         -- same vendor again after 10 minutes
local RELEVANCE_TTL = 60    -- seasons and holidays; everything else invalidates explicitly
local worldIndex            -- [continent] = { { npc, wx, wy, point }, ... }
local indexGen              -- RM.Data.vendorGen the index was built for
local lastAlert = {}
local DISMISSED_QUIET = 3600  -- a vendor whose arrow you closed stays quiet for an hour
local dismissed = {}        -- [npc] = time the arrow to it was closed by hand
local lastAny = 0           -- time of the last warning at any vendor

-- Pause (minimap icon ctrl-click, /rm pause): no warnings, no arrow, no reminders until resumed or
-- the next login. Everything else keeps working.
PX.paused = false
function PX:SetPaused(v)
    self.paused = v and true or false
    RM:Print(self.paused and L["Warnings paused. Ctrl-click the minimap icon to resume."] or L["Warnings resumed."])
    RM:Fire("PAUSE_CHANGED", self.paused)
end

-- the arrow was closed by hand: no new warning for a while, and none for that vendor for an hour
RM:Listen("ARROW_DISMISSED", function(npc)
    local now = time()
    lastAny = now
    if npc then dismissed[npc] = now end
end)

-- Relevance per vendor, kept while the recipe status is unchanged (RM.Rules.gen), the bags are
-- unchanged (own recipes are skipped) and at most RELEVANCE_TTL seconds
local relevance = {}        -- [npc] = { list or false, limited, gen, time }
local function clearRelevance() wipe(relevance) end
RM:On("BAG_UPDATE_DELAYED", clearRelevance)
RM:Listen("SETTINGS_CHANGED", clearRelevance)
RM:Listen("WATCH_CHANGED", clearRelevance)     -- a recipe put on or taken off the watchlist

function PX:BuildIndex()
    worldIndex = {}
    indexGen = RM.Data.vendorGen
    for npc, v in pairs(RM.Data.vendors) do
        for _, p in ipairs(v.points) do
            local cont, wx, wy = RM:WorldPos(p[1], p[2], p[3])
            if cont then
                worldIndex[cont] = worldIndex[cont] or {}
                table.insert(worldIndex[cont], { npc, wx, wy, p })
            end
        end
    end
end

-- Recipes worth a warning at this vendor (cached, see above)
function PX:Relevant(npc)
    local c = relevance[npc]
    local now = GetTime()
    if c and c[3] == RM.Rules.gen and now - c[4] < RELEVANCE_TTL then
        if not c[1] then return nil end
        return c[1], c[2]
    end
    local list, limited = self:ComputeRelevant(npc)
    relevance[npc] = { list or false, limited, RM.Rules.gen, now }
    return list, limited
end

function PX:ComputeRelevant(npc)
    local v = RM.Data.vendors[npc]
    if not v or not RM.Data:VendorAllowed(v) or v.rep then return nil end
    local list, limited = {}, 0
    for _, id in ipairs(v.recipes) do
        local s = RM.Rules:Status(id, npc)
        if s and RM.Rules:ShouldWarn(s) then
            table.insert(list, s)
            if s.limited then limited = limited + 1 end
        end
    end
    if #list == 0 then return nil end
    return list, limited
end

-- Nearest relevant vendor point within maxYards
function PX:Nearest(maxYards)
    if not worldIndex then return end
    local cont, px, py = RM:PlayerWorldPos()
    if not cont or not worldIndex[cont] then return end
    local best, bestD, bestPoint
    for _, e in ipairs(worldIndex[cont]) do
        local dx, dy = e[2] - px, e[3] - py
        local d = math.sqrt(dx * dx + dy * dy)
        if d <= maxYards and (not bestD or d < bestD) and not RM.settings.muted[e[1]] then
            if self:Relevant(e[1]) then best, bestD, bestPoint = e[1], d, e[4] end
        end
    end
    return best, bestD, bestPoint
end

local function suppressed()
    if UnitOnTaxi("player") or InCombatLockdown() then return true end
    local inInstance = IsInInstance()
    return inInstance
end

function PX:Check()
    if not RM.Data.ready then return end
    if not worldIndex or indexGen ~= RM.Data.vendorGen then self:BuildIndex() end
    -- in combat, on a taxi or in an instance nothing is shown: no work either
    if suppressed() then
        if IsInInstance() then RM:Fire("ZONE_DOT", false) end
        return
    end
    self:UpdateZoneDot()
    local npc, d, point = self:Nearest(RM.settings.warnDistance)
    if not npc then return end
    if self.paused then return end
    local now = time()
    if lastAlert[npc] and now - lastAlert[npc] < REALERT then return end
    if dismissed[npc] and now - dismissed[npc] < DISMISSED_QUIET then return end
    -- at most one warning every n minutes (setting), across all vendors: in a city the nearest
    -- vendor changes all the time
    local gap = (tonumber(RM.settings.alertCooldown) or 5) * 60
    if now - lastAny < gap then return end
    lastAlert[npc], lastAny = now, now
    local list, limited = self:Relevant(npc)
    local v = RM.Data.vendors[npc]
    local text
    if limited > 0 then
        text = string.format(L["Recipe vendor nearby: %s (%s) - %d recipes, %d Limited Supply"], v.name, RM:FormatDistance(d), #list, limited)
    else
        text = string.format(L["Recipe vendor nearby: %s (%s) - %d recipes"], v.name, RM:FormatDistance(d), #list)
    end
    RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo["RAID_WARNING"])
    -- hot Limited Supply recipes by name, with the margin expected now
    local hot = {}
    for _, s in ipairs(list) do
        if s.limited and s.hot then table.insert(hot, s) end
    end
    if #hot > 0 then
        table.sort(hot, function(a, b) return (a.margin or 0) > (b.margin or 0) end)
        local parts = {}
        for i = 1, math.min(2, #hot) do
            local s = hot[i]
            table.insert(parts, (RM.UI.ItemName(s.id)) .. (s.margin and (" (~" .. RM:Money(s.margin) .. ")") or ""))
        end
        local line = string.format(L["HOT Limited Supply: %s"], table.concat(parts, ", "))
        if #hot > 2 then line = line .. " " .. string.format(L["+%d more"], #hot - 2) end
        RaidNotice_AddMessage(RaidWarningFrame, line, ChatTypeInfo["RAID_WARNING"])
        RM:Print(line)
    end
    if RM.settings.sound and limited > 0 then PlaySound(SOUNDKIT.RAID_WARNING, "Master") end
    local ids = {}
    for _, s in ipairs(list) do table.insert(ids, s.id) end
    if not RM.Arrow:Target() then RM.Arrow:Point(npc, point, ids) end
end

-- Yellow minimap dot: a relevant vendor somewhere in the current zone
function PX:UpdateZoneDot()
    local map = C_Map.GetBestMapForUnit("player")
    local has = false
    local list = map and RM.Data.vendorsByMap[map]
    if list then
        for _, npc in ipairs(list) do
            if not RM.settings.muted[npc] and self:Relevant(npc) then has = true break end
        end
    end
    RM:Fire("ZONE_DOT", has)
end

function PX:Start()
    if self.ticker then return end
    self.ticker = C_Timer.NewTicker(INTERVAL, function() PX:Check() end)
    self:Check()
end

local function soon() C_Timer.After(1, function() PX:Check() end) end
RM:On("ZONE_CHANGED_NEW_AREA", soon)
RM:On("PLAYER_ENTERING_WORLD", soon)
RM:On("PLAYER_CONTROL_GAINED", soon) -- e.g. after a flight
RM:Listen("DATA_READY", function() PX:BuildIndex() PX:Start() end)
-- a vendor scan changes stock and prices (relevance), but only a new vendor changes the index (vendorGen)
