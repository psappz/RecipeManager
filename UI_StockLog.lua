-- RecipeManager - tab Stock log: every sighting of a Limited Supply recipe at a vendor (you, your
-- characters, your guild) and how it ended; on the right the history of the selected recipe
-- Copyright (C) 2026 psappz - GPL-3.0-or-later
local _, ns = ...
local RM = ns.RM
local L = ns.L
local W = RM.W
local UI = RM.UI
local SL = RM.StockLog

local GREY, GREEN, ORANGE, GOLD, WHITE = "|cff8a8270", "|cff7ad07a", "|cfff0b45a", "|cffffd100", "|cffd7e0e8"
local RANGES = { { 86400, "last 24 hours" }, { 7 * 86400, "last 7 days" }, { 30 * 86400, "last 30 days" } }
local F = { range = 7 * 86400, npc = 0, watched = false, guild = true, text = "" }
local selected -- { npc, id }

local function vendorName(npc)
    local v = RM.Data.vendors[npc] or RM.realm.vendors[npc]
    return (v and v.name) or ("#" .. tostring(npc))
end

local function vendorZone(npc)
    local v = RM.Data.vendors[npc]
    local p = v and v.points and v.points[1]
    return p and UI.ZoneName(p[1]) or ""
end

local function when(t)
    local today = date("%Y%m%d")
    local d = date("%Y%m%d", t)
    if d == today then return date("%H:%M", t) end
    if d == date("%Y%m%d", time() - 86400) then return L["Yest."] .. " " .. date("%H:%M", t) end
    return date("%d.%m. %H:%M", t)
end

local function result(e)
    if e.res == "auto" then return GREEN .. L["Bought (auto-buy)"] .. "|r" end
    if e.res == "bought" then
        if e.by ~= RM.playerName then return GREEN .. L["Bought (alt)"] .. "|r" end
        return GREEN .. L["Bought"] .. "|r"
    end
    if e.res == "missed" then return ORANGE .. string.format(L["Missed (%d min)"], math.max(1, math.floor((e.gone or 60) / 60))) .. "|r" end
    if e.res == "out" then return GREY .. L["Sold out"] .. "|r" end
    return WHITE .. L["In stock"] .. "|r"
end

local function seenBy(e)
    if e.guild then return L["Guild"] end
    if e.by == RM.playerName then return L["You"] end
    return L["Alt"]
end

