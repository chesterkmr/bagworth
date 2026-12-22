std = "lua51"

-- When luacheck reports an undefined WoW global, check that it exists on Forever, then add it.
-- Names the addon only reads go in a read_globals list; names it sets, or sets fields on, go here.
globals = {
  "BaggregateDB",
  "SLASH_BAGGREGATE1",
  "SlashCmdList",
}
read_globals = {
  "C_Container",
  "C_Item",
  "C_Timer",
  "CreateFrame",
  "Enum",
  "NUM_TOTAL_EQUIPPED_BAG_SLOTS",
}
