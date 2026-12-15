-- RecipeManager - Vendor panel: a window beside the merchant window (in the style of the profession
-- copilot) with every recipe of this vendor, the time spent here and, for the selected recipe, all
-- details: stock and restock of Limited Supply, prices and margin, crafting and your characters.
-- Copyright (C) 2026 psappz - GPL-3.0-or-later
local _, ns = ...
local RM = ns.RM
local L = ns.L

local MP = {}
RM.MerchantPanel = MP

local GREY, GOLD = "|cff8a8270", "|cffffd100"
local STAR = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:12|t"

local function enabled() return RM.settings.merchantPanel ~= false end
local function watchlist() return (RM.db and RM.db.watch) or {} end

-- stock state of a Limited Supply recipe, short (table) and long (details)
local function stockText(npc, id, o)
    if not (o and o.limited) then return nil end
    if (o.avail or 0) > 0 then
        return "|cff7ad07a" .. string.format(L["%d in stock"], o.avail) .. "|r"
    end
    local t = "|cffff6a3d" .. L["sold out"] .. "|r"
    local r = RM.Merchant.RestockText(npc, id)
    if r then t = t .. ", " .. r end
    return t
end

function MP:Rows(npc)
    local obs = npc and RM.realm.observations[npc] or {}
    local watch = watchlist()
    local list = {}
    for id, o in pairs(obs) do
        if RM.Data.recipes[id] then
            local s = RM.Rules:Status(id, npc)
            if s and not s.offSeason then
                table.insert(list, { id = id, o = o, s = s, watched = watch[id] and true or false,
                    name = RM.UI.ItemName(id) or ("#" .. id) })
            end
        end
    end
    -- watched first, then Limited Supply, then what this character can learn, then by name
    local function rank(r)
        return (r.watched and 0 or 4) + (r.o.limited and 0 or 2) + ((r.s.state == "learnable" or r.s.state == "presale") and 0 or 1)
    end
    table.sort(list, function(a, b)
        local ra, rb = rank(a), rank(b)
        if ra ~= rb then return ra < rb end
        return a.name < b.name
    end)
    return list
end

function MP:DetailLines(npc, r)
    local id, s, o = r.id, r.s, r.o
    local rec = RM.Data.recipes[id]
    local out = {}
    local function add(t) table.insert(out, t) end
    local function head(t) add(GOLD .. t .. "|r") end
    add(RM.UI.ProfName(rec.skillLine) .. " " .. (s.req or "?") .. "  -  " .. L[RM.Data:Rank(s.req) or "Apprentice"]
        .. "  -  " .. (s.bind or "") .. "  -  " .. s.color .. s.text .. "|r")
    if s.season then
        add("|cffff9966" .. string.format(L["only during %s"], L[RM.Data.HOLIDAYS[s.season].key]) .. "|r")
    end

    head(L["At this vendor"])
    if o.price then add(L["vendor"] .. ": " .. RM:Money(o.price)) end
    if o.limited then
        add("|cffff6a3d" .. L["Limited Supply"] .. "|r  " .. stockText(npc, id, o))
        local restock, learned = RM.Data:RestockSeconds(id, npc)
        if restock then
            add(string.format(L["restock about %d min"], math.floor(restock / 60)) .. (learned and (" (" .. L["measured"] .. ")") or ""))
        end
        if (o.avail or 0) <= 0 and o.soldOutSince and not RM.Merchant:Restock(npc, id) then
            add("|cffffd100" .. string.format(L["RESTOCK_UNKNOWN"], date("%H:%M", o.lastSoldOut or o.soldOutSince)) .. "|r")
        end
        if (o.avail or 0) <= 0 and o.soldOutSince then
            add(GREY .. string.format(L["sold out since %s"], date("%H:%M", o.soldOutSince)) .. "|r")
        end
        if o.lastAvail and (o.avail or 0) <= 0 then
            add(GREY .. string.format(L["last seen in stock %s ago"], RM.UI.Age(o.lastAvail)) .. "|r")
        end
    end
    if s.bind ~= "BoP" then
        add(L["AH recipe"] .. ": " .. (s.ahPrice and RM:Money(s.ahPrice) or L["no price"]) .. "  -  " .. L["Margin"] .. ": "
            .. (s.margin and ((s.hot and "|cffffb100" or "") .. RM:Money(s.margin) .. "|r") or "-")
            .. (s.hot and ("  |cffffb100[" .. L["HOT"] .. "]|r") or ""))
        local ev = RM.Sales and RM.Sales:Evidence(id, s.vendorPrice, s.limited)
        if ev then add(L["Sales"] .. ": " .. string.format(L["%d of %d sold"], ev.s, ev.s + ev.f) .. (ev.realized and ("  -  " .. RM:Money(ev.realized)) or "")) end
    end

    head(L["Crafting"])
    for _, t in ipairs(RM.UI.RecipeCraftLines(id, rec)) do add(t) end
    head(L["My characters"])
    for _, t in ipairs(RM.UI.RecipeCharLines(id, rec, s)) do add(t) end
    return out
