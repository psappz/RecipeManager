-- RecipeManager - Rules: recipe status for the current character and warning decisions
-- Copyright (C) 2026 psappz - GPL-3.0-or-later
local _, ns = ...
local RM = ns.RM
local L = ns.L

local R = {}
RM.Rules = R

-- Is this profession in scope? Focus if set, otherwise the character's own professions.
function R:InScope(skillLine)
    local focus = RM.char.focus
    if focus and next(focus) then return focus[skillLine] == true end
    return RM.Prof:Skill(skillLine) ~= nil
end

-- the twink with this profession and the highest skill in it
-- The twink with the highest skill in that profession; with itemID only twinks that do not know the
-- recipe yet.
function R:TwinkWithProfession(skillLine, itemID)
    local best, bestSkill
    for _, name in ipairs(RM.Prof:Twinks()) do
        local c = RM.realm.chars[name]
        local sk = c.twink ~= false and c.profs and c.profs[skillLine]
        if sk and itemID and RM.Prof:Knows(itemID, name) then sk = nil end
        if sk then
            local n = tonumber(type(sk) == "table" and (sk.rank or sk.skill) or sk) or 0
            if not best or n > bestSkill then best, bestSkill = name, n end
        end
    end
    return best, best and RM.realm.chars[best].profs[skillLine]
end

local function skillNumber(sk)
    return tonumber(type(sk) == "table" and (sk.rank or sk.skill) or sk)
end

-- Returns a status table for a recipe item, optionally at a given vendor.
-- Status is asked for the same recipes again and again (tables, tooltips, proximity checks every
-- 5 s). Results are kept until something they depend on changes (messages below, settings, the
-- known-recipe cache) and at most STATUS_TTL seconds (seasons, holidays). Incomplete recipe data
-- (no skill line read from the tooltip yet) is never kept.
local statusCache, STATUS_TTL = {}, 60
R.gen = 0     -- bumped on every invalidation; caches built on status compare it
function R:Invalidate() wipe(statusCache) R.gen = R.gen + 1 end
for _, msg in ipairs({ "KNOWN_CHANGED", "PROFESSIONS_CHANGED", "PRICES_CHANGED", "OBSERVATIONS_CHANGED",
    "DATA_READY", "FOCUS_CHANGED", "SETTINGS_CHANGED" }) do
    RM:Listen(msg, function() R:Invalidate() end)
end

local compute
function R:Status(itemID, npc)
    local byNpc = statusCache[npc or 0]
    local e = byNpc and byNpc[itemID]
    local now = GetTime()
    if e and now - e[2] < STATUS_TTL then return e[1] end
    local s = compute(self, itemID, npc)
    if s and s.req then
        if not byNpc then byNpc = {} statusCache[npc or 0] = byNpc end
        byNpc[itemID] = { s, now }
    end
    return s
end

compute = function(self, itemID, npc)
    local rec = RM.Data.recipes[itemID]
    if not rec then return nil end
    local info = RM.Data:RecipeInfo(itemID) or {}
    local s = {
        id = itemID,
        skillLine = rec.skillLine,
        req = info.skill,
        bind = info.bind,            -- nil while the item is not loaded: neither BoE nor BoP is assumed
        limited = RM.Data:IsLimited(itemID, npc),
        mySkill = RM.Prof:Skill(rec.skillLine),
        inScope = self:InScope(rec.skillLine),
    }
    s.known = s.mySkill and RM.Prof:Knows(itemID) or false
    -- event recipes outside their event: not on sale, no warnings, not in the vendor lists
    local season, running = RM.Data:RecipeSeason(itemID)
    if season then s.season, s.offSeason = season, not running end
    if s.known then
        s.state, s.text, s.color = "known", L["known"], "|cff9d9d9d"
        -- I know it, but a BoE recipe can still be for a twink with the profession who does not
        local tw, twSkill
        if s.bind == "BoE" then tw, twSkill = self:TwinkWithProfession(rec.skillLine, itemID) end
        if tw then
            s.state, s.twink, s.twinkSkill = "twink", tw, skillNumber(twSkill)
            s.text = string.format(L["for %s (%d)"], tw, skillNumber(twSkill) or 0)
            s.color = "|cff8fd0ff"
        end
    elseif s.mySkill and (not s.req or s.mySkill >= s.req) then
        s.state, s.text, s.color = "learnable", L["learnable"], "|cff1eff00"
    elseif s.mySkill then
        s.state = "presale"
        s.text = string.format(L["pre-buy from skill %d (%d)"], s.req or 0, s.mySkill)
        s.color = "|cffe0c060"
    else
        local tw, twSkill = self:TwinkWithProfession(rec.skillLine, itemID)
        if tw and s.bind == "BoE" then
            s.state, s.twink, s.twinkSkill = "twink", tw, skillNumber(twSkill)
            s.text = string.format(L["for %s (%d)"], tw, twSkill or 0)
            s.color = "|cff8fd0ff"
        else
            s.state, s.text, s.color = "other", L["other profession"], "|cff9a9488"
        end
    end
    local p = RM.Prices:Evaluate(itemID, npc)
    s.vendorPrice, s.ahPrice, s.margin, s.hot, s.lux = p.vendor, p.ah, p.margin, p.hot, p.lux
    return s
end

-- Should the proximity warning include this recipe?
-- Can the character (or, for a BoE recipe, a twink) learn it now or within the set number of points?
function R:LearnableSoon(s)
    local ahead = math.max(0, tonumber(RM.settings.learnAhead) or 0)
    if s.state == "known" then return false end   -- known by me and no twink who could use it
    local skill
    if s.state == "learnable" or s.state == "presale" then skill = s.mySkill
    elseif s.state == "twink" then skill = s.twinkSkill end
    if not skill then return false end
    return not s.req or skill + ahead >= s.req
end

function R:ShouldWarn(s)
    local set = RM.settings
    if s.offSeason then return false end
    -- "never for recipes I already know": no exceptions (twinks, resale, watchlist, Limited Supply)
    if set.skipKnown and (s.known or s.state == "known") then return false end
    -- on my watchlist (and so for automatic purchase): always, as long as it is of use. A BoP recipe
    -- only if this character can learn it; a known BoE recipe can still go to a twink or be resold.
    if RM.db and RM.db.watch and RM.db.watch[s.id] then
        if s.bind == "BoP" then return s.state == "learnable" or s.state == "presale" end
        return true
    end
    -- a hot BoE recipe is worth buying to resell even if none of my characters learns it
    if set.warnLearnableOnly and not self:LearnableSoon(s) and not (s.hot and s.bind == "BoE") then return false end
    -- a BoE recipe that one of my characters already has in bags, bank or mail is not worth a warning
    -- already owned (Syndicator): no warning, unless it is worth a lot (hot or very lucrative)
    if set.skipOwned and s.bind == "BoE" and not s.known and not (s.hot or s.lux) and RM.Int and RM.Int:Owned(s.id) then return false end
    if s.limited then
        if s.bind == "BoE" then return true end
        -- BoP: only if the character could learn it (also when only the skill is missing)
        return s.state == "learnable" or s.state == "presale"
    end
    if set.warnLimitedOnly then return false end
    -- focus professions chosen: everything else (twinks, resale) only for those professions
    local focus = RM.char and RM.char.focus
    if focus and next(focus) and not focus[s.skillLine] then return false end
    if not set.warnProfessions then return s.hot end
    if s.state == "learnable" or s.state == "presale" then return s.inScope end
    if s.state == "twink" then return true end
    -- known or other profession: only worth a warning for resale
    return s.bind == "BoE" and s.hot or false
end
