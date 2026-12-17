-- RecipeManager - tab "Focus / Settings": focus professions, warnings, prices, twinks, muted vendors
-- Copyright (C) 2026 psappz - GPL-3.0-or-later
local _, ns = ...
local RM = ns.RM
local L = ns.L
local W = RM.W

local S = {}
RM.Settings = S

local function focus() return RM.char.focus end
local function setFocus(t) RM.char.focus = t RM:Fire("FOCUS_CHANGED") RM.UI:Refresh() end

function S.Build(page)
    local controls = {}
    page.controls = controls
    local function add(c) table.insert(controls, c) return c end

    -- Focus professions -------------------------------------------------
    local box = W:Panel(page)
    box:SetPoint("TOPLEFT", 4, -4)
    box:SetSize(470, 298)
    local h = W:Text(box, "GameFontNormal", L["Focus professions"])
    h:SetPoint("TOPLEFT", 10, -8)
    local mine = W:Button(box, L["My professions"], 120, function()
        local t = {}
        for skill in pairs(RM.Prof.Me().profs or {}) do t[skill] = true end
        setFocus(t)
    end)
    mine:SetPoint("TOPLEFT", 10, -28)
    local twinks = W:Button(box, L["Mine + twinks"], 120, function()
        local t = {}
        for skill in pairs(RM.Prof.Me().profs or {}) do t[skill] = true end
        for _, n in ipairs(RM.Prof:Twinks()) do
            local c = RM.realm.chars[n]
            if c.twink ~= false then for skill in pairs(c.profs or {}) do t[skill] = true end end
        end
        setFocus(t)
    end)
    twinks:SetPoint("LEFT", mine, "RIGHT", 6, 0)
    local none = W:Button(box, L["No focus"], 120, function() setFocus(nil) end)
    none:SetPoint("LEFT", twinks, "RIGHT", 6, 0)
    local i = 0
    for _, skill in ipairs(RM.Data.PROFESSION_ORDER) do
        local col, row = i % 3, math.floor(i / 3)
        local c = add(W:Check(box, RM.Data:ProfessionName(skill),
            function() local f = focus() return f and f[skill] or false end,
            function(v)
                local f = focus() or {}
                f[skill] = v or nil
                setFocus(next(f) and f or nil)
            end))
        c:SetPoint("TOPLEFT", 10 + col * 150, -58 - row * 26)
        i = i + 1
    end
    -- Automatic purchase of watched Limited Supply recipes
    local ah = W:Text(box, "GameFontNormal", L["Automatic purchase"])
    ah:SetPoint("TOPLEFT", 10, -136)
    local set = RM.settings
    local ab = add(W:Check(box, L["Buy watched recipes at the vendor automatically"],
        function() return set.autoBuy end, function(v) set.autoBuy = v end))
    ab:SetPoint("TOPLEFT", 10, -154)
    local mpL = W:Text(box, "GameFontHighlightSmall", L["Max. price per recipe"])
    mpL:SetPoint("TOPLEFT", 32, -182)
    local mp = add(W:Number(box, 44, function() return set.autoBuyMax or 5 end,
        function(v) set.autoBuyMax = math.max(0, math.floor(v + 0.5)) end))
    mp:SetPoint("LEFT", mpL, "RIGHT", 8, 0)
    local mpG = W:Text(box, "GameFontHighlightSmall", L["gold"])
    mpG:SetPoint("LEFT", mp, "RIGHT", 6, 0)
    local mqL = W:Text(box, "GameFontHighlightSmall", L["Max. quantity per recipe"])
    mqL:SetPoint("LEFT", mpG, "RIGHT", 24, 0)
    local mq = add(W:Number(box, 36, function() return set.autoBuyQty or 3 end,
        function(v) set.autoBuyQty = math.max(1, math.min(20, math.floor(v + 0.5))) end))
    mq:SetPoint("LEFT", mqL, "RIGHT", 8, 0)
    local hint = W:Text(box, "GameFontDisableSmall", L["AUTOBUY_HINT"])
    hint:SetPoint("TOPLEFT", 32, -200)
    hint:SetWidth(430)
    hint:SetSpacing(1)
    hint:SetJustifyH("LEFT")
    page.focusText = W:Text(box, "GameFontDisableSmall")
    page.focusText:SetPoint("BOTTOMLEFT", 10, 10)
    page.focusText:SetWidth(450)
    page.focusText:SetJustifyH("LEFT")

    -- Warnings & prices ---------------------------------------------------
    local w = W:Panel(page)
    w:SetPoint("TOPLEFT", box, "TOPRIGHT", 8, 0)
    w:SetPoint("RIGHT", page, "RIGHT", -4, 0)
    w:SetHeight(298)
    local h2 = W:Text(w, "GameFontNormal", L["Warnings and prices"])
    h2:SetPoint("TOPLEFT", 10, -8)
    local set = RM.settings
    local c1 = add(W:Check(w, L["Warn for recipes of my / focus professions"], function() return set.warnProfessions end, function(v) set.warnProfessions = v end))
    c1:SetPoint("TOPLEFT", 8, -26)
    local c2 = add(W:Check(w, L["Warn only for Limited Supply"], function() return set.warnLimitedOnly end, function(v) set.warnLimitedOnly = v end))
    c2:SetPoint("TOPLEFT", 8, -50)
    local c3 = add(W:Check(w, L["Warning sound"], function() return set.sound end, function(v) set.sound = v end))
    c3:SetPoint("TOPLEFT", 300, -50)
    local c5 = add(W:Check(w, L["Restock reminder"], function() return set.restockReminder end, function(v) set.restockReminder = v end))
    c5:SetPoint("TOPLEFT", 300, -26)
    c5:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["Restock reminder"], 1, 0.82, 0)
        GameTooltip:AddLine(L["TIP_RESTOCK_REMINDER"], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    c5:HookScript("OnLeave", function() GameTooltip:Hide() end)
    local c4 = add(W:Check(w, L["Warn only for recipes I can learn"], function() return set.warnLearnableOnly end,
        function(v) set.warnLearnableOnly = v end))
    c4:SetPoint("TOPLEFT", 8, -74)
    local c4p = W:Text(w, "GameFontHighlightSmall", "+")
    c4p:SetPoint("LEFT", c4.text, "RIGHT", 10, 0)
    local c4n = add(W:Number(w, 36, function() return set.learnAhead or 0 end,
        function(v) set.learnAhead = math.max(0, math.min(300, math.floor(v + 0.5))) end))
    c4n:SetPoint("LEFT", c4p, "RIGHT", 4, 0)
    local c4l = W:Text(w, "GameFontHighlightSmall", L["skill points"])
    c4l:SetPoint("LEFT", c4n, "RIGHT", 6, 0)
    for _, f in ipairs({ c4, c4n }) do
        f:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(L["Warn only for recipes I can learn"], 1, 0.82, 0)
            GameTooltip:AddLine(L["TIP_LEARNABLE_ONLY"], 1, 1, 1, true)
            GameTooltip:Show()
        end)
        f:HookScript("OnLeave", function() GameTooltip:Hide() end)
    end
    -- at most one warning (and arrow) every n minutes, wherever you are: cities have many vendors
    local lc = W:Text(w, "GameFontHighlightSmall", L["At most one warning every"])
    lc:SetPoint("TOPLEFT", 14, -102)
    local nc = add(W:Number(w, 36, function() return set.alertCooldown or 5 end,
        function(v) set.alertCooldown = math.max(0, math.min(120, math.floor(v + 0.5))) end))
    nc:SetPoint("LEFT", lc, "RIGHT", 10, 0)
    local lcm = W:Text(w, "GameFontHighlightSmall", L["min"])
    lcm:SetPoint("LEFT", nc, "RIGHT", 4, 0)
    nc:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["At most one warning every"], 1, 0.82, 0)
        GameTooltip:AddLine(L["TIP_ALERT_COOLDOWN"], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    nc:HookScript("OnLeave", function() GameTooltip:Hide() end)
    local l1 = W:Text(w, "GameFontHighlightSmall", L["Warning distance"])
    l1:SetPoint("TOPLEFT", 14, -126)
    page.warnLabel = l1
    local n1 = add(W:Number(w, 60, function() return RM:ToUnit(set.warnDistance) end, function(v) set.warnDistance = math.max(50, RM:FromUnit(v)) end))
    n1:SetPoint("LEFT", l1, "RIGHT", 10, 0)
    local lm = W:Text(w, "GameFontHighlightSmall", L["Hot only from a margin of"])
    lm:SetPoint("LEFT", n1, "RIGHT", 24, 0)
    local nm = add(W:Number(w, 50, function() return (set.hotMinMargin or 0) / 100 end,
        function(v) set.hotMinMargin = math.max(0, math.floor(v * 100 + 0.5)) RM:Fire("PRICES_CHANGED") end))
    nm:SetPoint("LEFT", lm, "RIGHT", 10, 0)
    local lms = W:Text(w, "GameFontHighlightSmall", L["silver"])
    lms:SetPoint("LEFT", nm, "RIGHT", 4, 0)
    local l2 = W:Text(w, "GameFontHighlightSmall", L["Hot from AH price >"])
    l2:SetPoint("TOPLEFT", 14, -150)
    local n2 = add(W:Number(w, 40, function() return set.hotFactor end, function(v) set.hotFactor = math.max(1, v) end))
    n2:SetPoint("LEFT", l2, "RIGHT", 10, 0)
    local l3 = W:Text(w, "GameFontHighlightSmall", L["x vendor price, very lucrative from"])
    l3:SetPoint("LEFT", n2, "RIGHT", 6, 0)
    local n3 = add(W:Number(w, 40, function() return set.luxFactor end, function(v) set.luxFactor = math.max(1, v) end))
    n3:SetPoint("LEFT", l3, "RIGHT", 10, 0)
    local l3b = W:Text(w, "GameFontHighlightSmall", "x")
    l3b:SetPoint("LEFT", n3, "RIGHT", 4, 0)
    local l4 = W:Text(w, "GameFontHighlightSmall", L["AH addon"])
    l4:SetPoint("TOPLEFT", 14, -174)
    local src = add(W:Cycle(w, 200, function()
        local o = { { "auto", L["Automatic"] } }
        for _, k in ipairs(RM.Prices.ORDER) do
            local avail = RM.Prices.sources[k].available()
            table.insert(o, { k, L["SRC_" .. k] .. (avail and "" or (" (" .. L["not installed"] .. ")")) })
        end
        if RM.Prices:RecipeScanAllowed() then table.insert(o, { "recipescan", L["RecipeScan (own scan)"] }) end
        return o
    end, function() return set.priceSource end, function(v) set.priceSource = v RM:Fire("PRICES_CHANGED") end))
    src:SetPoint("LEFT", l4, "RIGHT", 10, 0)
    page.srcHint = W:Text(w, "GameFontDisableSmall")
    page.srcHint:SetPoint("TOPLEFT", 14, -194)
    page.srcHint:SetWidth(440)
    page.srcHint:SetJustifyH("LEFT")
    local i1 = add(W:Check(w, L["Recipe info in item tooltips"], function() return set.tooltip end, function(v) set.tooltip = v end))
    i1:SetPoint("TOPLEFT", 8, -208)
    local i2 = add(W:Check(w, L["TomTom arrow instead of the own arrow"], function() return set.useTomTom end, function(v) set.useTomTom = v end))
    i2:SetPoint("TOPLEFT", 240, -208)
    local i3 = add(W:Check(w, L["No warning for recipes you already own (Syndicator)"], function() return set.skipOwned end, function(v) set.skipOwned = v end))
    i3:SetPoint("TOPLEFT", 8, -230)
    local i5 = add(W:Check(w, L["No warning for recipes this character already knows"], function() return set.skipKnown end,
        function(v) set.skipKnown = v end))
    i5:SetPoint("TOPLEFT", 8, -252)
    i5:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["No warning for recipes this character already knows"], 1, 0.82, 0)
        GameTooltip:AddLine(L["TIP_SKIP_KNOWN"], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    i5:HookScript("OnLeave", function() GameTooltip:Hide() end)
    i3:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["No warning for recipes you already own (Syndicator)"], 1, 0.82, 0)
        GameTooltip:AddLine(L["TIP_SKIP_OWNED"], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    i3:HookScript("OnLeave", function() GameTooltip:Hide() end)
    local i4 = add(W:Check(w, L["Share sales and Limited Supply sightings with RecipeManager users in my guild"], function() return set.shareGuild end, function(v)
        set.shareGuild = v
        if v then RM.Sales:Share(true) RM.Sales:Request() end
    end))
    i4:SetPoint("TOPLEFT", 8, -274)

    -- Twinks ----------------------------------------------------------------
    local t = W:Panel(page)
    t:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -8)
    t:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -4, 4)
    page.family = ns.Family.Bar(t, L["Manager family"])
    page.family:SetPoint("BOTTOMLEFT", 10, 8)
    page.twinkHeader = W:Text(t, "GameFontNormal")
    page.twinkHeader:SetPoint("TOPLEFT", 10, -8)
    page.unmute = W:Button(t, L["Unmute all vendors"], 160, function() wipe(RM.settings.muted) RM.UI:Refresh() end)
    page.unmute:SetPoint("TOPRIGHT", -10, -4)
    page.share = W:Button(t, L["Share data"], 120, function() RM.Collector:ShowShare() end)
    page.share:SetPoint("RIGHT", page.unmute, "LEFT", -6, 0)
    -- Profession Copilot on or off (button and panel in the profession window)
    page.copilotCheck = add(W:Check(t, L["Profession Copilot"], function() return RM.settings.copilotEnabled ~= false end,
        function(v) RM.settings.copilotEnabled = v end))
    page.copilotCheck:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -((page.copilotCheck.text:GetStringWidth() or 100) + 16), 8)
    page.copilotCheck:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:AddLine(L["Profession Copilot"], 1, 0.82, 0)
        GameTooltip:AddLine(L["TIP_COPILOT_OPTION"], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    page.copilotCheck:HookScript("OnLeave", function() GameTooltip:Hide() end)
    page.twinkInfo = W:Text(t, "GameFontDisableSmall")
    page.twinkInfo:SetPoint("LEFT", page.twinkHeader, "RIGHT", 10, 0)
    -- as many rows as fit above the family bar; more characters scroll with the mouse wheel
    page.twinkRows = {}
    page.twinkOffset = 0
    page.twinkPanel = t
    t:EnableMouseWheel(true)
    t:SetScript("OnMouseWheel", function(_, delta)
        page.twinkOffset = math.max(0, (page.twinkOffset or 0) - delta)
        S:RefreshTwinks(page)
    end)
    t:SetScript("OnSizeChanged", function() if page:IsVisible() then S:RefreshTwinks(page) end end)
end

local ROW_H = 22
local function twinkRow(page, r)
    local row = page.twinkRows[r]
    if row then return row end
    row = CreateFrame("Frame", nil, page.twinkPanel)
    row:SetSize(900, ROW_H)
    row:SetPoint("TOPLEFT", 6, -28 - (r - 1) * ROW_H)
    row:EnableMouse(true)
    row.check = W:CheckBox(row, 16)
    row.check:SetPoint("LEFT")
    row.name = W:Text(row, "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", 28, 0)
    row.name:SetWidth(150)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.level = W:Text(row, "GameFontHighlightSmall")
    row.level:SetPoint("LEFT", 180, 0)
    row.profs = W:Text(row, "GameFontHighlightSmall")
    row.profs:SetPoint("LEFT", 220, 0)
    row.profs:SetWidth(560)
    row.profs:SetJustifyH("LEFT")
    row.profs:SetWordWrap(false)
    row.seen = W:Text(row, "GameFontDisableSmall")
    row.seen:SetPoint("LEFT", 790, 0)
    -- all professions in the tooltip (the line may be cut off with many professions)
    row:SetScript("OnEnter", function(self)
        if not self.list then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:AddLine(self.who or "", 1, 0.82, 0)
        for _, line in ipairs(self.list) do GameTooltip:AddLine(line, 1, 1, 1) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    page.twinkRows[r] = row
    return row
end

function S:RefreshTwinks(page)
    -- current character first, then twinks
    local names = { RM.playerName }
    for _, n in ipairs(RM.Prof:Twinks()) do table.insert(names, n) end
    page.twinkHeader:SetText(string.format(L["Twinks - %s - %d characters - tick = counts for BoE recipes"],
        (RM.faction == "Horde" and FACTION_HORDE) or FACTION_ALLIANCE or RM.faction, #names))
    local h = page.twinkPanel:GetHeight() or 0
    local fit = math.max(3, math.floor((h - 28 - 30) / ROW_H))
    local maxOff = math.max(0, #names - fit)
    page.twinkOffset = math.min(page.twinkOffset or 0, maxOff)
    page.twinkInfo:SetText(maxOff > 0 and string.format(L["%d-%d of %d, scroll with the mouse wheel"],
        page.twinkOffset + 1, page.twinkOffset + fit, #names) or "")
    for r = 1, math.max(fit, #page.twinkRows) do
        local row = twinkRow(page, r)
        local name = r <= fit and names[r + page.twinkOffset]
        local c = name and RM.realm.chars[name]
        if c then
            row:Show()
            local cc = c.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.class]
            local shown = cc and cc:WrapTextInColorCode(name) or name
            row.name:SetText(shown .. (name == RM.playerName and (" |cff9a9488(" .. L["current"] .. ")|r") or ""))
            row.level:SetText(c.level or "")
            local parts = {}
            for skill, rank in pairs(c.profs or {}) do table.insert(parts, RM.Data:ProfessionName(skill) .. " " .. rank) end
            table.sort(parts)
            row.profs:SetText(#parts > 0 and table.concat(parts, "  -  ") or ("|cff9a9488" .. L["Professions not scanned yet - open the profession window once"] .. "|r"))
            row.who, row.list = shown, (#parts > 0) and parts or nil
            row.seen:SetText(RM.UI.Age(c.seen))
            row.check:SetChecked(c.twink ~= false)
            row.check:SetScript("OnClick", function(self) c.twink = self:GetChecked() and true or false RM:Fire("SETTINGS_CHANGED") end)
            row.check:SetShown(name ~= RM.playerName)
        else
            row:Hide()
        end
    end
end

function S:Refresh(page)
    for _, c in ipairs(page.controls) do if c.Refresh then c:Refresh() end end
    page.warnLabel:SetText(L["Warning distance"] .. " (" .. RM:UnitLabel() .. ")")
    local f = RM.char.focus
    page.focusText:SetText((f and next(f)) and L["Focus active: exact display with full status."]
        or L["No focus: own professions automatically, plus pre-buy and hot recipes."])
    local any = RM.Prices:AnyAddon()
    page.srcHint:SetText(any and string.format(L["RecipeScan is locked because %s shares its prices."], L["SRC_" .. any])
        or L["No AH addon with shared prices found: RecipeScan can be used (button in the auction house)."])

    page.family:Refresh()

    S:RefreshTwinks(page)
end