end

function MP:Build(host)
    local W = RM.W
    local p = W:Panel(host, 0.06, 0.05, 0.03, 0.97)
    p:SetBackdropBorderColor(0.54, 0.45, 0.28, 1)
    p:SetWidth(360)
    p:SetFrameStrata(host:GetFrameStrata())
    p:SetFrameLevel(host:GetFrameLevel() + 20)
    p:EnableMouse(true)
    p.title = W:Text(p, "GameFontNormal", "RecipeManager")
    p.title:SetPoint("TOPLEFT", 10, -8)
    p.title:SetPoint("RIGHT", p, "RIGHT", -10, 0)
    p.title:SetJustifyH("LEFT")
    p.title:SetWordWrap(false)
    p.info = W:Text(p, "GameFontDisableSmall")
    p.info:SetPoint("TOPLEFT", 10, -26)
    -- automatic purchase: on or off with price limit and quantity; click opens the settings
    p.auto = CreateFrame("Button", nil, p)
    p.auto:SetPoint("TOPLEFT", 10, -40)
    p.auto:SetSize(330, 14)
    p.auto.text = W:Text(p.auto, "GameFontHighlightSmall")
    p.auto.text:SetPoint("LEFT")
    p.auto:SetScript("OnClick", function() if RM.UI and RM.UI.Toggle then RM.UI:Toggle("settings") end end)
    p.auto:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L["Automatic purchase"], 1, 0.82, 0)
        GameTooltip:AddLine(L["AUTOBUY_HINT"], 1, 1, 1, true)
        GameTooltip:AddLine(L["Click: open the settings"], 0.5, 0.8, 1, true)
        GameTooltip:Show()
    end)
    p.auto:SetScript("OnLeave", function() GameTooltip:Hide() end)

    p.maxRows = 8
    p.table = W:Table(p, {
        { "star", "", 18, "CENTER" }, { "name", L["Recipe"], 168, nil }, { "state", L["Status"], 124, nil },
        { "buy", L["Buy"], 42, "RIGHT", L["TIP_BUY_COLUMN"] },
    }, 20, p.maxRows, function(item) MP:Select(item.r.id) end)
    p.table:SetPoint("TOPLEFT", 4, -56)
    p.table:SetPoint("RIGHT", -4, 0)

    local d = W:Panel(p, 0.04, 0.035, 0.02, 1)
    d:SetBackdropBorderColor(0.4, 0.33, 0.2, 1)
    d:SetPoint("TOPLEFT", p.table, "BOTTOMLEFT", 2, -4)
    d:SetPoint("RIGHT", p, "RIGHT", -6, 0)
    d:SetPoint("BOTTOM", p, "BOTTOM", 0, 6)
    d.icon = d:CreateTexture(nil, "ARTWORK")
    d.icon:SetSize(18, 18)
    d.icon:SetPoint("TOPLEFT", 8, -7)
    d.title = W:Text(d, "GameFontNormal")
    d.title:SetPoint("LEFT", d.icon, "RIGHT", 6, 0)
    d.title:SetPoint("RIGHT", d, "RIGHT", -8, 0)
    d.title:SetJustifyH("LEFT")
    d.title:SetWordWrap(false)
    -- page through the watched recipes of this vendor: < 1/3 >
    local function arrow(dir)
        local b = CreateFrame("Button", nil, d)
        b:SetSize(20, 20)
        local tex = dir < 0 and "Interface\\Buttons\\UI-SpellbookIcon-PrevPage" or "Interface\\Buttons\\UI-SpellbookIcon-NextPage"
        b:SetNormalTexture(tex .. "-Up")
        b:SetPushedTexture(tex .. "-Down")
        b:SetDisabledTexture(tex .. "-Disabled")
        b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
        b:SetScript("OnClick", function() MP:Page(dir) end)
        return b
    end
    d.next = arrow(1)
    d.next:SetPoint("TOPRIGHT", -4, -5)
    d.pageText = W:Text(d, "GameFontHighlightSmall")
    d.pageText:SetPoint("RIGHT", d.next, "LEFT", -1, 0)
    d.prev = arrow(-1)
    d.prev:SetPoint("RIGHT", d.pageText, "LEFT", -1, 0)
    -- long details scroll with the mouse wheel
    d.scroll = CreateFrame("ScrollFrame", nil, d)
    d.scroll:SetPoint("TOPLEFT", 8, -30)
    d.scroll:SetPoint("BOTTOMRIGHT", -8, 34)
    d.child = CreateFrame("Frame", nil, d.scroll)
    d.child:SetSize(320, 10)
    d.scroll:SetScrollChild(d.child)
    d.text = W:Text(d.child, "GameFontHighlightSmall")
    d.text:SetPoint("TOPLEFT")
    d.text:SetWidth(320)
    d.text:SetJustifyH("LEFT")
    d.text:SetJustifyV("TOP")
    d.text:SetSpacing(2)
    d.scroll:EnableMouseWheel(true)
    d.scroll:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, (d.text:GetStringHeight() or 0) - (self:GetHeight() or 0))
        self:SetVerticalScroll(math.min(max, math.max(0, self:GetVerticalScroll() - delta * 24)))
    end)
    d.open = W:Button(d, L["Open in RecipeManager"], 150, function()
        if d.id and RM.UI then RM.UI:SelectRecipe(d.id, MP.npc) end
    end)
    d.open:SetPoint("BOTTOMRIGHT", -6, 6)
    d.watch = W:Button(d, L["Watch"], 90, function()
        if not d.id or not RM.db then return end
        RM.db.watch = RM.db.watch or {}
        RM.db.watch[d.id] = (not RM.db.watch[d.id]) or nil
        RM:Fire("WATCH_CHANGED")
        MP:Refresh()
        if RM.Merchant.UpdateHighlight then RM.Merchant:UpdateHighlight() end
    end)
    d.watch:SetPoint("RIGHT", d.open, "LEFT", -6, 0)
    -- target over all visits for the automatic purchase (0 = the quantity per visit from the settings)
    d.targetLabel = W:Text(d, "GameFontHighlightSmall", L["Target"])
    d.targetLabel:SetPoint("BOTTOMLEFT", 8, 11)
    d.target = W:Number(d, 32, function()
        local t = d.id and RM.Merchant:Target(d.id)
        return t and t.target or 0
    end, function(v)
        if d.id then RM.Merchant:SetTarget(d.id, v) MP:Refresh() end
    end)
    d.target:SetPoint("LEFT", d.targetLabel, "RIGHT", 4, 0)
    d.target:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L["Target"], 1, 0.82, 0)
        GameTooltip:AddLine(L["TIP_TARGET"], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    d.target:SetScript("OnLeave", function() GameTooltip:Hide() end)
    d.targetText = W:Text(d, "GameFontDisableSmall")
    d.targetText:SetPoint("LEFT", d.target, "RIGHT", 4, 0)
    p.detail = d
    return p
end

-- previous / next watched recipe (wraps around)
function MP:Page(dir)
    local list = self.watchedIds or {}
    if #list < 2 then return end
    local pos = 1
    for i, id in ipairs(list) do if id == self.selected then pos = i end end
    pos = (pos - 1 + dir) % #list + 1
    self:Select(list[pos])
    local p = self.panel
    if p then p.table:ShowItem(function(item) return item.itemID == list[pos] end) end
end

function MP:Select(id)
    self.selected = id
    self.userSelected = true
    self:Refresh()
end

local function toggleButton(host)
    if host.rmPanelButton then return end
    local b = RM.W:Button(host, "RecipeManager", 120, function()
        RM.settings.merchantPanel = not enabled()
        MP:Refresh()
    end)
    b:SetFrameStrata("HIGH")
    b:SetPoint("BOTTOMRIGHT", host, "TOPRIGHT", 0, 2)
    host.rmPanelButton = b
end

function MP:Refresh()
    local host = MerchantFrame
    if not host then return end
    local npc = RM.Merchant.lastNpc
    if not host:IsShown() then return end
    local rows = self:Rows(npc)
    -- only at vendors that sell recipes (or where we already are)
    if #rows == 0 and not RM.Merchant:StayNpc(npc) then
        if host.rmPanel then host.rmPanel:Hide() end
        if host.rmPanelButton then host.rmPanelButton:Hide() end
        return
    end
    toggleButton(host)
    host.rmPanelButton:Show()
    if not enabled() then
        if host.rmPanel then host.rmPanel:Hide() end
        return
    end
    local p = host.rmPanel or self:Build(host)
    host.rmPanel = p
    self.panel, self.npc = p, npc
    p:ClearAllPoints()
    p:SetPoint("TOPLEFT", host, "TOPRIGHT", 4, 0)
    p:SetPoint("BOTTOMLEFT", host, "BOTTOMRIGHT", 4, 0)
    p:Show()

    local v = npc and RM.Data.vendors[npc]
    p.title:SetText("RecipeManager - " .. ((v and v.name) or RM.Merchant.lastNpcName or "?"))
    local here = RM.Merchant:StayNpc(npc) and RM.Merchant:StaySeconds() or 0
    p.info:SetText(string.format(L["Time here: %s"], RM.Merchant.Duration(here)) .. GREY .. "   "
        .. string.format(L["All visits: %s"], RM.Merchant.Duration(RM.Merchant:TimeAt(npc))) .. "|r")

    local set = RM.settings
    if set.autoBuy then
        p.auto.text:SetText(L["Automatic purchase"] .. ": |cff7ad07a" .. L["on"] .. "|r" .. GREY .. "  -  "
            .. string.format(L["up to %s each, %d per visit"], RM:Money((tonumber(set.autoBuyMax) or 0) * 10000), tonumber(set.autoBuyQty) or 1) .. "|r")
    else
        p.auto.text:SetText(L["Automatic purchase"] .. ": " .. GREY .. L["off"] .. "|r")
    end

    -- keep the selection; otherwise the first row (watched Limited Supply first)
    local sel
    for _, r in ipairs(rows) do if r.id == self.selected then sel = r end end
    if not sel or (not self.userSelected and rows[1] ~= sel) then sel = rows[1] end
    if self.lastNpc ~= npc then self.lastNpc, self.userSelected = npc, false sel = rows[1] end
    self.selected = sel and sel.id

    local data = {}
    for _, r in ipairs(rows) do
        local state = stockText(npc, r.id, r.o) or (r.s.color .. r.s.text .. "|r")
        local _, color = RM.UI.ItemName(r.id)
        -- what the automatic purchase takes when the recipe is in stock
        local buy, buyTip = "", nil
        if r.watched then
            local n, why = RM.Merchant:BuyPlan(r.id, r.o.price)
            local t = RM.Merchant:Target(r.id)
            if n > 0 then
                buy = "|cff7ad07a" .. n .. "x|r"
                buyTip = t and string.format(L["%d of %d"], t.bought or 0, t.target) or L["per visit"]
            else
                buy = GREY .. "-|r"
                buyTip = why
            end
        end
        table.insert(data, {
            buy = buy,
            onTooltip = function(tip)
                tip:SetItemByID(r.id)
                if r.watched then
                    tip:AddLine(" ")
                    tip:AddLine(L["Automatic purchase"] .. ": " .. (buy ~= "" and buy or "-") .. (buyTip and ("  " .. buyTip) or ""), 1, 0.82, 0, true)
                end
            end,
            star = r.watched and STAR or "",
            name = (color or "|cffffffff") .. r.name .. "|r",
            state = state,
            r = r, itemID = r.id, selected = r == sel,
        })
    end
    p.table:SetVisibleRows(math.min(p.maxRows, math.max(3, #data)))
    p.table:SetData(data)

    local d = p.detail
    -- arrows only with at least two watched recipes here
    local ids, pos = {}, nil
    for _, r in ipairs(rows) do if r.watched then table.insert(ids, r.id) if r == sel then pos = #ids end end end
    self.watchedIds = ids
    local paging = #ids >= 2
    d.prev:SetShown(paging) d.next:SetShown(paging) d.pageText:SetShown(paging)
    d.pageText:SetText(paging and ((pos or "-") .. "/" .. #ids) or "")
    d.title:SetPoint("RIGHT", d, "RIGHT", paging and -72 or -8, 0)
    if not sel then
        d.icon:SetTexture(nil)
        d.title:SetText(GREY .. L["No recipes recorded at this vendor yet."] .. "|r")
        d.text:SetText("")
        d.open:Hide() d.watch:Hide()
        d.targetLabel:Hide() d.target:Hide() d.targetText:Hide()
        return
    end
    local tag = (sel.o.limited and ("|cffff6a3d[" .. L["LIMITED SUPPLY"] .. "]|r ") or "")
    local _, color = RM.UI.ItemName(sel.id)
    d.id = sel.id
    d.icon:SetTexture(C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(sel.id) or "Interface\\Icons\\INV_Scroll_03")
    d.title:SetText(tag .. (color or "") .. sel.name .. "|r")
    local text = table.concat(self:DetailLines(npc, sel), "\n")
    if d.text:GetText() ~= text then
        d.text:SetText(text)
        if d.shownId ~= sel.id then d.scroll:SetVerticalScroll(0) end
    end
    d.shownId = sel.id
    d.child:SetHeight(math.max(10, d.text:GetStringHeight() or 10))
    d.watch:SetText(sel.watched and L["Watched"] or L["Watch"])
    d.open:Show() d.watch:Show()
    d.targetLabel:SetShown(sel.watched) d.target:SetShown(sel.watched) d.targetText:SetShown(sel.watched)
    if sel.watched then
        if not d.target:HasFocus() then d.target:Refresh() end
        local t = RM.Merchant:Target(sel.id)
        d.targetText:SetText(t and string.format(L["%d of %d"], t.bought or 0, t.target) or L["per visit"])
    end
end

RM:On("MERCHANT_SHOW", function() C_Timer.After(0.3, function() MP:Refresh() end) end)
