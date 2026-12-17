-- RecipeManager - Database: recipe extract from QuestieDB, Limited Supply list, learned vendors
-- Copyright (C) 2026 psappz - GPL-3.0-or-later
local _, ns = ...
-- QuestieDB entities (resolved in Database.lua; the ItemDB/NpcDB globals can be taken by other addons)
ns.Q = ns.Q or {}
local Q = ns.Q
local RM = ns.RM
local L = ns.L

local DB = {}
RM.Data = DB

-- QuestieDB, asked for by contract and name (QuestieDB 1.1.12+, contract 6), once, when the data is
-- built at login. The LibQuestieDB global is only read when GetLibQuestieDB does not exist yet
-- (older QuestieDB); it is going away. Contract 7 adds correction notifications; RecipeManager uses
-- them when they are there.
local QUESTIE_CONTRACT = 6
local QDB
local function resolveQuestie()
    if QDB ~= nil then return QDB end
    if GetLibQuestieDB then
        QDB = GetLibQuestieDB(QUESTIE_CONTRACT, "RecipeManager") or false   -- false: QuestieDB says why
    else
        QDB = rawget(_G, "LibQuestieDB") or false
        DB.questieLegacy = true
    end
    return QDB
end

-- Item subclass of class 9 (Recipe) -> profession skill line ID
DB.SKILL_BY_SUBCLASS = {
    [1] = 165, -- Leatherworking
    [2] = 197, -- Tailoring
    [3] = 202, -- Engineering
    [4] = 164, -- Blacksmithing
    [5] = 185, -- Cooking
    [6] = 171, -- Alchemy
    [7] = 129, -- First Aid
    [8] = 333, -- Enchanting
    [9] = 356, -- Fishing
}
DB.SECONDARY = { [185] = true, [129] = true, [356] = true }
DB.PROFESSION_ORDER = { 171, 164, 333, 202, 165, 197, 185, 129, 356 }

-- Vendor subnames (English base data) that mean a reputation quartermaster
local REP_PATTERNS = { "Quartermaster", "Argent Dawn", "Cenarion", "Timbermaw", "Thorium",
    "Zandalar", "Hydraxian", "Brood", "Emissary", "Supply Officer", "Wintersaber",
    "Frostwolf", "Stormpike", "Silverwing", "Warsong", "Arathor", "Defilers", "League" }

DB.recipes = {}        -- [itemID] = { id, skillLine, vendors = {npcID...}, quests, drops, rep = bool }
DB.vendors = {}        -- [npcID] = { name, faction = "A"/"H"/"AH", rep, points = { {uiMap, x, y} }, recipes = {itemID...} }
DB.vendorsByMap = {}   -- [uiMapID] = { npcID, ... }
DB.ready = false

local function isRepVendor(npc)
    local sub = Q.Npc.GetRaw and Q.Npc.GetRaw(npc, "subName") or Q.Npc.subName(npc)
    if type(sub) ~= "string" then return false end
    for _, p in ipairs(REP_PATTERNS) do
        if sub:find(p, 1, true) then return true end
    end
    return false
end

local function loadAreaToUiMap()
    local support = QDB and QDB.Support
    if type(support) ~= "table" or type(support.Get) ~= "function" then return {} end
    local ok, zdb = pcall(support.Get, "ZoneDB")
    if not ok or not zdb or not zdb.private then return {} end
    local m = zdb.private.areaIdToUiMapId
    if type(m) == "string" then
        local f = loadstring(m)
        local ok2, t = pcall(f or function() end)
        m = ok2 and t or nil
    end
    return type(m) == "table" and m or {}
end

-- Picks the QuestieDB entities from the library. Only with an old QuestieDB (no GetLibQuestieDB)
-- the ItemDB/NpcDB/... globals are a fallback, and only when they really are QuestieDB's (another
-- addon may use the same global names).
local function entity(name)
    local lib = type(QDB) == "table" and QDB[name]
    if type(lib) == "table" and type(lib.GetAllIds) == "function" then return lib end
    if not DB.questieLegacy then return nil end
    local g = rawget(_G, name .. "DB")
    if type(g) == "table" and type(g.GetAllIds) == "function" then return g end
