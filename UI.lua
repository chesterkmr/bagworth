-- Everything the player sees or types: the window and the /baggregate command.
-- Shows totals from Summary.lua. Does not read bags or calculate prices.

local addonName = ...

-- The saved choice does not exist before ADDON_LOADED.
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(_, _, loadedAddonName)
  if loadedAddonName ~= addonName then return end
  BaggregateDB = BaggregateDB or {}
  -- [quality] = true for each quality that is switched off. Empty means all are on.
  BaggregateDB.hiddenQualities = BaggregateDB.hiddenQualities or {}
end)

SLASH_BAGGREGATE1 = "/baggregate"
SlashCmdList.BAGGREGATE = function()
  print("Baggregate is loaded.")
end