function UI:BuildStockLogPage(page)
    local x = 8
    page.watched = W:Check(page, L["Watched only"], function() return F.watched end, function(v) F.watched = v UI:Refresh() end)
    page.watched:SetPoint("TOPLEFT", page, "TOPLEFT", x, -8)
    page.guild = W:Check(page, L["Guild sightings"], function() return F.guild end, function(v) F.guild = v UI:Refresh() end)
    page.guild:SetPoint("LEFT", page.watched, "RIGHT", 150, 0)
    page.search = W:Edit(page, 170, L["Search"], function(text) F.text = (text or ""):lower() UI:Refresh() end)
    page.search:SetPoint("TOPRIGHT", page, "TOPRIGHT", -8, -4)
    page.range = W:Cycle(page, 120, function()
        local o = {}
        for _, r in ipairs(RANGES) do o[#o + 1] = { r[1], L[r[2]] } end
        return o
    end, function() return F.range end, function(v) F.range = v UI:Refresh() end)
    page.range:SetPoint("RIGHT", page.search, "LEFT", -6, 0)
    page.vendor = W:Cycle(page, 170, function()
        local o = { { 0, L["All vendors"] } }
        for _, v in ipairs(SL:Vendors()) do o[#o + 1] = { v.npc, v.name } end
        return o
    end, function() return F.npc end, function(v) F.npc = v UI:Refresh() end)
    page.vendor:SetPoint("RIGHT", page.range, "LEFT", -6, 0)

    page.table = W:Table(page, {
        { "seen", L["Seen"], 82, nil }, { "name", L["Recipe"], 206, nil }, { "vendor", L["Vendor"], 140, nil },
        { "avail", L["Stock"], 44, "RIGHT" }, { "by", L["Seen by"], 70, nil }, { "res", L["Result"], 120, nil },
    }, 22, 15, function(item)
        selected = { npc = item.e.npc, id = item.e.id }
        UI:Refresh()
    end)
    page.table:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -38)
    page.table:SetWidth(668)

    -- detail: the selected recipe at its vendor
    local d = W:Panel(page, 0.04, 0.035, 0.02, 1)
    d:SetBackdropBorderColor(0.4, 0.33, 0.2, 1)
    d:SetPoint("TOPLEFT", page.table, "TOPRIGHT", 6, 0)
    d:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -6, 36)
    d.title = W:Text(d, "GameFontNormal")
    d.title:SetPoint("TOPLEFT", 10, -8)
    d.title:SetPoint("RIGHT", d, "RIGHT", -10, 0)
    d.title:SetJustifyH("LEFT")
    d.title:SetWordWrap(false)
    d.sub = W:Text(d, "GameFontHighlightSmall")
    d.sub:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -3)
    d.sub:SetPoint("RIGHT", d, "RIGHT", -10, 0)
    d.sub:SetJustifyH("LEFT")
    d.sub:SetTextColor(0.62, 0.71, 0.78)
    d.stripLabel = W:Text(d, "GameFontHighlightSmall", L["Sightings, last 7 days"])
    d.stripLabel:SetPoint("TOPLEFT", d.sub, "BOTTOMLEFT", 0, -10)
    d.stripLabel:SetTextColor(0.62, 0.71, 0.78)
    local strip = W:Panel(d, 0.02, 0.02, 0.02, 1)
    strip:SetBackdropBorderColor(0.25, 0.22, 0.16, 1)
    strip:SetPoint("TOPLEFT", d.stripLabel, "BOTTOMLEFT", 0, -4)
    strip:SetPoint("RIGHT", d, "RIGHT", -10, 0)
    strip:SetHeight(26)
    strip.dots = {}
    d.strip = strip
    d.legend = W:Text(d, "GameFontHighlightSmall",
        GREEN .. "●|r " .. L["bought"] .. "   " .. ORANGE .. "●|r " .. L["missed"] .. "   " .. GREY .. "●|r " .. L["sold out"])
    d.legend:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, -4)
    d.stats = W:Text(d, "GameFontHighlightSmall")
    d.stats:SetPoint("TOPLEFT", d.legend, "BOTTOMLEFT", 0, -10)
    d.stats:SetPoint("RIGHT", d, "RIGHT", -10, 0)
    d.stats:SetJustifyH("LEFT")
    d.stats:SetSpacing(3)
    d.advice = W:Text(d, "GameFontHighlightSmall")
    d.advice:SetPoint("TOPLEFT", d.stats, "BOTTOMLEFT", 0, -10)
    d.advice:SetPoint("RIGHT", d, "RIGHT", -10, 0)
    d.advice:SetJustifyH("LEFT")
    d.advice:SetTextColor(0.62, 0.71, 0.78)
    d.watch = W:Button(d, L["Watch"], 90, function()
        if not selected then return end
        RM.db.watch = RM.db.watch or {}
        RM.db.watch[selected.id] = (not RM.db.watch[selected.id]) or nil
        UI:Refresh()
    end)
    d.watch:SetPoint("BOTTOMLEFT", 10, 8)
    d.arrow = W:Button(d, L["Show arrow"], 110, function()
        if not selected then return end
        local v = RM.Data.vendors[selected.npc]
        local p = v and v.points and v.points[1]
        if p then RM.Arrow:Point(selected.npc, p, { selected.id }) end
    end)
    d.arrow:SetPoint("LEFT", d.watch, "RIGHT", 6, 0)
    page.detail = d

    page.summary = W:Text(page, "GameFontHighlightSmall")
    page.summary:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 10, 12)
    page.summary:SetTextColor(0.62, 0.71, 0.78)
    page.clear = W:Button(page, L["Clear log..."], 110, function()
        StaticPopup_Show("RECIPEMANAGER_STOCKLOG_CLEAR")
    end)
    page.clear:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -8, 6)
    page.copy = W:Button(page, L["Copy as text"], 110, function() UI:ShowStockLogText() end)
    page.copy:SetPoint("RIGHT", page.clear, "LEFT", -6, 0)
end

