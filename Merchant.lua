-- RecipeManager - Merchant: learn vendor stock, Limited Supply "buy now" alarm, highlight in the merchant frame
-- Copyright (C) 2026 psappz - GPL-3.0-or-later
local _, ns = ...
local RM = ns.RM
local L = ns.L

local M = {}
RM.Merchant = M

local alarmed = {} -- [npc..":"..item] = time (one alarm per vendor visit)
local autoBought = {} -- [item] = count bought automatically during this vendor visit
local ownedAtVisit = {} -- [item] = count in bags and bank when this vendor visit began
local rawBuy = BuyMerchantItem -- the game's own purchase, before the BoP guard below
M.highlight = {}   -- [merchantIndex] = "stock" (Limited Supply in stock), "out" (sold out) or "bop"
M.bop = {}         -- [merchantIndex] = { id, skill }: bind-on-pickup recipe of a profession this character lacks

local function npcIdFromGuid(guid)
    if not guid then return nil end
    local kind, _, _, _, _, id = strsplit("-", guid)
    if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

local function itemInfo(i)
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local t = C_MerchantFrame.GetItemInfo(i)
        if t then return t.name, t.price, t.stackCount, t.numAvailable, t.hasExtendedCost end
    end
    if GetMerchantItemInfo then
        local name, _, price, quantity, numAvailable, _, _, extendedCost = GetMerchantItemInfo(i)
        return name, price, quantity, numAvailable, extendedCost
    end
end

-- Limited Supply bookkeeping for one recipe: stock now, when it was last in stock / sold out, and
-- the restock time learned from a sell-out we watched followed by its return
local function limitedState(o, avail, now, prevAvail, prevLast)
    if avail > 0 then
        if o.boughtAt and o.lastSoldOut and o.lastSoldOut >= o.boughtAt then
            local lo, hi = o.lastSoldOut - o.boughtAt, now - o.boughtAt
            if hi - lo <= 1200 then o.restock = math.floor((lo + hi) / 2) end
        end
        o.boughtAt, o.soldOutSince = nil, nil
        o.lastAvail = now
    else
        -- sold out while we were watching (bought by us or someone else): the restock clock starts now
        if prevAvail and prevAvail > 0 and prevLast and now - prevLast < 300 then o.boughtAt = now end
        o.soldOutSince = o.soldOutSince or now
        o.lastSoldOut = now
    end
end

-- Limited Supply recipes this vendor sells according to the data (npc -> { itemID, ... })
local limitedByNpc
local function knownLimited(npc)
    if not limitedByNpc then
        limitedByNpc = {}
        for id, rec in pairs(RM.Data.recipes or {}) do
            for n in pairs(rec.limited or {}) do
                limitedByNpc[n] = limitedByNpc[n] or {}
                table.insert(limitedByNpc[n], id)
            end
        end
    end
    return limitedByNpc[npc]
end

