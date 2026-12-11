-- RecipeManager - developer profiler (/rm perf). Only in developer builds: the TOC loads this file
-- inside a #@debug@ block, which the CurseForge packager comments out, and .pkgmeta ignores it.
-- Off, it changes nothing. On, it wraps the measured functions (inclusive times: a function's time
-- contains the time of the measured functions it calls) and the event, message and build hooks.
--   /rm perf on | off | reset | mem | <scenario name> (report, saved under that name; default 'last')
-- Copyright (C) 2026 psappz - GPL-3.0-or-later
local _, ns = ...
local RM = ns.RM

local P = {}
RM.Perf = P

local clock = debugprofilestop
local stats, events, fires = {}, {}, {}
local slices = { n = 0, t = 0, max = 0 }
local originals = {}               -- [label] = { table, key, function }
local enabled, withMem = false, false
local since = 0

local function rec(store, label)
    local r = store[label]
    if not r then
        r = { n = 0, t = 0, max = 0, kb = 0 }
        store[label] = r
    end
    return r
end

local function add(r, dt)
    r.n = r.n + 1
    r.t = r.t + dt
    if dt > r.max then r.max = dt end
end

local function finish(r, t0, m0, ...)
    add(r, clock() - t0)
    if m0 then
        local d = collectgarbage("count") - m0
        if d > 0 then r.kb = r.kb + d end
    end
    return ...
end

-- what to measure: table path, key, label; missing functions are skipped
local TARGETS = {
    { "UI", "Refresh", "UI:Refresh (full)" },
    { "UI", "RefreshSoon", "UI:RefreshSoon (requests)" },
    { "Rules", "Status", "Rules:Status" },
    { "Rules", "ShouldWarn", "Rules:ShouldWarn" },
    { "Rules", "TwinkWithProfession", "Rules:TwinkWithProfession" },
    { "Prof", "Twinks", "Professions:Twinks" },
    { "UI", "BestVendor", "UI.BestVendor (position per row)" },
    { "Data", "ProfessionName", "Data:ProfessionName" },
    { "UI", "ItemName", "UI.ItemName" },
    { "Data", "Reagents", "Data:Reagents" },
    { "Data", "RecipeInfo", "Data:RecipeInfo" },
    { "Data", "KnownByPlayer", "Data:KnownByPlayer" },
    { "Data", "ClearKnown", "Data.ClearKnown (external calls)" },
    { "Data", "MergeLearned", "Data:MergeLearned" },
    { "Proximity", "Check", "Proximity:Check" },
    { "Proximity", "UpdateZoneDot", "Proximity:UpdateZoneDot" },
    { "Proximity", "Nearest", "Proximity:Nearest" },
    { "Proximity", "Relevant", "Proximity:Relevant" },
    { "Proximity", "ComputeRelevant", "Proximity:ComputeRelevant (cache miss)" },
    { "Proximity", "BuildIndex", "Proximity:BuildIndex" },
    { "Int", "AddTooltip", "Tooltip post-call (item)" },
    { "Int", "Owned", "Syndicator Owned" },
    { "Prices", "AHPrice", "Prices:AHPrice (AH addon)" },
    { "Prices", "Evaluate", "Prices:Evaluate" },
    { "Prices", "SnapshotAll", "Prices:SnapshotAll" },
    { "Sales", "Own", "Sales:Own (Journalator)" },
    { "Merchant", "Scan", "Merchant:Scan" },
    { "Merchant", "AutoBuy", "Merchant:AutoBuy" },
    { "MerchantPanel", "Refresh", "MerchantPanel:Refresh" },
    { "Prof", "ScanTradeSkill", "Professions:ScanTradeSkill" },
    { "Prof", "ScanSkills", "Professions:ScanSkills" },
    { "Collector", "ScanTradeSkill", "Collector:ScanTradeSkill" },
    { "Copilot", "Refresh", "Copilot:Refresh" },
}

local function wrap(t, key, label)
    local fn = t[key]
    if type(fn) ~= "function" or originals[label] then return end
    originals[label] = { t, key, fn }
    local r = rec(stats, label)
    if label == "Data:RecipeInfo" then
        -- count the calls that end in a tooltip lookup (no cached entry with a skill)
        local miss = rec(stats, "Data:RecipeInfo tooltip lookups")
        t[key] = function(self, id, ...)
            local c = RM.db and RM.db.recipeInfo and RM.db.recipeInfo[id]
            if not (c and c.skill) then miss.n = miss.n + 1 end
            return finish(r, clock(), withMem and collectgarbage("count"), fn(self, id, ...))
        end
    elseif label == "UI:Refresh (full)" then
        t[key] = function(self, ...)
            local shown = RM.UI.IsOpen and RM.UI:IsOpen()
            local rr = shown and rec(stats, "UI:Refresh tab=" .. tostring(RM.UI.tab)) or rec(stats, "UI:Refresh (window closed)")
            return finish(rr, clock(), withMem and collectgarbage("count"), fn(self, ...))
        end
    else
        t[key] = function(...)
            return finish(r, clock(), withMem and collectgarbage("count"), fn(...))
        end
    end
