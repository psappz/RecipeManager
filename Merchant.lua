-- RecipeManager - Merchant: learn vendor stock, Limited Supply "buy now" alarm, highlight in the merchant frame
-- Copyright (C) 2026 psappz - GPL-3.0-or-later
local _, ns = ...
local RM = ns.RM
local L = ns.L

local M = {}
RM.Merchant = M

local alarmed = {} -- [npc..":"..item] = time (one alarm per vendor visit)
local autoBought = {} -- [item] = count bought automatically during this vendor visit
local autoPending     -- GetTime() of the last automatic purchase, until the merchant list updates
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
                if o.limited then limitedState(o, avail, now, prevAvail, prevLast) end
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
    local seen = {}
    for i = 1, GetMerchantNumItems() do
        local id = C_Item.GetItemInfoInstant(GetMerchantItemLink(i) or "")
        if id then seen[id] = true end
    end
    local missing = {}
    for _, id in ipairs(knownLimited(npc) or {}) do missing[id] = true end
    for id, o in pairs(obs) do if o.limited then missing[id] = true end end
    for id in pairs(missing) do
        if not seen[id] and GetMerchantNumItems() > 0 then
            local o = obs[id] or {}
            local prevAvail, prevLast = o.avail, o.last
            local rec = RM.Data.recipes and RM.Data.recipes[id]
            o.skillLine = o.skillLine or (rec and rec.skillLine)
            o.limited, o.avail, o.last = true, 0, now
            limitedState(o, 0, now, prevAvail, prevLast)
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
        if s and RM.Rules:ShouldWarn(s) and not alarmed[key] then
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

-- Automatic purchase: watched Limited Supply recipes in stock, up to the price and quantity set in
-- the settings. One item at a time; the next one after the merchant list has updated.
function M:AutoBuy()
    local set = RM.settings
    if not (set and set.autoBuy) or not rawBuy then return end
    if autoPending and GetTime() - autoPending < 0.5 then return end
    autoPending = nil
    local watch = RM.db and RM.db.watch or {}
    local maxPrice = (tonumber(set.autoBuyMax) or 0) * 10000
    local maxQty = tonumber(set.autoBuyQty) or 1
    for i = 1, GetMerchantNumItems() do
        if self.highlight[i] == "stock" and not self.bop[i] then
            local id = C_Item.GetItemInfoInstant(GetMerchantItemLink(i) or "")
            local _, price, _, avail, extended = itemInfo(i)
            -- a bind-on-pickup recipe is learned once: at most one, and none if already known or in the bags
            local limit = maxQty
            local info = id and RM.Data:RecipeInfo(id)
            if info and info.bind == "BoP" then
                local known = M.KnownAt(i) or (RM.Prof.Knows and RM.Prof:Knows(id))
                limit = (known or (GetItemCount and GetItemCount(id, true) or 0) > 0) and 0 or 1
            end
            if id and watch[id] and not extended and price and price <= maxPrice and (avail or 0) > 0
                and (autoBought[id] or 0) < limit and GetMoney() >= price then
                autoBought[id] = (autoBought[id] or 0) + 1
                autoPending = GetTime()
                rawBuy(i, 1)
                RM:Print(string.format(L["Bought automatically: %s for %s (%d/%d)"],
                    (RM.UI.ItemName(id)), RM:Money(price), autoBought[id], limit))
                return
            end
        end
    end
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
RM:On("MERCHANT_SHOW", function()
    wipe(alarmed)
    wipe(autoBought)
    autoPending = nil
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

local function guard(original)
    return function(index, quantity, ...)
        local b = M.bop[index]
        if b and MerchantFrame and MerchantFrame:IsShown() and MerchantFrame.selectedTab ~= 2 then
            local name = (RM.UI.ItemName(b.id))
            local prof = (RM.UI.ProfName and RM.UI.ProfName(b.skill)) or "?"
            local text = string.format(L["CONFIRM_BOP"], name, RM.playerName or "?", prof)
            local args = { ... }
            StaticPopup_Show("RECIPEMANAGER_BUY_BOP", text, nil, { buy = function() original(index, quantity, unpack(args)) end })
            return
        end
        return original(index, quantity, ...)
    end
end
if type(BuyMerchantItem) == "function" then BuyMerchantItem = guard(BuyMerchantItem) end

-- Restock: latest time a sold-out recipe should be back (sold out at the latest when first seen
-- sold out, plus the restock time; someone else may buy it first)
function M:RestockBy(npc, id)
    local o = RM.realm.observations[npc] and RM.realm.observations[npc][id]
    if not (o and o.limited and o.soldOutSince) then return nil end
    local r = RM.Data:RestockSeconds(id, npc)
    if not r then return nil end
    return (o.boughtAt or o.soldOutSince) + r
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
        local by = M:RestockBy(camp.npc, id)
        table.insert(names, (RM.UI.ItemName(id)) .. (by and (" (" .. string.format(L["back by about %s"], date("%H:%M", by)) .. ")") or ""))
    end
    local text = string.format(L["Open %s again: %s"], camp.name or "?", table.concat(names, ", "))
    text = text .. "  -  " .. string.format(L["waiting %s"], M.Duration(M:TimeAt(camp.npc)))
    RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo["RAID_WARNING"])
    RM:Print(text)
    if RM.settings.sound and SOUNDKIT and SOUNDKIT.TELL_MESSAGE then PlaySound(SOUNDKIT.TELL_MESSAGE) end