function M:Scan()
    local npc = npcIdFromGuid(UnitGUID("npc"))
    if not npc then return end
    M.lastNpc, M.lastNpcName = npc, UnitName("npc")
    local now = time()
    local obs = RM.realm.observations[npc] or {}
    local foundRecipe, favor = false, false
    local alarms = {}
    wipe(self.highlight)
    wipe(self.bop)
    for i = 1, GetMerchantNumItems() do
        local link = GetMerchantItemLink(i)
        local id, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(link or "")
        if id and classID == 9 then
            local skill = RM.Data.SKILL_BY_SUBCLASS[subClassID]
            local _, price, stack, avail, extended = itemInfo(i)
            if extended then
                favor = true -- bought with a currency (Merchant's Favor): never part of RecipeManager
            elseif skill then
                foundRecipe = true
                local o = obs[id] or {}
                local prevAvail, prevLast = o.avail, o.last
                o.skillLine = skill
                o.price = price and stack and stack > 0 and math.floor(price / stack) or price
                o.limited = avail ~= nil and avail >= 0
                o.avail = avail
                o.last = now
                if o.limited then
                    limitedState(o, avail, now, prevAvail, prevLast)
                    if RM.StockLog then RM.StockLog:Sight(npc, id, math.max(0, avail or 0), now) end
                end
                obs[id] = o
                -- bind on pickup and this character does not have the profession: useless to buy here
                local info = RM.Data:RecipeInfo(id)
                if info and info.bind == "BoP" and not RM.Prof:Skill(skill) then
                    self.bop[i] = { id = id, skill = skill }
                end
                if self.bop[i] then
                    self.highlight[i] = "bop"
                elseif o.limited and avail and avail > 0 then
                    self.highlight[i] = "stock"
                    table.insert(alarms, id)
                elseif o.limited then
                    self.highlight[i] = "out"
                end
            end
        end
    end
    -- WoW Forever leaves a sold-out Limited Supply item out of the merchant list entirely (Classic shows
    -- it with 0). A Limited Supply recipe of this vendor that is missing from the list is sold out.
    -- A link the client has not loaded yet is nil: then the list is incomplete and a missing recipe
    -- may just be that slot. Nothing is marked sold out until a later scan sees every slot.
    local seen, incomplete = {}, false
    for i = 1, GetMerchantNumItems() do
        local id = C_Item.GetItemInfoInstant(GetMerchantItemLink(i) or "")
        if id then seen[id] = true else incomplete = true end
    end
    if incomplete then M:RescanSoon() end
    local missing = {}
    for _, id in ipairs(knownLimited(npc) or {}) do missing[id] = true end
    for id, o in pairs(obs) do if o.limited then missing[id] = true end end
    for id in pairs(missing) do
        if not incomplete and not seen[id] and GetMerchantNumItems() > 0 then
            local o = obs[id] or {}
            local prevAvail, prevLast = o.avail, o.last
            local rec = RM.Data.recipes and RM.Data.recipes[id]
            o.skillLine = o.skillLine or (rec and rec.skillLine)
            o.limited, o.avail, o.last = true, 0, now
            limitedState(o, 0, now, prevAvail, prevLast)
            if RM.StockLog then RM.StockLog:Sight(npc, id, 0, now) end
            obs[id] = o
            foundRecipe = true
        end
    end
    if foundRecipe then
        M:StayBegin(npc)
        RM.realm.observations[npc] = obs
        if RM.Sales then RM.Sales:ShareStock(npc, obs) end
        local _, _, _, map, x, y = RM:PlayerWorldPos()
        local f = UnitFactionGroup("npc")
        RM.realm.vendors[npc] = {
            name = UnitName("npc"), map = map, x = x, y = y,
            faction = (f == "Horde" and "H") or (f == "Alliance" and "A") or "AH",
        }
    end
    if favor then
        RM.realm.vendors[npc] = RM.realm.vendors[npc] or { name = UnitName("npc") }
        RM.realm.vendors[npc].favor = true
        if RM.Data.vendors[npc] then RM.Data.vendors[npc].favor = true end
    end
    if RM.Data.ready then RM.Data:MergeLearned() end
    RM.Rules:Invalidate()   -- stock and prices just changed: alarm and panel must not use older status
    self:Alarm(npc, alarms)
    self:AutoBuy()
    self:UpdateHighlight()
    if M.ShowInfo then M.ShowInfo() end
    RM:Fire("OBSERVATIONS_CHANGED", npc)
end

function M:Alarm(npc, ids)
    for _, id in ipairs(ids) do
        local key = npc .. ":" .. id
        local s = RM.Rules:Status(id, npc)
        local watched = RM.db and RM.db.watch and RM.db.watch[id]
        if s and not watched and RM.Rules:ShouldWarn(s) and not alarmed[key] then
            alarmed[key] = time()
            local name = (RM.UI.ItemName(id))
            local text = string.format(L["BUY NOW - Limited Supply: %s"], name)
            if s.hot and s.margin then
                text = text .. "  -  " .. string.format(L["HOT, expected margin %s"], RM:Money(s.margin))
            end
            RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo["RAID_WARNING"])
            RM:Print(text)
            if RM.settings.sound then PlaySound(SOUNDKIT.RAID_WARNING, "Master") end
        end
    end
end

