local RM = ns.RM
local S = RM.Settings
RM.playerName = "Monaco Bank" RM.faction = "Horde" FACTION_HORDE = "Horde"
RM.realm = RM.realm or {} RM.realm.chars = {}
local names = { "Monaco Bank", "Ali Mentari", "Donk Mcallister", "Gata Sangria", "Jd Icelance", "Monaco Stenz", "Neocortex Bank", "Zed Eins", "Zed Zwei" }
for i, n in ipairs(names) do RM.realm.chars[n] = { level = 10 + i, profs = (n == "Monaco Stenz") and { [185] = 285, [202] = 233, [129] = 55, [356] = 330, [197] = 242 } or {}, seen = 900 } end
RM.Prof.Twinks = function() local t = {} for i = 2, #names do t[#t + 1] = names[i] end return t end
RM.UI.Age = function() return "1 d" end
local page = newmock("page")
local t = newmock("panel") t.GetHeight = function() return 200 end
page.twinkPanel, page.twinkHeader, page.twinkInfo, page.twinkRows, page.twinkOffset = t, newmock("h"), newmock("i"), {}, 0
local out = {}
local function snap()
  local shown = {}
  for _, r in ipairs(page.twinkRows) do if r.name:GetText() and r.shownFlag ~= false then end end
  for r = 1, #page.twinkRows do local row = page.twinkRows[r] if row._hidden ~= true then table.insert(shown, (row.name:GetText() or ""):gsub(" |c.*", "")) end end
  return page.twinkInfo:GetText() .. " :: " .. table.concat(shown, ", ")
end
S:RefreshTwinks(page)
table.insert(out, "rows=" .. #page.twinkRows .. " " .. page.twinkInfo:GetText())
page.twinkOffset = 10
S:RefreshTwinks(page)
table.insert(out, page.twinkInfo:GetText() .. " first=" .. (page.twinkRows[1].name:GetText() or ""))
return table.concat(out, "\n")
