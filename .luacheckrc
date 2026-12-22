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
  "BankFrame",
  "C_Container",
  "C_Item",
  "C_Timer",
  "ColorManager",
  "ContainerFrameCombinedBags",
  "COPPER_PER_GOLD",
  "COPPER_PER_SILVER",
  "CreateFrame",
  "CVarCallbackRegistry",
  "DISABLED_FONT_COLOR",
  "DropdownButtonMixin",
  "Enum",
  "EventRegistry",
  "FILTER",
  "GameTooltip",
  "GameTooltip_AddNormalLine",
  "GameTooltip_SetTitle",
  "GetMoneyString",
  "HIGHLIGHT_FONT_COLOR",
  "hooksecurefunc",
  "NORMAL_FONT_COLOR",
  "NUM_CONTAINER_FRAMES",
  "NUM_TOTAL_EQUIPPED_BAG_SLOTS",
  "RETRIEVING_ITEM_INFO",
  "SELL_PRICE",
  "TextSizeManager",
  "UIParent",
  "UISpecialFrames",
}