-- Limited Supply recipes in the merchant window: tinted row with a border (orange = in stock,
-- grey = sold out) and a glow on the icon while in stock
-- Does the merchant's own tooltip of slot i say "Already known"?
function M.KnownAt(i)
    if not (C_TooltipInfo and C_TooltipInfo.GetMerchantItem) then return false end
    local ok, data = pcall(C_TooltipInfo.GetMerchantItem, i)
    if not ok or type(data) ~= "table" or not data.lines then return false end
    for _, line in ipairs(data.lines) do
        if line.leftText == ITEM_SPELL_KNOWN then return true end
    end
    return false
end

-- Watched recipes in the merchant window (Limited Supply or always on sale): first buy the quantity
-- set in the settings (one item at a time, the next one after the merchant list has updated), then
-- one warning per recipe: found, and how many were bought or why none.
local found = {} -- [item] = { slot, price, avail, limit, why } for this vendor visit
local reported = {}

local function watchedSlots()
    local watch = RM.db and RM.db.watch or {}
    local out = {}
    for i = 1, GetMerchantNumItems() do
        local id, _, _, _, _, classID = C_Item.GetItemInfoInstant(GetMerchantItemLink(i) or "")
        if id and classID == 9 and watch[id] then
            local _, price, stack, avail, extended = itemInfo(i)
            if not extended and (avail == nil or avail ~= 0) then
                table.insert(out, { i = i, id = id, price = price, avail = avail })
            end
        end
    end
    return out
end

-- Target per watched recipe over all visits (set in the vendor panel): { target = n, bought = m }
function M:Target(id)
    local t = RM.db and RM.db.watchTarget and RM.db.watchTarget[id]
    if t and (t.target or 0) > 0 then return t end
end

function M:SetTarget(id, n)
    RM.db.watchTarget = RM.db.watchTarget or {}
    n = math.max(0, math.floor(tonumber(n) or 0))
    if n == 0 then RM.db.watchTarget[id] = nil return end
    local t = RM.db.watchTarget[id] or { bought = 0 }
    t.target = n
    RM.db.watchTarget[id] = t
end