end

RM:On("MERCHANT_SHOW", function() stopCamp() end)
RM:On("MERCHANT_CLOSED", function() if M.ShowInfo then M.ShowInfo() end end)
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

-- In the merchant window: time spent here and the watched Limited Supply recipes of this vendor with
-- stock, restock time and when a sold-out one should be back.
local info
local GREY, GOLD = "|cff8a8270", "|cffffd100"

local function short(name)
    -- "Muster: Teufelssaurierstulpen" -> "Teufelssaurierstulpen": the recipe type is clear here
    return (name:gsub("^[^:]+:%s*", ""))
end

local function infoLines(npc)
    local lines = {}
    if stay and stay.npc == npc then
        table.insert(lines, string.format(L["Time here: %s"], M.Duration(stay.last - stay.start)))
        table.insert(lines, GREY .. string.format(L["All visits: %s"], M.Duration(M:TimeAt(npc))) .. "|r")
    end
    local obs = RM.realm.observations[npc]
    if not obs then return lines end
    local watch = RM.db and RM.db.watch or {}
    local watched, others = {}, 0
    for id, o in pairs(obs) do
        if o.limited then
            if watch[id] then table.insert(watched, id) else others = others + 1 end
        end
    end
    table.sort(watched, function(a, b) return (RM.UI.ItemName(a) or "") < (RM.UI.ItemName(b) or "") end)
    for n, id in ipairs(watched) do
        if n > 2 then others = others + 1 end
    end
    for n, id in ipairs(watched) do
        if n > 2 then break end
        local o = obs[id]
        local name = short((RM.UI.ItemName(id)) or ("#" .. id))
        local r, learned = RM.Data:RestockSeconds(id, npc)
        local state
        if (o.avail or 0) > 0 then
            state = "|cff7ad07a" .. L["in stock"] .. "|r"
        else
            local by = M:RestockBy(npc, id)
            state = "|cffff6a3d" .. L["sold out"] .. "|r"
            if by then state = state .. ", " .. (by > time() and string.format(L["by %s"], date("%H:%M", by)) or L["due now"]) end
        end
        table.insert(lines, "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:11|t " .. name)
        table.insert(lines, "   " .. state)
        if r then
            table.insert(lines, "   " .. GREY .. string.format(L["restock about %d min"], math.floor(r / 60))
                .. (learned and (" (" .. L["measured"] .. ")") or "") .. "|r")
        end
    end
    if others > 0 then
        table.insert(lines, GREY .. string.format(L["+%d more Limited Supply"], others) .. "|r")
    end
    return lines
end

-- shown in the free space at the bottom left of the merchant window, under the item grid
local function showStay()
    local ok, err = pcall(function()
        local npc = M.lastNpc
        if not (MerchantFrame and MerchantFrame:IsShown() and npc and MerchantFrame.selectedTab ~= 2) then
            if info then info.frame:Hide() end
            return
        end
        local lines = infoLines(npc)
        if #lines == 0 then
            if info then info.frame:Hide() end
            return
        end
        if not info then
            -- own frame above the window's skin (skins put a backdrop frame over the window's own texts);
            -- free space at the bottom left, beside the buyback slot; the text grows upward
            local f = CreateFrame("Frame", nil, MerchantFrame)
            f:SetFrameLevel(MerchantFrame:GetFrameLevel() + 30)
            f:SetPoint("BOTTOMLEFT", MerchantFrame, "BOTTOMLEFT", 14, 12)
            f:SetSize(150, 80)
            f:EnableMouse(false)
            info = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            info:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
            info:SetWidth(150)
            info:SetJustifyH("LEFT")
            info:SetJustifyV("BOTTOM")
            info:SetSpacing(1)
            info.frame = f
        end
        info:SetText(table.concat(lines, "\n"))
        info.frame:Show()
        info:Show()
    end)
    if not ok and not M.infoError then
        M.infoError = true
        RM:Print("merchant panel: " .. tostring(err))
    end
end
M.ShowInfo = showStay
function M.InfoText() return info and info:GetText() end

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
        tostring(stay ~= nil), tostring(info and info:IsVisible() or false)))
    local pc, px, py = RM:PlayerWorldPos()
    RM:Print(string.format("merchant: stay=%s lastEnd=%s pos=%s vendorTime=%s",
        stay and string.format("%ds (last tick %ds ago, d=%s)", stay.last - stay.start, time() - stay.last, tostring(stay.lastD and math.floor(stay.lastD))) or "none",
        tostring(M.lastStayEnd), pc and "ok" or "nil", tostring(npc and RM.realm.vendorTime and RM.realm.vendorTime[npc])))
    local ok, err = pcall(M.Scan, M)
    RM:Print("merchant: scan " .. (ok and "ok" or ("|cffff6060" .. tostring(err) .. "|r")))
end
