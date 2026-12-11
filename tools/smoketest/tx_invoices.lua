-- Phase 2, P5: one invoice per mail. Two equal sales are both booked; the same mail read again books
-- nothing. Fails on 1.5.5 (second sale blocked for 35 days).
local RM = ns.RM
local T = RM.Tx
local function fire(ev, ...) for _, fn in ipairs(RM.eventHandlers[ev] or {}) do fn(ev, ...) end end
RM.Print = function() end
RM.realm = { observations = {}, vendors = {}, chars = { ["Monaco Bank"] = {} } }
RM.db = RM.db or {} RM.settings = RM.settings or {}
RM.UI.ItemName = function(id) return "Muster " .. id, "|cffffffff" end
RM.Data.recipes = { [15758] = {} }
RM.playerName = "Monaco Bank"
local bags = { [15758] = 0 }
GetItemCount = function(id) return bags[id] or 0 end
local now = 1000 time = function() return now end
T:NoteBuy(15758, 2, 40000, 12959, "Nergal") bags[15758] = 2 fire("BAG_UPDATE_DELAYED")
local mails = {}
GetInboxNumItems = function() return #mails end
GetInboxInvoiceInfo = function(i) return "seller", "Muster 15758", "Buyer", 480000, 480000, 0, 24000 end
GetInboxHeaderInfo = function(i) return nil, nil, "AH", "Sold", 0, 0, mails[i] end
local function sold() local n = 0 for _, t in ipairs(T:List()) do if t.outcome == "sold" then n = n + 1 end end return n end
mails = { 30 } fire("MAIL_INBOX_UPDATE")
expect(sold() == 1, "first invoice: " .. sold() .. " sold")
now = now + 600 mails = { 30 - 600 / 86400 } fire("MAIL_INBOX_UPDATE")
expect(sold() == 1, "same mail read again: " .. sold() .. " sold")
now = now + 3600 mails = { 30 - 4200 / 86400, 30 } fire("MAIL_INBOX_UPDATE")
expect(sold() == 2, "second equal sale not booked: " .. sold() .. " sold")
return Done("tx invoices ok")
