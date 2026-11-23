-- RecipeManager - tab Transactions: every recipe bought, where it is now and how it ended
-- Copyright (C) 2026 psappz - GPL-3.0-or-later
local _, ns = ...
local RM = ns.RM
local L = ns.L
local W = RM.W
local UI = RM.UI

local GREY = "|cff8a8270"
local GREEN, RED, GOLD = "|cff7ad07a", "|cffff6060", "|cffffd100"
local filter = "all"   -- all | open | done
local selectedId

local function money(c) return c and RM:Money(c) or "-" end

function UI.TxStatus(tx)
    if tx.state == "listed" then
        return GOLD .. string.format(L["in the AH (%s)"], tx.holder or "?") .. "|r"
    elseif tx.state ~= "done" then
        return string.format(L["held by %s"], tx.holder or "?")
    elseif tx.outcome == "sold" then
        return GREEN .. L["sold in the AH"] .. "|r" .. (tx.estimate and (" " .. GREY .. "(" .. L["estimated"] .. ")|r") or "")
    elseif tx.outcome == "learned" then
        return GREEN .. string.format(L["learned by %s"], tx.to or "?") .. "|r"
    elseif tx.outcome == "traded" then
        return GREEN .. string.format(L["traded to %s"], tx.to or "?") .. "|r"
    elseif tx.outcome == "sent" then
        return GREEN .. string.format((tx.amount or 0) > 0 and L["mailed to %s (COD)"] or L["mailed to %s"], tx.to or "?") .. "|r"
    end
    return "?"
end

local function stepText(e)
    local kind, a, b = e[2], e[3], e[4]
    if kind == "bought" then return string.format(L["bought from %s for %s"], a or "?", money(b))
    elseif kind == "mailed" then return string.format(L["passed to %s"], a or "?")
    elseif kind == "listed" then return string.format(L["listed in the AH by %s for %s"], a or "?", money(b))
    elseif kind == "sold" then return string.format(L["sold for %s (after AH cut)"], money(b))
    elseif kind == "learned" then return string.format(L["learned by %s"], a or "?")
    elseif kind == "traded" then return string.format(L["traded to %s for %s"], a or "?", money(b))
    elseif kind == "sent" then
        if (b or 0) > 0 then return string.format(L["mailed to %s, cash on delivery %s"], a or "?", money(b)) end
        return string.format(L["mailed to %s"], a or "?")
    end
    return kind
end

local function profitOf(tx)
    if tx.state ~= "done" or tx.outcome == "learned" or not tx.amount then return nil end
    return tx.amount - (tx.price or 0)
end

StaticPopupDialogs["RECIPEMANAGER_TX_DELETE"] = {
    text = "%s",
    button1 = YES, button2 = NO,
    OnAccept = function(_, data) if data then RM.Tx:Delete(data) end end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

function UI:BuildTxPage(page)
    page.filter = W:Cycle(page, 150, function()
        return { { "all", L["all transactions"] }, { "open", L["open"] }, { "done", L["finished"] } }
    end, function() return filter end, function(v) filter = v UI:Refresh() end)
    page.filter:SetPoint("TOPLEFT", page, "TOPLEFT", 8, -6)
    page.summary = W:Text(page, "GameFontHighlightSmall")
    page.summary:SetPoint("LEFT", page.filter, "RIGHT", 14, 0)
    page.summary:SetPoint("RIGHT", page, "RIGHT", -10, 0)
    page.summary:SetJustifyH("LEFT")

    page.table = W:Table(page, {
        { "date", L["Bought"], 84, nil }, { "name", L["Recipe"], 220, nil }, { "buyer", L["Buyer"], 118, nil },
        { "price", L["Paid"], 72, "RIGHT" }, { "status", L["Status"], 214, nil, L["TIP_TX_STATUS"] },
        { "amount", L["Received"], 74, "RIGHT" }, { "profit", L["Profit"], 74, "RIGHT" }, { "done", L["Finished"], 84, nil },
    }, 22, 13, function(item) selectedId = (selectedId ~= item.tx.id) and item.tx.id or nil UI:Refresh() end)
    page.table:SetPoint("TOPLEFT", page, "TOPLEFT", 4, -36)
    page.table:SetPoint("RIGHT", page, "RIGHT", -4, 0)

    local d = W:Panel(page, 0.04, 0.035, 0.02, 1)
    d:SetBackdropBorderColor(0.4, 0.33, 0.2, 1)
    d:SetPoint("TOPLEFT", page.table, "BOTTOMLEFT", 2, -4)
    d:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -6, 2)
    d.title = W:Text(d, "GameFontNormal")
    d.title:SetPoint("TOPLEFT", 10, -7)
    d.text = W:Text(d, "GameFontHighlightSmall")
    d.text:SetPoint("TOPLEFT", 10, -26)
    d.text:SetPoint("RIGHT", d, "RIGHT", -170, 0)
    d.text:SetJustifyH("LEFT")
    d.text:SetJustifyV("TOP")
    d.text:SetSpacing(2)
    d.delete = W:Button(d, L["Delete entry"], 120, function()
        if not selectedId then return end
        StaticPopup_Show("RECIPEMANAGER_TX_DELETE", L["Delete this transaction? This cannot be undone."], nil, selectedId)
    end)
    d.delete:SetPoint("TOPRIGHT", -8, -6)
    page.detail = d