end

function DB:QuestieAvailable()
    if type(resolveQuestie()) ~= "table" then return false end
    for _, name in ipairs({ "Item", "Npc", "Object", "Quest" }) do Q[name] = entity(name) end
    return Q.Item ~= nil and Q.Npc ~= nil
end

function DB:AddVendor(npc, areaToUi)
    if self.vendors[npc] then return self.vendors[npc] end
    local spawns = Q.Npc.spawns(npc)
    local v = {
        id = npc,
        name = Q.Npc.name(npc) or ("NPC " .. npc),
        faction = Q.Npc.friendlyToFaction(npc),
        rep = isRepVendor(npc),
        points = {},
        recipes = {},
    }
    if spawns then
        for areaId, coords in pairs(spawns) do
            local ui = areaToUi[areaId]
            if ui and type(coords) == "table" then
                for _, c in ipairs(coords) do
                    if c[1] and c[1] >= 0 then
                        table.insert(v.points, { ui, c[1] / 100, c[2] / 100 })
                    end
                end
                self.vendorsByMap[ui] = self.vendorsByMap[ui] or {}
                table.insert(self.vendorsByMap[ui], npc)
            end
        end
    end
    self.vendors[npc] = v
    return v
end

-- Season of Discovery content is not part of WoW Forever, but the client and QuestieDB still carry
-- some of it. Recipe spells: the AtlasLoot list plus the SoD spell range (Forever's own recipes start
-- at 1229000); items: the SoD item range (Forever's own items start above 249000).
function DB:IsSoDSpell(id)
    if not id then return false end
    return (ns.SoDRecipes and ns.SoDRecipes[id]) or (id >= 400000 and id < 1229000) or false
end

function DB:IsSoDItem(id)
    return id ~= nil and id >= 200000 and id < 245000
end

-- Corrections published after the first build (contract 7): rebuild once, a few seconds after the
-- last notification, and only for the types RecipeManager reads.
function DB:WatchCorrections()
    if self.watchingCorrections or not (QDB and QDB.RegisterCorrectionsChangedCallback) then return end
    self.watchingCorrections = true
    local pending = false
    QDB.RegisterCorrectionsChangedCallback("RecipeManager", function(changed)
        if not (changed and (changed.Item or changed.Npc)) or pending then return end
        pending = true
        C_Timer.After(3, function() pending = false DB:Build() end)
    end)
end

-- Builds the extract in small slices so login does not stall. Called again when another addon
-- (usually Questie) publishes corrections to items or NPCs after the first build.
function DB:Build(onDone)
    if self.building then self.rebuildPending = true return end
    if not self:QuestieAvailable() then
        RM:Print(L["QuestieDB is missing or disabled. RecipeManager stays inactive."])
        return
    end
    -- GetLibQuestieDB already checked the contract; RequireContract only for an old QuestieDB
    if self.questieLegacy and QDB.RequireContract then
        local ok, msg = QDB.RequireContract(1)
        if not ok then
            RM:Print(msg or L["QuestieDB version not supported."])
            return
        end
    end
    if self.ready then   -- rebuild: start from empty tables, the learned vendors are merged again
        wipe(self.recipes) wipe(self.vendors) wipe(self.vendorsByMap)   -- in place: others keep references
        self.vendorGen = (self.vendorGen or 0) + 1
    end
    self.building = true
    local areaToUi = loadAreaToUiMap()
    local ids = Q.Item.GetAllIds()
    local i, n = 1, #ids
    local SLICE = 400
    local ticker
    ticker = C_Timer.NewTicker(0, function()
        local perf = RM.perfSlice          -- set only by the developer profiler (Perf.lua)
        local t0 = perf and debugprofilestop()
        local stop = math.min(i + SLICE - 1, n)
        for k = i, stop do
            local id = ids[k]
            if Q.Item.class(id) == 9 and not self:IsSoDItem(id) and not self:IsSoDItem(ns.RecipeProducts[id]) then
                local sub = Q.Item.subClass(id)
                local skill = self.SKILL_BY_SUBCLASS[sub]
                if skill then
                    local vendors = Q.Item.vendors(id)
                    local change = ns.ForeverChanges and ns.ForeverChanges[id]
                    if change and vendors then   -- copy: the list belongs to QuestieDB
                        local kept = {}
                        for _, npc in ipairs(vendors) do
                            if not change.noVendor[npc] then table.insert(kept, npc) end
                        end
                        vendors = #kept > 0 and kept or nil
                    end
                    local rec = {
                        id = id,
                        skillLine = skill,
                        vendors = vendors,
                        quests = Q.Item.questRewards(id),
                        drops = Q.Item.npcDrops(id),
                        limited = ns.LimitedSupply[id],
                        product = ns.RecipeProducts[id],
                        loot = ns.LootSources and ns.LootSources[id],
                    }
                    local allRep = rec.vendors and #rec.vendors > 0
                    if rec.vendors then
                        for _, npc in ipairs(rec.vendors) do
                            local v = self:AddVendor(npc, areaToUi)
                            table.insert(v.recipes, id)
                            if not v.rep then allRep = false end
                        end
                    end
                    rec.rep = allRep or false
                    self.recipes[id] = rec
                end
            end
        end
        i = stop + 1
        if perf then perf(debugprofilestop() - t0) end
        if i > n then
            ticker:Cancel()
            self:MergeLearned(areaToUi)
            self.ready, self.building = true, false
            if onDone then onDone() end
            RM:Fire("DATA_READY")
            self:WatchCorrections()
            if self.rebuildPending then
                self.rebuildPending = false
                C_Timer.After(1, function() self:Build() end)
            end
        end
    end)
end

-- Merge vendors/recipes the addon has observed in game (Forever-only content)
function DB:MergeLearned()
    for npc, obs in pairs(RM.realm.observations) do
        local lv = RM.realm.vendors[npc]
        local v = self.vendors[npc]
        if not v and lv then
            v = { id = npc, name = lv.name, faction = lv.faction, rep = false, points = {}, recipes = {} }
            if lv.map then
                table.insert(v.points, { lv.map, lv.x, lv.y })
                self.vendorsByMap[lv.map] = self.vendorsByMap[lv.map] or {}
                table.insert(self.vendorsByMap[lv.map], npc)
            end
            self.vendors[npc] = v
            self.vendorGen = (self.vendorGen or 0) + 1   -- new vendor point: the proximity index is out of date
        end
        if v then
            for itemID, o in pairs(obs) do
                local rec = self.recipes[itemID]
                if not rec and o.skillLine then
                    rec = { id = itemID, skillLine = o.skillLine, vendors = {}, learned = true, product = ns.RecipeProducts[itemID] }
                    self.recipes[itemID] = rec
                end
                if rec then
                    rec.vendors = rec.vendors or {}
                    local has = false
                    for _, x in ipairs(rec.vendors) do if x == npc then has = true break end end
                    if not has then
                        table.insert(rec.vendors, npc)
                        table.insert(v.recipes, itemID)
                    end
                    if o.limited then
                        rec.limitedSeen = true
                    end
                end
            end
        end
    end
end

function DB:IsLimited(itemID, npc)
    local rec = self.recipes[itemID]
    if not rec then return false end
    if npc then
        local o = RM.realm.observations[npc] and RM.realm.observations[npc][itemID]
        if o and o.limited ~= nil then return o.limited end
        return rec.limited and rec.limited[npc] ~= nil or false
    end
    return (rec.limited ~= nil) or rec.limitedSeen or false
end

function DB:RestockSeconds(itemID, npc)
    -- learned in game (WoW Forever may differ from the Classic data) wins
    local o = RM.realm and RM.realm.observations[npc] and RM.realm.observations[npc][itemID]
    if o and o.restock then return o.restock, true end
    local rec = self.recipes[itemID]
    local l = rec and rec.limited and rec.limited[npc]
    return l and l[2]
end

-- World events (client holiday id): calendar names to recognise them, and the usual dates as fallback
-- (the Lunar Festival follows the lunar calendar: the fallback window is wide on purpose)
DB.HOLIDAYS = {
    [141] = { key = "Feast of Winter Veil", words = { "winter veil", "winterhauch", "voile d'hiver", "invierno", "inverno" },
        from = { 12, 15 }, to = { 1, 2 } },
    [327] = { key = "Lunar Festival", words = { "lunar festival", "mondfest", "fête lunaire", "festival lunar", "festa lunare" },
        from = { 1, 20 }, to = { 2, 20 } },
    [404] = { key = "Pilgrim's Bounty", words = { "pilgrim", "pilgerfreuden", "bienfaits du pèlerin", "generosidad", "abbondanza", "fartura" },
        from = { 11, 21 }, to = { 11, 28 } },
}

-- Recipes that only come from a world event (event vendors, event gifts and quests), from the
-- world event lists of AtlasLootClassic and later holiday recipes. Recipe item -> holiday id.
DB.SEASONAL_RECIPES = {
    -- Feast of Winter Veil
    [17200] = 141, [17201] = 141, [17706] = 141, [17709] = 141, [17720] = 141, [17722] = 141, [17724] = 141, [17725] = 141,
    [34261] = 141, [34319] = 141, [34413] = 141,
    -- Lunar Festival (Coins of Ancestry)
    [21722] = 327, [21723] = 327, [21724] = 327, [21725] = 327, [21726] = 327, [21727] = 327, [21728] = 327, [21729] = 327,
    [21730] = 327, [21731] = 327, [21732] = 327, [21733] = 327, [21734] = 327, [21735] = 327, [21737] = 327, [21738] = 327,
    -- Pilgrim's Bounty
    [44858] = 404, [44859] = 404, [44860] = 404, [44861] = 404, [44862] = 404,
}

local holidayCache, calendarOpened = {}, false
local function today()
    if C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime then
        local ok, t = pcall(C_DateAndTime.GetCurrentCalendarTime)
        if ok and type(t) == "table" and t.month then return t.month, t.monthDay, t.year end
    end
    local t = date("*t")
    return t.month, t.day, t.year
end

-- the game's calendar: true/false when it knows today's events, nil when it has nothing loaded
local function calendarSays(id, h, month, day, year)
    local C = C_Calendar
    if not (C and C.GetNumDayEvents and C.GetDayEvent and C.GetMonthInfo) then return nil end
    if not calendarOpened and C.OpenCalendar then calendarOpened = true pcall(C.OpenCalendar) end
    local ok, mi = pcall(C.GetMonthInfo, 0)
    if not ok or type(mi) ~= "table" or mi.month ~= month or mi.year ~= year then return nil end
    local ok2, n = pcall(C.GetNumDayEvents, 0, day)
    if not ok2 or not n or n == 0 then return nil end
    local holidays = 0
    for i = 1, n do
        local ok3, e = pcall(C.GetDayEvent, 0, day, i)
        if ok3 and type(e) == "table" and e.calendarType == "HOLIDAY" then
            holidays = holidays + 1
            if e.eventID == id then return true end
            local title = type(e.title) == "string" and e.title:lower() or ""
            for _, w in ipairs(h.words) do
                if title:find(w, 1, true) then return true end
            end
        end
    end
    if holidays > 0 then return false end
    return nil
end

local function inWindow(h, month, day)
    local d = month * 100 + day
    local a, b = h.from[1] * 100 + h.from[2], h.to[1] * 100 + h.to[2]
    if a <= b then return d >= a and d <= b end
    return d >= a or d <= b -- over the turn of the year
end

-- Is the world event running today? Calendar first, the usual dates otherwise.
function DB:HolidayActive(id)
    local h = self.HOLIDAYS[id]
    if not h then return true end -- unknown event: do not hide anything
    local c = holidayCache[id]
    if c and GetTime() - c.at < 300 then return c.on end
    local month, day, year = today()
    local on = calendarSays(id, h, month, day, year)
    if on == nil then on = inWindow(h, month, day) end
    holidayCache[id] = { on = on, at = GetTime() }
    return on
end

-- Seasonal recipe: holiday id and whether it is running
function DB:RecipeSeason(itemID)
    local id = itemID and self.SEASONAL_RECIPES[itemID]
    if not id then return nil end
    return id, self:HolidayActive(id)
end

-- Seasonal vendor (only there during a world event): known event NPC, or every recipe it sells
-- belongs to the same event. Holiday id and whether it is running.
function DB:VendorSeason(v)
    if not v then return nil end
    local id = v.id and ns.SeasonalVendors and ns.SeasonalVendors[v.id]
    if not id and v.season == nil then
        local h = false
        for _, item in ipairs(v.recipes or {}) do
            local r = self.SEASONAL_RECIPES[item]
            if not r or (h and h ~= r) then h = false break end
            h = r
        end
        v.season = h
    end
    id = id or v.season or nil
    if not id then return nil end
    return id, self:HolidayActive(id)
end

function DB:VendorAllowed(v)
    if not v then return false end
    if v.favor then return false end
    local season, running = self:VendorSeason(v)
    if season and not running then return false, "season" end
    local f = v.faction
    if not f then return true end -- unknown: allow
    if RM.faction == "Horde" then return f:find("H", 1, true) ~= nil end
    if RM.faction == "Alliance" then return f:find("A", 1, true) ~= nil end
    return true
end

-- Community data (Data/CommunityData.lua): what players' Forever clients showed.
-- Crafts by recipe spell; by product and skill line (a product can have recipes in two professions,
-- e.g. healing potions in Alchemy and in Forever's First Aid).
local communityByProduct
local function communityEntry(spell, e)
    local rea = {}
    for i = 1, #e[4], 2 do rea[e[4][i]] = e[4][i + 1] end
    return { spell = spell, out = e[1], line = e[2], qty = e[3], rea = rea }
end
function DB:CommunityCraft(product, skillLine)
    local C = ns.Community
    if not (C and C.crafts) then return nil end
    if not communityByProduct then
        communityByProduct = {}
        for spell, e in pairs(C.crafts) do communityByProduct[e[1] .. ":" .. e[2]] = spell end
    end
    local spell = communityByProduct[product .. ":" .. tostring(skillLine)]
    return spell and communityEntry(spell, C.crafts[spell]) or nil
end
function DB:CommunityCraftBySpell(spell)
    local e = ns.Community and ns.Community.crafts and ns.Community.crafts[spell]
    return e and communityEntry(spell, e) or nil
end

-- Reagents of a recipe item: { [reagentItemID] = count }, qty. What the profession window showed
-- on one of your characters wins; otherwise the bundled data (LibCrafts, Classic values), so the
-- reagents are known even when none of your characters has the profession.
local bundled = {}
function DB:Reagents(recipeItemID)
    local rec = self.recipes[recipeItemID]
    local product = rec and rec.product
    local r = product and RM.db.reagents[product]
    if r and r.reagents and next(r.reagents) then return r.reagents, r.qty or 1 end
    -- seen in the Forever client by players (community data) before the Classic values
    local c = product and self:CommunityCraft(product, rec.skillLine)
    if c then return c.rea, c.qty, true end
    if bundled[recipeItemID] == nil then
        local flat = ns.RecipeReagents and ns.RecipeReagents[recipeItemID]
        local t = false
        if flat then
            t = {}
            for i = 1, #flat, 2 do t[flat[i]] = flat[i + 1] end
        end
        bundled[recipeItemID] = t
    end
    if bundled[recipeItemID] then return bundled[recipeItemID], 1, true end
end

-- Recipe meta from the item tooltip: required skill and bind type (cached per account)
local MIN_SKILL_PATTERN
-- States: nil = item data not loaded yet (asked for, try again later; nothing assumed),
-- info.skill = evaluated, info.noSkill = loaded but no "Requires <profession> (n)" line could be read
-- (checked once per session, not on every call). Binding is only taken from loaded data.
local noSkillChecked = {}
local function itemLoaded(itemID)
    if C_Item and C_Item.IsItemDataCachedByID then return C_Item.IsItemDataCachedByID(itemID) end
    return true
end
function DB:RecipeInfo(itemID)
    local cache = RM.db.recipeInfo
    local info = cache[itemID]
    if info and (info.skill or noSkillChecked[itemID]) then return info end
    if not (C_TooltipInfo and C_TooltipInfo.GetItemByID) then return info end
    if not itemLoaded(itemID) then
        if C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(itemID) end
        return info
    end
    MIN_SKILL_PATTERN = MIN_SKILL_PATTERN or RM:FormatToPattern(ITEM_MIN_SKILL)
    local data = C_TooltipInfo.GetItemByID(itemID)
    if not data or not data.lines or #data.lines < 2 then return info end -- only the name: not complete
    info = info or {}
    local bind
    for _, line in ipairs(data.lines) do
        local t = line.leftText
        if t then
            if t == ITEM_BIND_ON_PICKUP then bind = "BoP"
            elseif t == ITEM_BIND_ON_EQUIP or t == ITEM_BIND_ON_USE then bind = bind or "BoE" end
            if MIN_SKILL_PATTERN then
                local _, rank = t:match(MIN_SKILL_PATTERN)
                if rank then info.skill = tonumber(rank) end
            end
        end
    end
    info.bind = bind or "BoE" -- loaded and no binding line: tradable
    info.noSkill = not info.skill or nil
    if not info.skill then noSkillChecked[itemID] = true end
    cache[itemID] = info
    return info
end

-- Known by the current character? (tooltip "Already known"), cached until something is learned
local knownCache = {}
-- "Already known" in the recipe item's tooltip. nil = cannot tell yet: the item is not loaded or its
-- tooltip is incomplete. Only a complete tooltip is kept, so "not known" from missing data is never
-- remembered (it made learned recipes look learnable until the next relog).
function DB:KnownByPlayer(itemID)
    if knownCache[itemID] ~= nil then return knownCache[itemID] end
    if not (C_TooltipInfo and C_TooltipInfo.GetItemByID) then return nil end
    if C_Item and C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(itemID) then
        if C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(itemID) end
        return nil
    end
    local data = C_TooltipInfo.GetItemByID(itemID)
    if not data or not data.lines or #data.lines < 2 then return nil end
    local known = false
    for _, line in ipairs(data.lines) do
        if line.leftText == ITEM_SPELL_KNOWN then known = true break end
    end
    knownCache[itemID] = known
    return known
end
-- the cached recipe status depends on what is known
local function clearKnown() wipe(knownCache) if RM.Rules then RM.Rules:Invalidate() end end
DB.ClearKnown = clearKnown
RM:On("NEW_RECIPE_LEARNED", clearKnown)
RM:On("LEARNED_SPELL_IN_TAB", clearKnown)
RM:On("SKILL_LINES_CHANGED", clearKnown) -- Forever has no NEW_RECIPE_LEARNED; a learned recipe changes the skill lines
RM:On("MERCHANT_SHOW", clearKnown)      -- always fresh for what is bought at a vendor
-- a list update only means "something in the window changed": Professions announces real changes
RM:Listen("KNOWN_CHANGED", function() wipe(knownCache) end)

-- Recipe name without the "Pattern: " prefix, used to match learned recipe names of alts
function DB:BareName(itemID)
    local name = C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
    if not name then
        C_Item.RequestLoadItemDataByID(itemID)
        return nil
    end
    local bare = name:match("^[^:]+:%s*(.+)$") or name
    return bare:lower()
end

function DB:ProfessionName(skillLine)
    -- C_TradeSkillUI.GetTradeSkillDisplayName may be missing or fail in Classic clients; never let it break the UI
    local name
    local f = C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillDisplayName
    if type(f) == "function" then
        local ok, n = pcall(f, skillLine)
        if ok and type(n) == "string" and n ~= "" then name = n end
    end
    return name or L["PROF_" .. skillLine] or tostring(skillLine)
end

function DB:Rank(skill)
    if not skill then return nil end
    if skill < 75 then return "Apprentice" end
    if skill < 150 then return "Journeyman" end
    if skill < 225 then return "Expert" end
    return "Artisan"
end
