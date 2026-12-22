std = "lua51"

-- When luacheck reports an undefined WoW global, check that it exists on Forever, then add it.
-- Names the addon only reads go in a read_globals list; names it sets, or sets fields on, go here.
globals = {
  "BaggregateDB",
  "SLASH_BAGGREGATE1",
  "SlashCmdList",
}
read_globals = {
  "AnchorUtil",
  "C_Container",
  "C_Item",
  "C_Timer",
  "ColorManager",
  "COPPER_PER_GOLD",
  "COPPER_PER_SILVER",
  "CreateFrame",
  "CVarCallbackRegistry",
  "DISABLED_FONT_COLOR",
  "DropdownButtonMixin",
  "Enum",
  "EventRegistry",
  "FILTER",
  "GetMoneyString",
  "HIGHLIGHT_FONT_COLOR",
  "NORMAL_FONT_COLOR",
  "NUM_TOTAL_EQUIPPED_BAG_SLOTS",
  "RETRIEVING_ITEM_INFO",
  "SELL_PRICE",
  "TextSizeManager",
  "UIParent",
  "UISpecialFrames",
}