-- How many of a watched recipe the automatic purchase takes at this visit (in total, before what was
-- already bought now), and why none. slot: merchant index if the recipe is in the window right now.
function M:BuyPlan(id, price, slot)
    local set = RM.settings or {}
    local maxPrice = (tonumber(set.autoBuyMax) or 0) * 10000
    if not set.autoBuy then return 0, L["automatic purchase is off"] end
    local target = M:Target(id)
    local limit, why = tonumber(set.autoBuyQty) or 1, nil
    if target then
        -- what was missing when this visit began (purchases of this visit are counted in both)
        limit = target.target - (target.bought or 0) + (autoBought[id] or 0)
        if limit <= 0 then return 0, string.format(L["target reached (%d)"], target.target) end
    else
        -- quantity per visit: what the character already has in bags and bank counts
        -- (taken when the visit began, so this visit's own purchases are not counted twice)
        if ownedAtVisit[id] == nil then ownedAtVisit[id] = GetItemCount and GetItemCount(id, true) or 0 end
        local have = ownedAtVisit[id]
        if have > 0 then
            limit = limit - have
            if limit <= 0 then return 0, string.format(L["already %d in bags and bank"], have) end
        end
    end
    -- a bind-on-pickup recipe is learned once: at most one, and none if already known or in the bags
    local info = RM.Data:RecipeInfo(id)
    if not (info and info.bind) then          -- binding not known yet: buy nothing, scan again shortly
        M:RescanSoon()
        return 0, L["item data not loaded yet"]
    end
    if info and info.bind == "BoP" then
        local rec = RM.Data.recipes[id]
        if (slot and self.bop[slot]) or (rec and not RM.Prof:Skill(rec.skillLine)) then
            return 0, L["bind on pickup, profession missing"]
        end
        if (slot and M.KnownAt(slot)) or (RM.Prof.Knows and RM.Prof:Knows(id)) then return 0, L["already known"] end
        if (GetItemCount and GetItemCount(id, true) or 0) > 0 then return 0, L["already in your bags"] end
        limit = 1
    end
    if price and price > maxPrice then return 0, string.format(L["price above %s"], RM:Money(maxPrice)) end
    return limit, why
end

function M:AutoBuy()
    local set = RM.settings or {}
    local money = GetMoney()
    for _, e in ipairs(watchedSlots()) do
        local id, i, price = e.id, e.i, e.price
        local f = found[id] or { avail = e.avail, price = price }
        found[id] = f
        f.price = price
        local limit, why = M:BuyPlan(id, price, i)
        local target = M:Target(id)
        f.limit = limit
        -- all missing pieces at once (several players may wait for the same restock),
        -- capped by the stock and by the money for all of them together
        local n = limit - (autoBought[id] or 0)
        if n > 0 and e.avail and e.avail > 0 then n = math.min(n, e.avail) end
        if n > 0 and price and price > 0 then
            local afford = math.floor(money / price)
            if afford < n then f.why = L["not enough money"] end
            n = math.min(n, afford)
        end
        if n > 0 and rawBuy then
            M.autoBuying = true
            for _ = 1, n do M.NoteBuy(i, 1) rawBuy(i, 1) end
            M.autoBuying = nil
            money = money - n * price
            autoBought[id] = (autoBought[id] or 0) + n
            if target then target.bought = (target.bought or 0) + n end
        elseif not f.why then
            f.why = why
        end
    end
    -- report every watched recipe found at this visit once, after buying
    for id, f in pairs(found) do
        if not reported[id] then
            reported[id] = true
            M:ReportFound(id, f)
        end
    end
end

function M:ReportFound(id, f)
    local name = (RM.UI.ItemName(id)) or ("#" .. id)
    local n = autoBought[id] or 0
    local text = string.format(L["Watched recipe found: %s"], name)
    if n > 0 then
        text = text .. "  -  " .. string.format(L["bought %d for %s"], n, RM:Money((f.price or 0) * n))
        local t = M:Target(id)
        if t then text = text .. " (" .. string.format(L["%d of %d"], t.bought or 0, t.target) .. ")" end
    else
        if f.avail and f.avail > 0 then text = text .. " (" .. string.format(L["%d in stock"], f.avail) .. ")" end
        text = text .. "  -  " .. L["none bought"] .. (f.why and (": " .. f.why) or "")
    end
    local s = RM.Rules:Status(id, M.lastNpc)
    if s and s.hot and s.margin and s.bind ~= "BoP" then
        text = text .. "  -  " .. string.format(L["HOT, expected margin %s"], RM:Money(s.margin))
    end
    RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo["RAID_WARNING"])
    RM:Print(text)
    if RM.settings.sound then PlaySound(SOUNDKIT.RAID_WARNING, "Master") end
end

local marks = {}
local COLORS = { stock = { 1, 0.42, 0.24 }, out = { 0.55, 0.55, 0.55 }, bop = { 1, 0.12, 0.12 } }

local function mark(i, button)
    local m = marks[i]
    if m then return m end
    local row = _G["MerchantItem" .. i] or button:GetParent() or button
    m = CreateFrame("Frame", nil, row, BackdropTemplateMixin and "BackdropTemplate" or nil)
    m:SetPoint("TOPLEFT", row, "TOPLEFT", -3, 3)
    m:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 3, -3)
    m:SetFrameLevel(row:GetFrameLevel() + 5)
    m:EnableMouse(false)
    if m.SetBackdrop then
        m:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 })
    end
    m.tint = row:CreateTexture(nil, "BACKGROUND", nil, 1)
    m.tint:SetAllPoints(row)
    m.tint:SetColorTexture(1, 1, 1, 1)
    m.glow = button:CreateTexture(nil, "OVERLAY")
    m.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    m.glow:SetBlendMode("ADD")
    m.glow:SetVertexColor(1, 0.42, 0.24)
    m.glow:SetPoint("CENTER")
    m.glow:SetSize(button:GetWidth() * 1.8, button:GetHeight() * 1.8)
    marks[i] = m
    return m
end

