-- Skill-up levels: the Forever client's own table wins over the Classic data, and agrees with every
-- colour players saw in their Forever clients (community data).
local RM = ns.RM
local CP = RM.Copilot
local F = ns.ForeverLevels
expect(F and F.spells and next(F.spells), "ForeverLevels not loaded")
-- Fine Leather Boots (2158): Forever yellow 95 / grey 125
local lv = CP:Levels(2158, 2307)
expect(lv and lv[2] == 95 and lv[4] == 125 and lv.forever, "Forever levels not used: " .. tostring(lv and lv[2]))
-- learn level left open by the client: taken from Classic where the colours agree
local b = CP:Levels(2149, 2302)
expect(b and b[1] == 1 and not b.est, "Handstitched Leather Boots learn level")
-- every community observation matches
local C = ns.Community.skillObs
local n, bad = 0, {}
for spell, obs in pairs(C) do
  local e = F.spells[spell]
  for i = 1, #obs, 2 do
    n = n + 1
    local r, c = obs[i], obs[i + 1]
    if not e then bad[#bad + 1] = spell .. " missing"
    else
      local col = r >= e[5] and 4 or r >= e[4] and 3 or r >= e[3] and 2 or 1
      if col ~= c then bad[#bad + 1] = spell .. "@" .. r end
    end
  end
end
expect(#bad == 0, #bad .. " of " .. n .. " observations disagree: " .. table.concat(bad, ", "))
return Done("forever levels ok: " .. n .. " observations agree")
