-- RecipeManager - transactions: every recipe bought at a vendor, followed until it is done.
-- A purchase is one transaction per piece. It stays open while one of your characters holds the
-- recipe (also after mailing it to another of your characters, e.g. a bank or AH character) and
-- is done when the recipe
--   sells on the Auction House (amount = sale price minus the AH cut, from the mail invoice),
--   is learned by one of your characters,
--   is traded to another player (amount = the gold received in the trade), or
--   is mailed to another player (amount = the cash on delivery, if any).
-- Copyright (C) 2026 psappz - GPL-3.0-or-later
local _, ns = ...
local RM = ns.RM
local L = ns.L

local T = {}
RM.Tx = T

local function store()
    RM.realm.tx = RM.realm.tx or { list = {}, seen = {}, nextId = 1 }
    return RM.realm.tx
end
function T:List() return store().list end

local function me() return RM.playerName or RM:FullName() end
local function itemName(id) return (RM.UI and RM.UI.ItemName and (RM.UI.ItemName(id))) or C_Item.GetItemNameByID(id) end
local function itemFromLink(link) return link and tonumber(link:match("item:(%d+)")) end
local function isRecipe(id)
    if not id then return false end
    if RM.Data.recipes and RM.Data.recipes[id] then return true end
    local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(id)
    return classID == 9
end

local function step(tx, kind, a, b)
    tx.log = tx.log or {}
    table.insert(tx.log, { time(), kind, a, b })
end

local function finish(tx, outcome, amount, to)
    tx.state, tx.outcome, tx.amount, tx.to, tx.tDone = "done", outcome, amount, to, time()
    RM:Fire("TX_CHANGED")
end

-- oldest transaction of an item in one of the given states, preferably held by this character
local function pick(id, states)
    local best, any
    for _, tx in ipairs(store().list) do
        if tx.item == id and states[tx.state] then
            if tx.holder == me() then
                if not best then best = tx end
            elseif not any then
                any = tx
            end
        end
    end
    return best or any
end
local OPEN = { open = true }
local LISTED = { listed = true }
local HELD = { open = true, listed = true }

-- One of my characters? Mail and trade names may be "First", "First Surname", "First-Surname" or
-- carry a realm. Returns the stored character key or nil.
function T:OwnChar(name)
    if not name or name == "" then return nil end
    local n = name:gsub("%-", " "):gsub("^%s+", ""):gsub("%s+$", "")
    local first, second = n:match("^(%S+)%s*(%S*)")
    local hit
    for key in pairs(RM.realm.chars or {}) do
        if key == n then return key end
        local kf, ks = key:match("^(%S+)%s*(%S*)")
        if kf and first and kf:lower() == first:lower() then
            if second ~= "" and ks ~= "" then
                if ks:lower() == second:lower() then return key end
            elseif not hit then
                hit = key
            end
        end
    end
    return hit
end

---------------------------------------------------------------------------
-- Purchase: the merchant code reports the buy, the bags confirm how many arrived
---------------------------------------------------------------------------
local pending = {}

function T:NoteBuy(id, qty, price, npc, vendorName)
    if not isRecipe(id) then return end
    local p = pending[id]
    -- a new burst of purchases starts from what the bags hold now
    if p and GetTime() - p.t > 3 then p = nil end
    if not p then
        p = { before = GetItemCount(id) }
        pending[id] = p
    end
    p.price, p.npc, p.vendor, p.t = price, npc, vendorName, GetTime()
end

-- Not every purchase passes BuyMerchantItem: a recipe dragged from the merchant into the bags is bought
-- by the game without it, and an addon that kept its own copy of the function bypasses the hook too.
-- So while a merchant window is open, its recipes are counted and the bags show what arrived.
local shelf -- [itemID] = { count, price, vendor, npc } of the open merchant's recipes; nil when closed

local function merchantPrice(i)
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local t = C_MerchantFrame.GetItemInfo(i)
        if t then return t.price, t.stackCount end
    end
    if GetMerchantItemInfo then
        local _, _, price, quantity = GetMerchantItemInfo(i)
        return price, quantity
    end
end

local function scanShelf()
    if not (GetMerchantNumItems and GetMerchantItemLink) then return end
    shelf = shelf or {}
    local M = RM.Merchant
    local npc, vendor = M and M.lastNpc, M and M.lastNpcName
    if not vendor and UnitName then vendor = UnitName("npc") end
    for i = 1, GetMerchantNumItems() or 0 do
        local id = itemFromLink(GetMerchantItemLink(i))
        if id and isRecipe(id) then
            local price, stack = merchantPrice(i)
            if price and stack and stack > 1 then price = math.floor(price / stack) end
            local e = shelf[id]
            if not e then
                -- counted once, when first seen at this visit; later scans only refresh the price
                shelf[id] = { count = GetItemCount(id), price = price, vendor = vendor, npc = npc }
            else
                e.price, e.vendor, e.npc = price or e.price, vendor or e.vendor, npc or e.npc
            end
        end
    end