function M:UpdateHighlight()
    if not MerchantFrame or not MerchantFrame:IsShown() then return end
    local per = MERCHANT_ITEMS_PER_PAGE or 10
    local page = MerchantFrame.page or 1
    for i = 1, per do
        local button = _G["MerchantItem" .. i .. "ItemButton"]
        if button then
            local index = (page - 1) * per + i
            local state = MerchantFrame.selectedTab ~= 2 and self.highlight[index] or nil
            local m = (state or marks[i]) and mark(i, button)
            if m then
                if state then
                    local c = COLORS[state]
                    if m.SetBackdropBorderColor then m:SetBackdropBorderColor(c[1], c[2], c[3], state == "stock" and 1 or 0.7) end
                    m.tint:SetVertexColor(c[1], c[2], c[3], (state == "out" and 0.1) or 0.22)
                    m:Show() m.tint:Show()
                    m.glow:SetShown(state == "stock")
                else
                    m:Hide() m.tint:Hide() m.glow:Hide()
                end
            end
        end
    end
end

-- a scan error must not pass silently (Lua errors are hidden unless scriptErrors is on)
local scanErrors = 0
local function safeScan()
    local ok, err = pcall(M.Scan, M)
    if not ok and scanErrors < 3 then
        scanErrors = scanErrors + 1
        RM:Print("|cffff6060" .. "merchant scan: " .. tostring(err) .. "|r")
    end
end
-- one more scan shortly after, while item links are still loading (at most 5 per visit)
local rescans, rescanPending = 0, false
function M:RescanSoon()
    if rescanPending or rescans >= 5 then return end
    rescanPending, rescans = true, rescans + 1
    C_Timer.After(0.5, function()
        rescanPending = false
        if MerchantFrame and MerchantFrame:IsShown() then safeScan() end
    end)
end
function M.ResetVisit()
    rescans = 0
    wipe(alarmed)
    wipe(autoBought)
    wipe(ownedAtVisit)
    wipe(found)
    wipe(reported)
end
RM:On("MERCHANT_SHOW", function()
    M.ResetVisit()
    C_Timer.After(0.2, safeScan)
end)
RM:On("MERCHANT_UPDATE", safeScan)
if MerchantFrame_UpdateMerchantInfo then
    hooksecurefunc("MerchantFrame_UpdateMerchantInfo", function() M:UpdateHighlight() end)
end

-- Ask before buying a bind-on-pickup recipe of a profession this character does not have
StaticPopupDialogs["RECIPEMANAGER_BUY_BOP"] = {
    text = "%s",
    button1 = YES, button2 = NO,
    OnAccept = function(_, data) if data and data.buy then data.buy() end end,
    timeout = 0, whileDead = false, hideOnEscape = true, showAlert = true, preferredIndex = 3,
}

-- every purchase goes to the transactions (the bags confirm how many arrived)
local function noteBuy(index, quantity)
    if not RM.Tx then return end
    pcall(function()
        local id = C_Item.GetItemInfoInstant(GetMerchantItemLink(index) or "")
        local _, price, stack = itemInfo(index)
        if id then RM.Tx:NoteBuy(id, quantity or 1, stack and stack > 0 and price and math.floor(price / stack) or price, M.lastNpc, M.lastNpcName) end
        -- stock log: only Limited Supply recipes are logged
        local o = id and M.lastNpc and RM.realm.observations[M.lastNpc] and RM.realm.observations[M.lastNpc][id]
        if o and o.limited and RM.StockLog then RM.StockLog:Bought(M.lastNpc, id, M.autoBuying) end
    end)
end
M.NoteBuy = noteBuy

function M.StillSameItem(npc, index, id)
    if not (MerchantFrame and MerchantFrame:IsShown()) then return false end
    if npc and npcIdFromGuid(UnitGUID("npc")) ~= npc then return false end
    return C_Item.GetItemInfoInstant(GetMerchantItemLink(index) or "") == id
end

local function guard(original)
    return function(index, quantity, ...)
        local b = M.bop[index]
        if b and MerchantFrame and MerchantFrame:IsShown() and MerchantFrame.selectedTab ~= 2 then
            local name = (RM.UI.ItemName(b.id))
            local prof = (RM.UI.ProfName and RM.UI.ProfName(b.skill)) or "?"
            local text = string.format(L["CONFIRM_BOP"], name, RM.playerName or "?", prof)
            local args = { ... }
            local npc = M.lastNpc
            StaticPopup_Show("RECIPEMANAGER_BUY_BOP", text, nil, { buy = function()
                -- the window may have closed or shown another vendor in the meantime: buy only the same
                -- recipe at the same vendor, never whatever now sits in that slot
                if M.StillSameItem(npc, index, b.id) then
                    noteBuy(index, quantity) original(index, quantity, unpack(args))
                else
                    RM:Print(L["BOP_CANCELLED"])
                end
            end })
            return
        end
        noteBuy(index, quantity)
        return original(index, quantity, ...)
    end
