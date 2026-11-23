local RM = ns.RM
local T = RM.Tx
local function fire(ev, ...) for _, fn in ipairs(RM.eventHandlers[ev] or {}) do fn(ev, ...) end end
RM.Print = function() end
RM.realm = { observations = {}, vendors = {}, chars = { ["Monaco Stenz"] = {}, ["Monaco Bank"] = {} } }
RM.db = RM.db or {} RM.settings = RM.settings or {}
RM.UI.ItemName = function(id) return "Muster " .. id, "|cffffffff" end
RM.Data.recipes = { [15758] = {}, [15759] = {} }
RM.playerName = "Monaco Stenz"
local bags = { [15758] = 0, [15759] = 0 }
GetItemCount = function(id) return bags[id] or 0 end
local now = 1000
time = function() return now end
-- buy 2, the bags confirm
T:NoteBuy(15758, 2, 40000, 12959, "Nergal")
bags[15758] = 2
fire("BAG_UPDATE_DELAYED")
local out = { "bought " .. #T:List() }
-- mail one to the bank character (first name only in the mail)
T._test.setOutgoing({ to = "Monaco-Bank", items = { [15758] = 1 }, cod = 0 })
fire("MAIL_SEND_SUCCESS")
bags[15758] = 1
fire("BAG_UPDATE_DELAYED")
table.insert(out, "holder1 " .. T:List()[1].holder)
-- bank character lists it and it sells; the invoice brings the real amount
RM.playerName = "Monaco Bank"
T._test.listed(15758, 1, 500000)
fire("CHAT_MSG_SYSTEM", "A buyer has been found for your auction of Muster 15758.")
table.insert(out, "sold est " .. tostring(T:List()[1].amount) .. " " .. tostring(T:List()[1].estimate))
GetInboxNumItems = function() return 1 end
GetInboxInvoiceInfo = function() return "seller", "Muster 15758", "Buyer", 480000, 480000, 0, 24000 end
fire("MAIL_INBOX_UPDATE")
fire("MAIL_INBOX_UPDATE")
table.insert(out, "sold " .. tostring(T:List()[1].amount) .. " " .. tostring(T:List()[1].estimate))
-- main trades the second one to another player for 30g
RM.playerName = "Monaco Stenz"
T._test.setTrade({ who = "Jd Icelance", items = { [15758] = 1 }, money = 300000 })
fire("UI_INFO_MESSAGE", 0, "Trade complete.")
bags[15758] = 0
table.insert(out, "traded " .. T:List()[2].outcome .. " " .. T:List()[2].amount .. " " .. T:List()[2].to)
-- buy another and learn it
T:NoteBuy(15759, 1, 20000, 12959, "Nergal")
bags[15759] = 1
fire("BAG_UPDATE_DELAYED")
bags[15759] = 0
RM.Prof.Knows = function(_, id) return id == 15759 end
T._test.checkLearned()
table.insert(out, "learned " .. tostring(T:List()[3].outcome) .. " " .. tostring(T:List()[3].to))
-- mail with cash on delivery to another player
fire("BAG_UPDATE_DELAYED")
T:NoteBuy(15758, 1, 40000, 12959, "Nergal")
bags[15758] = 1
fire("BAG_UPDATE_DELAYED")
T._test.setOutgoing({ to = "Fremder", items = { [15758] = 1 }, cod = 150000 })
fire("MAIL_SEND_SUCCESS")
table.insert(out, "sent " .. T:List()[4].outcome .. " " .. T:List()[4].amount)
-- the tab
local page = newmock("page")
RM.UI:BuildTxPage(page)
RM.UI:RefreshTx(page)
local strip = function(t) return ((t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
table.insert(out, "SUMMARY " .. strip(page.summary:GetText()))
local rows = {}
for _, it in ipairs(page.table.data) do table.insert(rows, strip(it.name) .. ": " .. strip(it.status) .. " / " .. strip(it.profit)) end
table.insert(out, "ROWS " .. table.concat(rows, " | "))
return table.concat(out, "\n")