end

local function addBought(id, n, price, npc, vendor)
    local s = store()
    for _ = 1, n do
        local tx = { id = s.nextId, item = id, t = time(), buyer = me(), holder = me(), price = price,
            npc = npc, vendor = vendor, state = "open" }
        s.nextId = s.nextId + 1
        step(tx, "bought", vendor, price)
        table.insert(s.list, tx)
    end
end

local function buybackTab()
    return MerchantFrame and MerchantFrame.selectedTab == 2
end

local function confirmBuys()
    local changed = false
    for id, p in pairs(pending) do
        local now = GetItemCount(id)
        local delta = now - p.before
        if delta > 0 then
            addBought(id, delta, p.price, p.npc, p.vendor)
            p.before = now
            changed = true
        elseif delta < 0 then
            p.before = now   -- something left the bags (mailed, sold): count new arrivals from here
        end
        -- the merchant count follows, so the same arrival is not counted a second time below
        if shelf and shelf[id] then shelf[id].count = now end
        if GetTime() - p.t > 10 then pending[id] = nil end
    end
    if shelf then
        local buyback = buybackTab()
        for id, e in pairs(shelf) do
            local now = GetItemCount(id)
            if now > e.count and not buyback then
                addBought(id, now - e.count, e.price, e.npc, e.vendor)
                changed = true
            end
            e.count = now   -- sold to the vendor, bought back or bought: count new arrivals from here
        end
    end
    if changed then RM:Fire("TX_CHANGED") end
end
RM:On("BAG_UPDATE_DELAYED", confirmBuys)
RM:On("MERCHANT_SHOW", function() shelf = nil pcall(scanShelf) end)
RM:On("MERCHANT_UPDATE", function() if shelf then pcall(scanShelf) end end)
RM:On("MERCHANT_CLOSED", function()
    C_Timer.After(1, function() confirmBuys() shelf = nil wipe(pending) end)
end)

---------------------------------------------------------------------------
-- Mail: to one of my characters = new holder; to another player = done (cash on delivery)
---------------------------------------------------------------------------
local outgoing
local function noteMail(recipient)
    local items = {}
    for i = 1, (ATTACHMENTS_MAX_SEND or 12) do
        local link = GetSendMailItemLink and GetSendMailItemLink(i)
        local id = itemFromLink(link)
        if id then
            local count = select(4, GetSendMailItem(i)) or 1
            items[id] = (items[id] or 0) + count
        end
    end
    if not next(items) then outgoing = nil return end
    outgoing = { to = recipient, items = items, cod = GetSendMailCOD and GetSendMailCOD() or 0 }
end
if type(SendMail) == "function" then hooksecurefunc("SendMail", function(recipient) pcall(noteMail, recipient) end) end

RM:On("MAIL_SEND_SUCCESS", function()
    local m = outgoing
    outgoing = nil
    if not m then return end
    local own = T:OwnChar(m.to)
    -- pieces of recipes with an open transaction; the cash on delivery is shared between them
    local txs = {}
    for id, count in pairs(m.items) do
        for _ = 1, count do
            local tx = pick(id, HELD)
            if not tx then break end
            if own then
                tx.holder, tx.state = own, "open"
                step(tx, "mailed", own)
            else
                tx.state = "moving"   -- not picked again in this loop
                table.insert(txs, tx)
            end
        end
    end
    local share = #txs > 0 and math.floor((m.cod or 0) / #txs) or 0
    for _, tx in ipairs(txs) do
        step(tx, "sent", m.to, share)
        finish(tx, "sent", share, m.to)
    end
    RM:Fire("TX_CHANGED")
end)
RM:On("MAIL_FAILED", function() outgoing = nil end)

---------------------------------------------------------------------------
-- Trade: what I give, and the gold the other player puts in
---------------------------------------------------------------------------
local trade
local function snapshotTrade()
    local items = {}
    for i = 1, (MAX_TRADABLE_ITEMS or 6) do
        local id = itemFromLink(GetTradePlayerItemLink(i))
        if id then
            local _, _, count = GetTradePlayerItemInfo(i)
            items[id] = (items[id] or 0) + (count or 1)
        end
    end
    local first, second = UnitName("npc")
    local who = first and ((type(second) == "string" and second ~= "") and (first .. " " .. second) or first)
    if (not who or who == "") and TradeFrameRecipientNameText then who = TradeFrameRecipientNameText:GetText() end
    trade = { who = who, items = items, money = GetTargetTradeMoney and GetTargetTradeMoney() or 0 }