end

local function enable()
    if enabled then return end
    enabled = true
    for _, d in ipairs(TARGETS) do
        local t = RM[d[1]]
        if type(t) == "table" then wrap(t, d[2], d[3]) end
    end
    RM.perfEvent = function(event, dt) add(rec(events, event), dt) end
    RM.perfFire = function(msg, dt) add(rec(fires, msg), dt) end
    RM.perfSlice = function(dt) add(slices, dt) end
    since = GetTime()
end

local function disable()
    if not enabled then return end
    enabled = false
    for label, o in pairs(originals) do o[1][o[2]] = o[3] originals[label] = nil end
    RM.perfEvent, RM.perfFire, RM.perfSlice = nil, nil, nil
end

local function reset()
    wipe(stats) wipe(events) wipe(fires)
    slices.n, slices.t, slices.max = 0, 0, 0
    since = GetTime()
    -- wrappers keep references to their records: rebuild them
    if enabled then disable() enable() end
end

-- cost of one measured call with an empty function (subtracted mentally from small averages)
local function overhead()
    local r = { n = 0, t = 0, max = 0, kb = 0 }
    local empty = function() end
    local t0 = clock()
    for _ = 1, 2000 do finish(r, clock(), nil, empty()) end
    return (clock() - t0) / 2000
end

local function sorted(store)
    local list = {}
    for label, r in pairs(store) do if r.n > 0 then list[#list + 1] = { label, r } end end
    table.sort(list, function(a, b) return a[2].t > b[2].t end)
    return list
end

local function line(label, r)
    return string.format("%-34s n=%-6d total=%8.1f ms  max=%6.2f ms  avg=%6.3f ms%s", label, r.n, r.t, r.max,
        r.n > 0 and r.t / r.n or 0, withMem and string.format("  +%.0f KB", r.kb) or "")
end

function P:Report()
    local out = {}
    local secs = math.max(1, GetTime() - since)
    out[#out + 1] = string.format("RecipeManager perf: %s, %.0f s since reset, overhead per sample %.4f ms%s",
        enabled and "on" or "off", secs, overhead(), withMem and ", memory on" or "")
    out[#out + 1] = "-- functions (inclusive) --"
    for i, e in ipairs(sorted(stats)) do
        if i > 30 then break end
        out[#out + 1] = line(e[1], e[2])
    end
    local tip = stats["Tooltip post-call (item)"]
    if tip and tip.n > 0 then out[#out + 1] = string.format("tooltip post-calls per second: %.2f", tip.n / secs) end
    out[#out + 1] = "-- events (all handlers) --"
    for i, e in ipairs(sorted(events)) do
        if i > 15 then break end
        out[#out + 1] = line(e[1], e[2])
    end
    out[#out + 1] = "-- internal messages (all listeners) --"
    for i, e in ipairs(sorted(fires)) do
        if i > 10 then break end
        out[#out + 1] = line(e[1], e[2])
    end
    if slices.n > 0 then out[#out + 1] = line("Data:Build slices", slices) end
    return out
end

function P:Command(arg)
    arg = arg or ""
    if arg == "on" then
        RM.db.perf = true enable() RM:Print("perf on (stays on after /reload)")
    elseif arg == "off" then
        RM.db.perf = nil disable() RM:Print("perf off")
    elseif arg == "reset" then
        reset() RM:Print("perf reset")
    elseif arg == "mem" then
        withMem = not withMem RM:Print("perf memory " .. (withMem and "on" or "off"))
    elseif not enabled then
        RM:Print("perf is off - nothing measured. Turn it on first with /rm perf on (it stays on after /reload).")
    else
        local lines = self:Report()
        for _, l in ipairs(lines) do print(l) end
        -- also kept in the saved variables (by scenario name), so it can be read from the WTF folder
        local name = (arg ~= "" and arg ~= "report") and arg or "last"
        RM.db.perfReports = RM.db.perfReports or {}
        RM.db.perfReports[name] = { t = time(), lines = lines }
        RM:Print("saved as '" .. name .. "'")
    end
end

-- on before login (for the login scenario) when it was left on
RM:On("ADDON_LOADED", function(_, name)
    if name == "RecipeManager" and RM.db and RM.db.perf then enable() end
end)

P._test = { enable = enable, disable = disable, reset = reset, stats = stats, events = events, fires = fires, slices = slices }