StaticPopupDialogs["RECIPEMANAGER_STOCKLOG_CLEAR"] = {
    text = L["Clear the whole stock log? This cannot be undone."],
    button1 = YES, button2 = NO,
    OnAccept = function() RM.realm.stockLog = {} selected = nil UI:Refresh() end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

-- copy window: the filtered log as text (date;recipe;vendor;stock;seen by;result)
function UI:ShowStockLogText()
    local f = UI.stockText
    if not f then
        f = W:Panel(UIParent, 0.04, 0.035, 0.02, 0.97)
        f:SetSize(560, 320)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:EnableMouse(true)
        W:Close(f, function() f:Hide() end)
        local sf = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", 10, -28)
        sf:SetPoint("BOTTOMRIGHT", -30, 10)
        f.edit = CreateFrame("EditBox", nil, sf)
        f.edit:SetMultiLine(true)
        f.edit:SetFontObject(GameFontHighlightSmall)
        f.edit:SetWidth(510)
        f.edit:SetAutoFocus(false)
        f.edit:SetScript("OnEscapePressed", function() f:Hide() end)
        sf:SetScrollChild(f.edit)
        f.hint = W:Text(f, "GameFontNormalSmall", L["Ctrl+C copies the selected text."])
        f.hint:SetPoint("TOPLEFT", 10, -8)
        UI.stockText = f
    end
    f.edit:SetText(SL:Text(SL:List(UI.StockLogFilter())))
    f:Show()
    f.edit:SetFocus()
    f.edit:HighlightText()
end

function UI.StockLogFilter()
    return { since = time() - F.range, npc = F.npc ~= 0 and F.npc or nil, watched = F.watched, guild = F.guild, text = F.text }
end

local function dotColor(res)
    if res == "bought" or res == "auto" then return 0.48, 0.82, 0.48 end
    if res == "missed" then return 0.94, 0.71, 0.35 end
    if res == "out" then return 0.54, 0.51, 0.44 end
    return 0.84, 0.88, 0.91
end

local function refreshDetail(page)
    local d = page.detail
    for _, dot in ipairs(d.strip.dots) do dot:Hide() end
    if not selected then
        d.title:SetText(GREY .. L["Click a sighting for the history of that recipe."] .. "|r")
        d.sub:SetText("")
        d.stats:SetText("")
        d.advice:SetText("")
        d.watch:Hide() d.arrow:Hide() d.stripLabel:Hide() d.strip:Hide() d.legend:Hide()
        return
    end
    d.watch:Show() d.arrow:Show() d.stripLabel:Show() d.strip:Show() d.legend:Show()
    local npc, id = selected.npc, selected.id
    local name, color = UI.ItemName(id)
    local watched = RM.db.watch and RM.db.watch[id]
    d.title:SetText((watched and (GOLD .. "★|r ") or "") .. (color or "") .. name .. "|r")
    local zone = vendorZone(npc)
    d.sub:SetText(vendorName(npc) .. (zone ~= "" and (" · " .. zone) or ""))
    d.watch:SetText(watched and L["Watched"] or L["Watch"])

    local s = SL:Stats(npc, id, 7)
    local w = d.strip:GetWidth()
    if not w or w < 20 then w = 250 end
    for i, p in ipairs(s.points) do
        local dot = d.strip.dots[i]
        if not dot then
            dot = d.strip:CreateTexture(nil, "OVERLAY")
            dot:SetSize(7, 7)
            dot:SetTexture("Interface\\Buttons\\WHITE8X8")
            d.strip.dots[i] = dot
        end
        local frac = (p.t - s.since) / (7 * 86400)
        dot:ClearAllPoints()
        dot:SetPoint("LEFT", d.strip, "LEFT", 4 + frac * (w - 14), 0)
        dot:SetColorTexture(dotColor(p.res))
        dot:Show()
    end

    local lines = {}
    local r = RM.Data:RestockSeconds(id, npc)
    lines[#lines + 1] = L["Restock (measured)"] .. ": " .. WHITE .. (r and RM.Merchant.Duration(r) or "-") .. "|r"
    local back = RM.Merchant.RestockText(npc, id)
    if back then lines[#lines + 1] = L["Back"] .. ": " .. GOLD .. back .. "|r" end
    lines[#lines + 1] = string.format(L["Seen in stock: %d times"], s.inStock)
    lines[#lines + 1] = L["Bought / missed"] .. ": " .. GREEN .. s.bought .. "|r / " .. ORANGE .. s.missed .. "|r"
    d.stats:SetText(table.concat(lines, "\n"))
    if s.missed > 0 and s.fastest then
        d.advice:SetText(string.format(L["Gone within %d min of being seen %d times: other players watch this vendor. Be there shortly before the restock."],
            math.max(1, math.floor(s.fastest / 60)), s.missed))
    else
        d.advice:SetText("")
    end
end

function UI:RefreshStockLog(page)
    local list = SL:List(UI.StockLogFilter())
    local data = {}
    for _, e in ipairs(list) do
        local name, color = UI.ItemName(e.id)
        local star = RM.db.watch and RM.db.watch[e.id]
        local isSel = selected and selected.npc == e.npc and selected.id == e.id
        data[#data + 1] = {
            seen = when(e.t),
            name = (star and (GOLD .. "★|r ") or "") .. (color or "") .. name .. "|r",
            vendor = vendorName(e.npc) .. " " .. GREY .. vendorZone(e.npc) .. "|r",
            avail = tostring(e.avail or 0),
            by = seenBy(e),
            res = result(e),
            sortValues = { seen = e.t, avail = e.avail or 0 },
            e = e, itemID = e.id, selected = isSel,
        }
    end
    page.table:SetData(data)
    page.vendor:Refresh()
    page.range:Refresh()
    local total = #SL:List({ since = time() - F.range })
    page.summary:SetText(string.format(L["%d sightings in this period (%d shown) · kept for 30 days"], total, #data))
    refreshDetail(page)
end

RM:Listen("STOCKLOG_CHANGED", function() if UI.tab == "stock" then UI:RefreshSoon() end end)