end
for _, e in ipairs({ "TRADE_SHOW", "TRADE_PLAYER_ITEM_CHANGED", "TRADE_TARGET_ITEM_CHANGED", "TRADE_MONEY_CHANGED", "TRADE_ACCEPT_UPDATE" }) do
    RM:On(e, function() pcall(snapshotTrade) end)
end

local function tradeDone()
    local tr = trade
    trade = nil
    if not tr then return end
    local own = T:OwnChar(tr.who)
    local txs = {}
    for id, count in pairs(tr.items) do
        for _ = 1, count do
            local tx = pick(id, HELD)
            if not tx then break end
            if own then
                tx.holder, tx.state = own, "open"
                step(tx, "mailed", own)
            else
                tx.state = "moving"
                table.insert(txs, tx)
            end
        end
    end
    local share = #txs > 0 and math.floor((tr.money or 0) / #txs) or 0
    for _, tx in ipairs(txs) do
        step(tx, "traded", tr.who, share)
        finish(tx, "traded", share, tr.who)
    end
    RM:Fire("TX_CHANGED")
end
RM:On("UI_INFO_MESSAGE", function(...)
    local args = { ... }
    for i = select("#", ...), 1, -1 do
        if args[i] == ERR_TRADE_COMPLETE then tradeDone() return end
    end
end)
RM:On("TRADE_CLOSED", function() C_Timer.After(2, function() trade = nil end) end)

---------------------------------------------------------------------------
-- Auction House: listed, sold (system message and the mail invoice with the real amount)
---------------------------------------------------------------------------
local function listed(id, count, buyout)
    for _ = 1, count or 1 do
        local tx = pick(id, OPEN)
        if not tx then break end
        tx.state, tx.listPrice = "listed", buyout
        step(tx, "listed", me(), buyout)
    end
    RM:Fire("TX_CHANGED")
end

if C_AuctionHouse and type(C_AuctionHouse.PostItem) == "function" then
    hooksecurefunc(C_AuctionHouse, "PostItem", function(location, _, quantity, _, buyout)
        pcall(function()
            local id = C_Item.GetItemID(location)
            if isRecipe(id) then listed(id, quantity or 1, buyout) end
        end)
    end)
end
if type(PostAuction) == "function" then
    hooksecurefunc("PostAuction", function(_, buyout, _, stackSize, numStacks)
        pcall(function()
            local info = { GetAuctionSellItemInfo() }
            local id = info[10]
            if not id then
                -- older clients: find the recipe by name among the open transactions
                for _, tx in ipairs(store().list) do
                    if tx.state == "open" and itemName(tx.item) == info[1] then id = tx.item break end
                end
            end
            local n = (stackSize or 1) * (numStacks or 1)
            if isRecipe(id) then listed(id, n, buyout and stackSize and stackSize > 0 and math.floor(buyout / stackSize) or buyout) end
        end)
    end)
end

local function byName(name, states)
    if not name then return nil end
    local ids = {}
    for _, tx in ipairs(store().list) do
        if states[tx.state] and itemName(tx.item) == name then ids[tx.item] = true end
    end
    for id in pairs(ids) do
        local tx = pick(id, states)
        if tx then return tx end
    end
end

local SOLD_PATTERN = ERR_AUCTION_SOLD_S and RM:FormatToPattern(ERR_AUCTION_SOLD_S)
local LEARN_PATTERN = ERR_LEARN_RECIPE_S and RM:FormatToPattern(ERR_LEARN_RECIPE_S)

local function soldNow(tx, amount, estimate)
    step(tx, "sold", nil, amount)
    tx.estimate = estimate or nil
    finish(tx, "sold", amount)
end

local checkLearned, checkLearnedSoon
RM:On("CHAT_MSG_SYSTEM", function(_, msg)
    if not msg then return end
    local name = SOLD_PATTERN and msg:match(SOLD_PATTERN)
    if name then
        local tx = byName(name, LISTED)
        if tx then soldNow(tx, tx.listPrice and RM.Prices:Net(tx.listPrice) or nil, true) end
        return
    end
    if LEARN_PATTERN and msg:match(LEARN_PATTERN) then checkLearnedSoon(1) end
end)