end
if type(BuyMerchantItem) == "function" then BuyMerchantItem = guard(BuyMerchantItem) end

-- Restock of a sold-out recipe. What we know: it was sold out at the last check (lastSoldOut), so it
-- comes back at the latest lastSoldOut + restock time. If we saw it sell out (boughtAt, in stock
-- shortly before), it comes back at about boughtAt + restock time. Once that time has passed nobody
-- knows: it may have come back and been bought by someone else before anyone looked.
-- Returns time, "about"|"latest", or nil, lastCheck when the time has passed.
function M:Restock(npc, id)
    local o = RM.realm.observations[npc] and RM.realm.observations[npc][id]
    if not (o and o.limited and (o.avail or 0) <= 0 and o.soldOutSince) then return nil end
    local r = RM.Data:RestockSeconds(id, npc)
    local last = o.lastSoldOut or o.soldOutSince
    if not r then return nil, last end
    local now = time()
    if o.boughtAt and o.boughtAt + r > now then return o.boughtAt + r, "about" end
    if last + r > now then return last + r, "latest" end
    return nil, last
end

-- only a time that is still to come
function M:RestockBy(npc, id)
    local t = self:Restock(npc, id)
    return t
end

function M.RestockText(npc, id)
    local t, kind = M:Restock(npc, id)
    if t then return string.format(kind == "about" and L["by about %s"] or L["at the latest about %s"], date("%H:%M", t)) end
    if kind then return string.format(L["checked %s"], date("%H:%M", kind)) end
end

-- Waiting at a vendor: the merchant window does not refresh while it is open, so a restocked recipe
-- only shows after closing and opening it again. For watched, very lucrative Limited Supply recipes
-- RecipeManager reminds you every 90 seconds while you stay near the vendor.
local camp, campTicker
local function stopCamp()
    if campTicker then campTicker:Cancel() end
    camp, campTicker = nil, nil
end

local function campTick()
    if not camp then return stopCamp() end
    local c, x, y = RM:PlayerWorldPos()
    local d = RM:Distance(camp.c, camp.x, camp.y, c, x, y)
    if not d or d > 30 then return stopCamp() end
    local names = {}
    for _, id in ipairs(camp.items) do
        local t = M.RestockText(camp.npc, id)
        table.insert(names, (RM.UI.ItemName(id)) .. (t and (" (" .. t .. ")") or ""))
    end
    local text = string.format(L["Open %s again: %s"], camp.name or "?", table.concat(names, ", "))
    text = text .. "  -  " .. string.format(L["waiting %s"], M.Duration(M:TimeAt(camp.npc)))
    RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo["RAID_WARNING"])
    RM:Print(text)
    if RM.settings.sound and SOUNDKIT and SOUNDKIT.TELL_MESSAGE then PlaySound(SOUNDKIT.TELL_MESSAGE) end
end

RM:On("MERCHANT_SHOW", function() stopCamp() end)
RM:On("MERCHANT_CLOSED", function()
    if StaticPopup_Hide then StaticPopup_Hide("RECIPEMANAGER_BUY_BOP") end
    if M.ShowInfo then M.ShowInfo() end
end)
RM:On("MERCHANT_CLOSED", function()
    stopCamp()
    local npc = M.lastNpc
    local obs = npc and RM.realm.observations[npc]
    if not obs then return end
    local watch = RM.db and RM.db.watch or {}
    local items = {}
    for id, o in pairs(obs) do
        if watch[id] and o.limited and o.avail == 0 then
            local s = RM.Rules:Status(id, npc)
            if s and s.lux and not s.known then table.insert(items, id) end
        end
    end
    if #items == 0 then return end
    local c, x, y = RM:PlayerWorldPos()
    if not c then return end
    local v = RM.Data.vendors[npc]
    camp = { npc = npc, items = items, c = c, x = x, y = y, name = v and v.name or M.lastNpcName }
    campTicker = C_Timer.NewTicker(90, campTick)
end)

