-- 1.5.6: reminder a few minutes before a watched, sold-out Limited Supply recipe is expected back.
local RM = ns.RM
local M = RM.Merchant
local said = {}
RaidNotice_AddMessage = function(_, t) said[#said + 1] = t end ChatTypeInfo = { RAID_WARNING = {} }
RM.Print = function() end
RM.UI.ItemName = function(id) return "Muster " .. id end
RM.settings = { restockReminder = true, muted = {}, sound = false }
RM.db = { watch = { [15758] = true } }
RM.Data.vendors = { [12959] = { name = "Nergal", points = { { 1449, 0.4, 0.5 } } } }
RM.Data.VendorAllowed = function() return true end
RM.Data.recipes = { [15758] = { skillLine = 165, limited = { [12959] = { 1, 7200 } } } }
RM.Rules.Status = function() return { known = false, bind = "BoE" } end
local pointed
RM.Arrow = { Target = function() return nil end, Point = function(_, npc) pointed = npc end }
local now = 100000 time = function() return now end
RM.realm = { observations = { [12959] = { [15758] = { limited = true, avail = 0, soldOutSince = now - 100, boughtAt = now - 100 },
  [15759] = { limited = true, avail = 0, soldOutSince = now - 100, boughtAt = now - 100 } } }, chars = {} }
local combat = false InCombatLockdown = function() return combat end
M:RestockReminders()
expect(#said == 0, "reminded two hours early")
now = now + 7100 - 400                     -- 6:40 before the restock: still nothing
M:RestockReminders()
expect(#said == 0, "reminded before the lead time")
now = now + 200 combat = true M:RestockReminders()
expect(#said == 0, "reminded in combat")
combat = false M:RestockReminders()
expect(#said == 1 and said[1]:find("Nergal", 1, true), "no reminder within the lead time (" .. #said .. ")")
expect(pointed == 12959, "arrow not pointed at the vendor")
M:RestockReminders()
expect(#said == 1, "reminded twice for the same restock")
-- 15759 is not watched: never reminded
for _, t in ipairs(said) do expect(not t:find("15759", 1, true), "unwatched recipe reminded") end
RM.settings.restockReminder = false now = now + 7200 RM.realm.observations[12959][15758].boughtAt = now - 7000
M:RestockReminders()
expect(#said == 1, "reminded with the option off")
return Done("restock reminder ok")