end

function UI:RefreshTx(page)
    local list = {}
    for _, tx in ipairs(RM.Tx:List()) do
        local done = tx.state == "done"
        if filter == "all" or (filter == "open" and not done) or (filter == "done" and done) then table.insert(list, tx) end
    end
    table.sort(list, function(a, b) return (a.t or 0) > (b.t or 0) end)
    local data, sel = {}, nil
    for _, tx in ipairs(list) do
        local name, color = UI.ItemName(tx.item)
        local p = profitOf(tx)
        if tx.id == selectedId then sel = tx end
        table.insert(data, {
            date = date("%d.%m. %H:%M", tx.t),
            name = (color or "") .. name .. "|r",
            buyer = tx.buyer or "?",
            price = money(tx.price),
            status = UI.TxStatus(tx),
            amount = (tx.state == "done" and tx.outcome ~= "learned") and money(tx.amount) or "",
            profit = p and ((p >= 0 and GREEN or RED) .. RM:Money(p) .. "|r") or "",
            done = tx.tDone and date("%d.%m. %H:%M", tx.tDone) or "",
            sortValues = { date = tx.t, price = tx.price or 0, amount = tx.amount or -1, profit = p or -1e12, done = tx.tDone or 0 },
            tx = tx, itemID = tx.item, selected = tx.id == selectedId,
        })
    end
    if not sel then selectedId = nil end
    page.table:SetData(data)
    page.filter:Refresh()

    local s = RM.Tx:Totals()
    page.summary:SetText(string.format(L["Open: %d (%s)"], s.open, money(s.openSpent)) .. GREY .. "   |   |r"
        .. string.format(L["Sold or passed on: %d - paid %s, received %s, profit %s"], s.done, money(s.spent), money(s.revenue),
            ((s.profit >= 0) and GREEN or RED) .. RM:Money(s.profit) .. "|r")
        .. GREY .. "   |   |r" .. string.format(L["Learned: %d (%s)"], s.learned, money(s.learnedSpent)))

    local d = page.detail
    if not sel then
        d.title:SetText(GREY .. (#data > 0 and L["Click a transaction for its history."] or L["NO_TX"]) .. "|r")
        d.text:SetText("")
        d.delete:Hide()
        return
    end
    local name, color = UI.ItemName(sel.item)
    d.title:SetText((color or "") .. name .. "|r  " .. UI.TxStatus(sel))
    local lines = {}
    for _, e in ipairs(sel.log or {}) do
        table.insert(lines, GREY .. date("%d.%m. %H:%M", e[1]) .. "|r  " .. stepText(e))
    end
    local p = profitOf(sel)
    if p then table.insert(lines, L["Profit"] .. ": " .. ((p >= 0) and GREEN or RED) .. RM:Money(p) .. "|r") end
    d.text:SetText(table.concat(lines, "\n"))
    d.delete:Show()
end

RM:Listen("TX_CHANGED", function() UI:RefreshSoon() end)
