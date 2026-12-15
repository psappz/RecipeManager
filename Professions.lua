-- RecipeManager - Professions: skill lines of all characters, known recipes, reagents
-- Copyright (C) 2026 psappz - GPL-3.0-or-later
local _, ns = ...
local RM = ns.RM

local P = {}
RM.Prof = P

local function charRecord()
    local chars = RM.realm.chars
    local me = chars[RM.playerName]
    if not me then
        me = { known = {}, profs = {}, twink = true }
        chars[RM.playerName] = me
    end
    local _, class = UnitClass("player")
    me.class = class
    me.level = UnitLevel("player")
    me.faction = RM.faction
    me.seen = time()
    return me
end
P.Me = charRecord

-- Skill lines (Forever: C_SkillInfo, Classic: global API)
function P:ScanSkills()
    if not RM.realm then return end
    local me = charRecord()
    local profs = {}
    if C_SkillInfo and C_SkillInfo.GetNumSkillLines then
        for i = 1, C_SkillInfo.GetNumSkillLines() do
            local s = C_SkillInfo.GetSkillLineInfo(i)
            if s and not s.isHeader and s.skillID then
                profs[s.skillID] = s.rank
            end
        end
    elseif GetNumSkillLines then
        -- Classic fallback: match by localized name is not reliable; store by name only
        for i = 1, GetNumSkillLines() do
            local name, isHeader, _, rank = GetSkillLineInfo(i)
            if name and not isHeader then profs[name] = rank end
        end
    end
    -- keep only professions we know about
    local clean = {}
    for _, id in ipairs(RM.Data.PROFESSION_ORDER) do
        if profs[id] then clean[id] = profs[id] end
    end
    for _, id in ipairs({ 182, 186, 393 }) do -- gathering, shown in twink list
        if profs[id] then clean[id] = profs[id] end
    end
    me.profs = clean
    RM:Fire("PROFESSIONS_CHANGED")
end

function P:Skill(skillLine, charName)
    local c = RM.realm.chars[charName or RM.playerName]
    return c and c.profs and c.profs[skillLine]
end

-- Learned recipe names from the open profession window
local stored = {}        -- recipes whose reagents were stored this session (the schematic is asked once)
local announced = false  -- first scan of the session always announces
function P:ScanTradeSkill()
    if not RM.realm then return end
    local me = charRecord()
    me.known = me.known or {}
    local added = false
    if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs then
        local ok, ids = pcall(C_TradeSkillUI.GetAllRecipeIDs)
        if not ok or not ids then return end
        for _, recipeID in ipairs(ids) do
            local info = C_TradeSkillUI.GetRecipeInfo(recipeID)
            if info and info.learned and info.name then
                local key = info.name:lower()
                if not me.known[key] then me.known[key] = true added = true end
                if not stored[recipeID] then stored[recipeID] = true self:StoreReagents(recipeID) end
            end
        end
    elseif GetNumTradeSkills then
        for i = 1, GetNumTradeSkills() do
            local name, kind = GetTradeSkillInfo(i)
            if name and kind ~= "header" and not me.known[name:lower()] then me.known[name:lower()] = true added = true end
        end
    end
    me.seen = time()
    -- the list update fires on every craft and filter change: only a newly learned recipe is news
    if added or not announced then announced = true RM:Fire("KNOWN_CHANGED") end
end

function P:StoreReagents(recipeID)
    if not (C_TradeSkillUI.GetRecipeSchematic) then return end
    local ok, s = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
    if not ok or not s or not s.outputItemID then return end
    local list = {}
    for _, slot in ipairs(s.reagentSlotSchematics or {}) do
        local r = slot.reagents and slot.reagents[1]
        if r and r.itemID then list[r.itemID] = slot.quantityRequired or 1 end
    end
    local qty = s.quantityMin or 1
    RM.db.reagents[s.outputItemID] = { reagents = list, qty = qty }
end

-- Does character `name` know the recipe item?
-- Known if the character's learned list (read in the profession window) has it, or, for the
-- current character, if the tooltip says "Already known". Either is enough: the tooltip does not
-- always show the line (e.g. Smoked Sagefish in Forever), and the list is only as fresh as the last
-- visit to the profession window.
function P:Knows(itemID, name)
    local c = RM.realm.chars[name or RM.playerName]
    local bare = RM.Data:BareName(itemID)
    if bare and c and c.known and c.known[bare] then return true end
    if not name or name == RM.playerName then
        return RM.Data:KnownByPlayer(itemID) or false
    end
    return false
end

-- Twinks: same account, same realm (= ruleset), same faction, ticked as twink
function P:Twinks()
    local list = {}
    for name, c in pairs(RM.realm.chars) do
        if name ~= RM.playerName and c.faction == RM.faction then
            table.insert(list, name)
        end
    end
    table.sort(list)
    return list
end

RM:On("SKILL_LINES_CHANGED", function() P:ScanSkills() end)
-- bundled: the window sends many list updates in a row (opening, filters, every craft)
local scanPending = false
local function scanSoon(delay)
    if scanPending then return end
    scanPending = true
    C_Timer.After(delay or 0.3, function() scanPending = false P:ScanTradeSkill() end)
end
P.ScanSoon = scanSoon
RM:On("TRADE_SKILL_LIST_UPDATE", function() scanSoon() end)
RM:On("TRADE_SKILL_SHOW", function() scanSoon(0.5) end)
RM:On("CRAFT_UPDATE", function() scanSoon() end)
RM:On("PLAYER_LEVEL_UP", function() charRecord() end)