-- Restock reminder: a watched Limited Supply recipe that was seen sold out is expected back
-- (by about / at the latest, see M:Restock). A few minutes before that time RecipeManager says so
-- once, wherever you are, and points the arrow at the vendor. You go there yourself: nothing is
-- opened or bought automatically.
M.REMIND_LEAD = 300
local REMIND_KEEP = 86400
function M:RestockReminders()
    local set = RM.settings
    if not (set and set.restockReminder and RM.realm and RM.db) then return end
    local watch = RM.db.watch
    if not watch or not next(watch) then return end
    if InCombatLockdown() or IsInInstance() then return end   -- later, not lost
    if RM.Proximity and RM.Proximity.paused then return end    -- later, not lost
    local now = time()
    local done = RM.db.restockReminded or {}
    RM.db.restockReminded = done
    for key, t in pairs(done) do if now - t > REMIND_KEEP then done[key] = nil end end
    for npc, obs in pairs(RM.realm.observations) do
        local v = RM.Data.vendors[npc]
        if v and RM.Data:VendorAllowed(v) and not (set.muted and set.muted[npc]) then
            for id in pairs(watch) do
                local o = obs[id]
                if o and o.limited then
                    local t, kind = M:Restock(npc, id)
                    local key = npc .. ":" .. id
                    if t and now >= t - M.REMIND_LEAD and done[key] ~= t then
                        local s = RM.Rules:Status(id, npc)
                        -- a bind-on-pickup recipe the character knows is of no use any more
                        if not (s and s.known and s.bind == "BoP") then
                            done[key] = t
                            M:Remind(npc, v, id, t, kind)
                        end
                    end
                end
            end
        end
    end
end

function M:Remind(npc, v, id, t, kind)
    local p = v.points and v.points[1]
    local map = p and C_Map.GetMapInfo and C_Map.GetMapInfo(p[1])
    local when = string.format(kind == "about" and L["by about %s"] or L["at the latest about %s"], date("%H:%M", t))
    local text = string.format(L["Restock expected: %s at %s (%s), %s"], (RM.UI.ItemName(id)), v.name or "?",
        map and map.name or "?", when)
    RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo["RAID_WARNING"])
    RM:Print(text)
    if RM.settings.sound and SOUNDKIT and SOUNDKIT.RAID_WARNING then PlaySound(SOUNDKIT.RAID_WARNING, "Master") end
    if p and RM.Arrow and not RM.Arrow:Target() then RM.Arrow:Point(npc, p, { id }) end
end

RM:Listen("DATA_READY", function()
    if M.reminderTicker then return end
    M.reminderTicker = C_Timer.NewTicker(30, function() pcall(M.RestockReminders, M) end)
end)

-- Time spent at a recipe vendor: from opening the vendor until you move more than 30 m away
-- (window open and waiting nearby both count). Kept per vendor; reported when you leave.
local stay, stayTicker

function M.Duration(sec)
    sec = math.floor(sec or 0)
    local h, m = math.floor(sec / 3600), math.floor((sec % 3600) / 60)
    if h > 0 then return string.format(L["%d h"], h) .. " " .. string.format(L["%d min"], m) end
    return string.format(L["%d min"], math.max(m, sec > 0 and 1 or 0))
end

function M:TimeAt(npc)
    local t = RM.realm.vendorTime and RM.realm.vendorTime[npc] or 0
    if stay and stay.npc == npc then t = t + (stay.last - stay.start) end
    return t
end

local function stayEnd()
    if stayTicker then stayTicker:Cancel() end
    stayTicker = nil
    local st = stay
    stay = nil
    if not st then return end
    M.lastStayEnd = (st.endReason or "left") .. ", " .. (st.last - st.start) .. " s"
    local spent = st.last - st.start
    RM.realm.vendorTime = RM.realm.vendorTime or {}
    RM.realm.vendorTime[st.npc] = (RM.realm.vendorTime[st.npc] or 0) + spent
    if spent >= 60 then
        RM:Print(string.format(L["Time at %s: %s (all visits: %s)"], st.name or "?", M.Duration(spent), M.Duration(RM.realm.vendorTime[st.npc])))
    end