-- The invoice in the mailbox has the real sale price and the AH cut.
local function readInvoices()
    local s = store()
    local n = GetInboxNumItems and GetInboxNumItems() or 0
    local now = time()
    local inScan = {}
    for i = 1, n do
        local kind, name, buyer, bid, _, _, consignment = GetInboxInvoiceInfo(i)
        if kind == "seller" and name and bid then
            -- One key per mail, not per content: two equal sales (same recipe, price, buyer) are two
            -- mails. A mail is told apart by when it expires (arrival + 30 days, in minutes; one
            -- minute either way counts as the same mail) and, within one minute, by its order.
            local daysLeft = select(7, GetInboxHeaderInfo(i))
            local exp = math.floor((now + (daysLeft or 0) * 86400) / 60)
            local base = name .. ":" .. bid .. ":" .. tostring(buyer) .. ":" .. tostring(consignment)
            inScan[base .. exp] = (inScan[base .. exp] or 0) + 1
            local nth = inScan[base .. exp]
            local sig = base .. ":" .. exp .. ":" .. nth
            local known = s.seen[base] -- key of 1.5.5 (content only), kept until it expires
                or s.seen[sig] or s.seen[base .. ":" .. (exp - 1) .. ":" .. nth] or s.seen[base .. ":" .. (exp + 1) .. ":" .. nth]
            if not known then
                local net = bid - (consignment or 0)
                local tx
                for _, t in ipairs(s.list) do
                    if t.state == "done" and t.outcome == "sold" and t.estimate and itemName(t.item) == name then tx = t break end
                end
                if tx then
                    tx.amount, tx.estimate = net, nil
                    if tx.log and tx.log[#tx.log] then tx.log[#tx.log][4] = net end
                    s.seen[sig] = now
                else
                    tx = byName(name, HELD)
                    if tx then soldNow(tx, net) s.seen[sig] = now end
                end
            end
        end
    end
    for sig, t in pairs(s.seen) do if now - t > 35 * 86400 then s.seen[sig] = nil end end
    RM:Fire("TX_CHANGED")
end
RM:On("MAIL_INBOX_UPDATE", function() pcall(readInvoices) end)

---------------------------------------------------------------------------
-- Learned: the recipe left this character's bags and bank and the character knows it now
---------------------------------------------------------------------------
checkLearned = function()
    if RM.Data.ClearKnown then RM.Data.ClearKnown() end
    local held = {}
    for _, tx in ipairs(store().list) do
        if tx.state == "open" and tx.holder == me() then
            held[tx.item] = (held[tx.item] or 0) + 1
        end
    end
    local changed = false
    for id, n in pairs(held) do
        local have = GetItemCount(id, true)
        if have < n and RM.Prof:Knows(id) then
            for _ = 1, n - have do
                local tx = pick(id, OPEN)
                if not tx then break end
                step(tx, "learned", me())
                finish(tx, "learned", nil, me())
                changed = true
            end
        end
    end
    if changed then RM:Fire("TX_CHANGED") end
end
local learnPending = false
checkLearnedSoon = function(delay)
    if learnPending then return end
    learnPending = true
    C_Timer.After(delay, function() learnPending = false checkLearned() end)
end
RM:On("SKILL_LINES_CHANGED", function() checkLearnedSoon(1) end)
RM:On("PLAYER_ENTERING_WORLD", function() checkLearnedSoon(5) end)

---------------------------------------------------------------------------
-- For the tab
---------------------------------------------------------------------------
function T:Delete(id)
    local list = store().list
    for i, tx in ipairs(list) do
        if tx.id == id then table.remove(list, i) break end
    end
    RM:Fire("TX_CHANGED")
end

-- open: count and money in them; sales (sold, traded, sent): cost, revenue, profit;
-- learned: count and cost (recipes for your own characters)
function T:Totals()
    local r = { open = 0, openSpent = 0, done = 0, spent = 0, revenue = 0, learned = 0, learnedSpent = 0 }
    for _, tx in ipairs(store().list) do
        if tx.state == "done" and tx.outcome == "learned" then
            r.learned = r.learned + 1
            r.learnedSpent = r.learnedSpent + (tx.price or 0)
        elseif tx.state == "done" then
            r.done = r.done + 1
            r.spent = r.spent + (tx.price or 0)
            r.revenue = r.revenue + (tx.amount or 0)
        else
            r.open = r.open + 1
            r.openSpent = r.openSpent + (tx.price or 0)
        end
    end
    r.profit = r.revenue - r.spent
    return r
end

T._test = { listed = listed, confirmBuys = confirmBuys, tradeDone = tradeDone, setTrade = function(t) trade = t end,
    setOutgoing = function(o) outgoing = o end, checkLearned = function() checkLearned() end, readInvoices = readInvoices }
