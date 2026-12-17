-- RecipeManager - stock log: every sighting of a Limited Supply recipe at a vendor, by you, your
-- characters or your guild, with how it ended (bought, missed, sold out). Kept for 30 days.
-- Copyright (C) 2026 psappz - GPL-3.0-or-later
local _, ns = ...
local RM = ns.RM

local SL = {}
RM.StockLog = SL

local KEEP = 30 * 86400      -- entries older than this are dropped
local MAX = 3000             -- and never more than this many
local SAME_VISIT = 600       -- sightings this close together by the same person are one entry
local MISSED_WINDOW = 3600   -- in stock, then gone within this time without us buying: missed

-- entry: { t = first seen, u = last seen, npc, id, avail, by = name, guild = true|nil,
--          res = "stock" | "out" | "bought" | "auto" | "missed", gone = seconds until it was gone }
local function store()
    RM.realm.stockLog = RM.realm.stockLog or {}
    return RM.realm.stockLog
end
SL.Store = store

-- newest entry for a recipe at a vendor (optionally only one by `by`)
local function latest(npc, id, by)
    local log = store()
    for i = #log, math.max(1, #log - 600), -1 do
        local e = log[i]
        if e.npc == npc and e.id == id and (not by or e.by == by) then return e, i end
    end
end

local function changed()
    if RM.Fire then RM:Fire("STOCKLOG_CHANGED") end
end

-- A sighting: avail > 0 in stock, 0 sold out. `t` is when it was seen, `by` who saw it.
function SL:Sight(npc, id, avail, t, by, guild)
    if not (npc and id and avail and t) then return end
    by = by or RM.playerName or "?"
    local log = store()
    local last = latest(npc, id)
    -- same visit: update the entry in place
    if last and last.by == by and t - (last.u or last.t) <= SAME_VISIT and t >= last.t then
        if avail > 0 then
            last.avail = avail
            if last.res == "out" then last.res = "stock" end
        elseif last.res == "stock" then
            last.res, last.gone, last.avail = "missed", math.max(60, t - last.t), 0
        end
        last.u = t
        changed()
        return last
    end
    -- in stock last time (not bought), now gone: that one was missed
    if avail <= 0 and last and last.res == "stock" and t - (last.u or last.t) <= MISSED_WINDOW then
        last.res, last.gone = "missed", math.max(60, t - (last.u or last.t))
    end
    -- a sold-out sighting right after another one adds nothing
    if avail <= 0 and last and (last.res == "out" or last.res == "missed") and t - (last.u or last.t) < 1800 then
        last.u = math.max(last.u or last.t, t)
        changed()
        return last
    end
    local e = { t = t, u = t, npc = npc, id = id, avail = avail, by = by, guild = guild or nil,
        res = avail > 0 and "stock" or "out" }
    table.insert(log, e)
    changed()
    return e
end

-- We bought it (by hand or automatically) at the open vendor
function SL:Bought(npc, id, auto)
    if not (npc and id) then return end
    local e = latest(npc, id, RM.playerName)
    local now = time()
    if not e or now - (e.u or e.t) > SAME_VISIT then
        e = SL:Sight(npc, id, 1, now, RM.playerName)
    end
    if e then
        e.res, e.u = auto and "auto" or "bought", now
        changed()
    end
end

function SL:Prune()
    local log, cut = store(), time() - KEEP
    local keep = {}
    for _, e in ipairs(log) do if (e.u or e.t) >= cut then keep[#keep + 1] = e end end
    while #keep > MAX do table.remove(keep, 1) end
    RM.realm.stockLog = keep
end

-- Entries, newest first. filter: { since = time, npc = id, watched = bool, guild = bool, text = lowercase }
function SL:List(filter)
    filter = filter or {}
    local out = {}
    local log = store()
    for i = #log, 1, -1 do
        local e = log[i]
        local ok = (not filter.since or (e.u or e.t) >= filter.since)
            and (not filter.npc or e.npc == filter.npc)
            and (filter.guild ~= false or not e.guild)
            and (not filter.watched or (RM.db.watch and RM.db.watch[e.id]))
        if ok and filter.text and filter.text ~= "" then
            local name = (RM.UI and RM.UI.ItemName and RM.UI.ItemName(e.id)) or ""
            local v = RM.Data.vendors[e.npc] or RM.realm.vendors[e.npc]
            local hay = (name .. " " .. ((v and v.name) or "") .. " " .. (e.by or "")):lower()
            ok = hay:find(filter.text, 1, true) ~= nil
        end
        if ok then out[#out + 1] = e end
    end
    return out
end

-- Summary of one recipe at one vendor over `days`: sightings in stock, bought, missed, and when
-- each happened (for the dots in the detail panel)
function SL:Stats(npc, id, days)
    local since = time() - (days or 7) * 86400
    local s = { inStock = 0, bought = 0, missed = 0, out = 0, points = {} }
    for _, e in ipairs(store()) do
        if e.npc == npc and e.id == id and e.t >= since then
            if e.res ~= "out" then s.inStock = s.inStock + 1 end
            if e.res == "bought" or e.res == "auto" then s.bought = s.bought + 1
            elseif e.res == "missed" then
                s.missed = s.missed + 1
                s.fastest = math.min(s.fastest or 1e9, e.gone or 1e9)
            elseif e.res == "out" then s.out = s.out + 1 end
            table.insert(s.points, { t = e.t, res = e.res })
        end
    end
    s.since = since
    return s
end

-- Vendors that appear in the log (for the filter), sorted by name
function SL:Vendors()
    local seen, out = {}, {}
    for _, e in ipairs(store()) do
        if not seen[e.npc] then
            seen[e.npc] = true
            local v = RM.Data.vendors[e.npc] or RM.realm.vendors[e.npc]
            out[#out + 1] = { npc = e.npc, name = (v and v.name) or ("#" .. e.npc) }
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

-- Plain text for copying (newest first)
function SL:Text(list)
    local lines = {}
    for _, e in ipairs(list) do
        local v = RM.Data.vendors[e.npc] or RM.realm.vendors[e.npc]
        lines[#lines + 1] = table.concat({ date("%Y-%m-%d %H:%M", e.t), (RM.UI.ItemName(e.id)), (v and v.name) or tostring(e.npc),
            tostring(e.avail or 0), e.by or "?", e.res .. (e.gone and (" " .. math.floor(e.gone / 60) .. "m") or "") }, ";")
    end
    return table.concat(lines, "\n")
end

RM:On("PLAYER_LOGIN", function() C_Timer.After(5, function() if RM.realm then SL:Prune() end end) end)