end

-- Shown in the vendor panel beside the merchant window (MerchantPanel.lua)
function M:StayNpc(npc) return stay ~= nil and npc ~= nil and stay.npc == npc end
function M:StaySeconds() return stay and (stay.last - stay.start) or 0 end

local function showStay()
    if not RM.MerchantPanel then return end
    local ok, err = pcall(RM.MerchantPanel.Refresh, RM.MerchantPanel)
    if not ok and not M.infoError then
        M.infoError = true
        RM:Print("merchant panel: " .. tostring(err))
    end
end
M.ShowInfo = showStay

-- Every 10 s while a stay runs: still near the vendor? A missing position (loading, map lookup failing)
-- does not end the stay; only a measured distance beyond 30 m or no position for 5 minutes does.
local function stayTick()
    if not stay then return stayEnd() end
    local now = time()
    local c, x, y = RM:PlayerWorldPos()
    local d = RM:Distance(stay.c, stay.x, stay.y, c, x, y)
    stay.lastD = d
    if d and d > 30 then stay.endReason = "distance " .. math.floor(d) return stayEnd() end
    if not d then
        if now - stay.last > 300 then stay.endReason = "no position" return stayEnd() end
        return
    end
    stay.last = now
    showStay()
end

function M:StayBegin(npc)
    local now = time()
    if stay and stay.npc == npc then stay.last = now showStay() return end
    stayEnd()
    local c, x, y = RM:PlayerWorldPos()
    local v = RM.Data.vendors[npc]
    stay = { npc = npc, name = (v and v.name) or UnitName("npc"), c = c, x = x, y = y, start = now, last = now }
    -- no position right now: the first tick with a position becomes the anchor
    stayTicker = C_Timer.NewTicker(10, function()
        if stay and not stay.c then stay.c, stay.x, stay.y = RM:PlayerWorldPos() end
        stayTick()
    end)
    showStay()
end
RM:On("PLAYER_LOGOUT", function() if stay then stay.last = time() stayEnd() end end)

-- /rm merchant: what RecipeManager sees at the open vendor (for bug reports)
function M:Diagnose()
    local guid = UnitGUID("npc")
    local npc = npcIdFromGuid(guid)
    local n = GetMerchantNumItems and GetMerchantNumItems() or 0
    local recipes, limited, unknownSkill = 0, 0, 0
    for i = 1, n do
        local link = GetMerchantItemLink(i)
        local id, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(link or "")
        if id and classID == 9 then
            recipes = recipes + 1
            if not RM.Data.SKILL_BY_SUBCLASS[subClassID] then unknownSkill = unknownSkill + 1 end
            local _, _, _, avail = itemInfo(i)
            if avail and avail >= 0 then limited = limited + 1 end
        end
    end
    local obs = npc and RM.realm.observations[npc]
    local cnt = 0
    if obs then for _ in pairs(obs) do cnt = cnt + 1 end end
    RM:Print(string.format("merchant: guid=%s npc=%s window=%s items=%d recipes=%d limited=%d unknownProfession=%d saved=%d stay=%s infoShown=%s",
        tostring(guid), tostring(npc), tostring(MerchantFrame and MerchantFrame:IsShown()), n, recipes, limited, unknownSkill, cnt,
        tostring(stay ~= nil), tostring(MerchantFrame and MerchantFrame.rmPanel and MerchantFrame.rmPanel:IsVisible() or false)))
    local pc, px, py = RM:PlayerWorldPos()
    RM:Print(string.format("merchant: stay=%s lastEnd=%s pos=%s vendorTime=%s",
        stay and string.format("%ds (last tick %ds ago, d=%s)", stay.last - stay.start, time() - stay.last, tostring(stay.lastD and math.floor(stay.lastD))) or "none",
        tostring(M.lastStayEnd), pc and "ok" or "nil", tostring(npc and RM.realm.vendorTime and RM.realm.vendorTime[npc])))
    local ok, err = pcall(M.Scan, M)
    RM:Print("merchant: scan " .. (ok and "ok" or ("|cffff6060" .. tostring(err) .. "|r")))
end
