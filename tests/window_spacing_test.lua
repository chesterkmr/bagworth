-- Run from the repo root: luajit tests/window_spacing_test.lua
-- Keeps what the owner asked for on 2026-12-27: nothing collides in our windows. Loads the files of Baggregate.toc,
-- except Bags.lua, brings both trackers, both histories and the list of loot into many states with the functions of the
-- addon, takes the edges of everything that the player sees there, and compares each two parts with the least distance
-- between them.
-- All numbers are written out here from the build-sheet.md of the change extend-gold-tracker, "Least distances", and
-- from "Measured" in that of space-price-row. Never take one of them from the addon: a wrong number there has to be
-- found here. Each pair that is too near is named once, with its worst case, and the test stops at the end.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict
local toc = standIns.readToc()

local TOLERANCE = 0.05
local MIDDLE_TOLERANCE = 0.5 -- of the time, because its box is rounded up

-- The least distances. By the kinds of two parts, wherever they stand:
local NEAR = {
  ["number play"] = 8, ["play time"] = 12, ["paused time"] = 8,
  ["play secondWord"] = 8, ["play secondSum"] = 8, -- the line "Auction" is beside the button too
  ["main reset"] = 8, ["history reset"] = 16, ["history main"] = 16,
  ["icon icon"] = 4, ["listIcon listIcon"] = 4,
  ["X amount"] = 1.9, ["X bar"] = 2, ["X fact"] = 10,
  ["bar inBar"] = -math.huge, -- this word lies on the bar
}
-- by their kinds, if both stand in one line:
local BESIDE = {
  ["amount name"] = 16, ["amount zoneSign"] = 16, ["amount amount"] = 8, ["icon name"] = 8,
  -- In the list of loot: from the time to the icon, to the name, from name and count to the value, and between the
  -- columns "Vendor" and "Auction" with their heads
  ["listIcon lootTime"] = 10, ["listIcon listName"] = 6, ["listName value"] = 12, ["count value"] = 12,
  ["value value"] = 16, ["head head"] = 16,
  -- "3 new" above the list: from its arrow to its text, and to the first head as from a name to its value
  ["arrow newWord"] = 5, ["head newWord"] = 12,
}
-- the same, but times the Text Size: from the word "Auction" to its sum in the line below the number, and in the list
-- of loot from a name to its count
local BESIDE_TIMES_SIZE = { ["secondSum secondWord"] = 6, ["count listName"] = 4 }
local SCALES = { small = 0.8571, medium = 1, large = 1.1429, extraLarge = 1.4286, huge = 1.7143, gigantic = 2 }
-- and in two lines, one above the other:
local LINE_TO_LINE = 3
-- from a text or a sum to a picture that does not stand in its line: the sign of a dungeon with its dark rim, the
-- yellow one with its clear corners, and an arrow of the scroll bar
local TEXT_TO = { zoneSign = 1.8, yellowSign = 0.9, arrow = 5 }
-- Any other two parts must not touch, and nothing stands out over the end of the content.

-- What the player sees. A sum with letters of 15: how wide digits, blanks and coins are, a coin with the gap before and
-- behind it. The client tells 1.4 less for each coin and draws the middle of the sum 2 further right. The last coin
-- ends .85 before the end of the sum: 17.75 - 4.1 - 12.8.
local SUM_TEXT, DIGIT, BLANK, COIN, COIN_MARGIN = 15, 7.5, 4.1, 17.75, 0.85
local NOT_TOLD, SHIFT = 1.4, 2
local UNITS = { g = 7.5, s = 6.8, c = 6.8 }
local OTHER_IN_SUM = 0.9 -- of the letters below, because these three are that much narrower
-- Gold and white texts: how wide each letter is, in thousandths of the height, and 580 for all others. They are a tenth
-- wider than that, words in capitals 3 in a hundred.
local LETTERS = {
  [" "] = 278, ['"'] = 355, ["'"] = 191, ["("] = 333, [")"] = 333, [","] = 278, ["-"] = 333, ["."] = 278, [":"] = 278,
  ["/"] = 278,
  A = 667, B = 667, C = 722, D = 722, E = 667, F = 611, G = 778, H = 722, I = 278, J = 500, K = 667, L = 556, M = 833,
  N = 722, O = 778, P = 667, Q = 778, R = 722, S = 667, T = 611, U = 722, V = 667, W = 944, X = 667, Y = 667, Z = 611,
  c = 500, f = 278, i = 222, j = 222, k = 500, l = 222, m = 833, r = 333, s = 500, t = 278, v = 500, w = 722, x = 500,
  y = 500, z = 500,
}
local OTHER_LETTER = 580
-- How far they reach from the middle of their line, in parts of their height. Letters of a sum count as digits.
local TEXT_ABOVE, TEXT_BELOW, TAIL_BELOW, DIGIT_REACH, COIN_REACH = 0.29, 0.43, 0.63, 0.36, 0.4
local TAILS = {}
for letter in ("g j p q y д р у ф ц щ"):gmatch("%S+") do TAILS[letter] = true end

-- Pictures. The arrows of a scroll bar are 17 by 11 and stand on the middle of its bar, which is 8 wide. X and arrow of
-- a window are as large as their frame less 4 on each side, because the client itself lets a title reach that far in.
local ARROW_WIDTH, ARROW_HEIGHT, SCROLL_BAR_WIDTH, CORNER_MARGIN = 17, 11, 8, 4
local BAR_BOX_MARGIN = 7 -- above and below the bar of a tracker, which is 15 high in a box of 29
local BAR_ART = 2 -- how far the art of a bar in a history reaches beyond it

local LETTER = "[%z\1-\127\194-\244][\128-\191]*"
local BLANKS = { [" "] = true, [","] = true, ["."] = true, [":"] = true, ["-"] = true }

local words, sums = {}, {} -- what is known of a text by now
-- Both return { width, hasTail, coins }, the width with letters of 1.
local function measureWord(text)
  if not words[text] then
    local width, hasTail = 0, false
    for letter in text:gsub("|4(.-):.-;", "%1"):gmatch(LETTER) do
      width = width + (LETTERS[letter] or OTHER_LETTER)
      hasTail = hasTail or TAILS[letter] ~= nil
    end
    words[text] = { width = width / 1000 * (text:find("^%u+$") and 1.03 or 1.1), hasTail = hasTail, coins = 0 }
  end
  return words[text]
end
local function measureSum(text)
  if not sums[text] then
    local width = 0
    local rest, coins = text:gsub("|4(.-):.-;", "%1"):gsub("|T.-|t", "*")
    for letter in rest:gmatch(LETTER) do
      width = width + (letter == "*" and COIN or BLANKS[letter] and BLANK or letter:find("%d") and DIGIT
        or UNITS[letter] or (LETTERS[letter] or OTHER_LETTER) / 1000 * OTHER_IN_SUM * SUM_TEXT)
    end
    sums[text] = { width = width / SUM_TEXT, coins = coins }
  end
  return sums[text]
end

-- Of the game's fonts at the normal Text Size
local FONT_HEIGHTS = {
  NumberFontNormalLarge = 16, GameFontNormal = 12, GameFontHighlight = 12, GameFontHighlightOutline = 12,
  GameFontHighlightSmall = 10, GameFontDisable = 12, NumberFontNormalRight = 14,
}
local IS_SUM = { NumberFontNormalLarge = true, BaggregateFontNumber = true }

-- The words of the client from its dump, GlobalStrings/<language>.lua. zones: names that are as long as the longest of
-- the game: an open zone, a dungeon, and one behind which the sign of a dungeon stands. items: made up, a short name
-- and one that is too long for its place
local LANGUAGES = {
  { name = "English", separator = ",", units = { "g", "s", "c" },
    zones = { "Eastern Plaguelands", "The Temple of Atal'Hakkar", "Stranglethorn Vale" },
    items = { "Egg", "Pattern: Flowing Gloves of the Gray Eagle" },
    texts = {} }, -- those of the stand-ins
  { name = "German", separator = ".", units = { "G", "S", "K" },
    zones = { "Östliche Pestländer", "Der Tempel von Atal'Hakkar", "Schlingendorntal" },
    items = { "Ei", "Muster: Fließende Handschuhe des Königsadlers" },
    texts = {
      ITEM_UNSELLABLE = "Kein Verkaufspreis", SEARCH_LOADING_TEXT = "Lade...", BATTLE_PET_SOURCE_3 = "Händler",
      RESET = "Zurücksetzen", HISTORY = "Geschichte", ITEMS = "Gegenstände", TOTAL = "Gesamt",
      SELL_PRICE = "Verkaufspreis", RETRIEVING_ITEM_INFO = "Frage Gegenstandsinformationen ab",
      QUEUED_STATUS_SUSPENDED = "Pausiert", INCOMPLETE = "Unvollständig", UNKNOWN = "Unbekannt",
      COVENANT_MISSIONS_XP_TO_LEVEL = "Bis zur nächsten Stufe", TUTORIAL_TITLE26 = "Erholt",
      QUICKBUTTON_NAME_KILLS = "Todesstöße", OTHER = "Anderes", GUILD_RECRUITMENT_MAXLEVEL = "Maximale Stufe",
      HOURS_ABBR = "%d |4Std.:Std.;", MINUTES_ABBR = "%d |4Min.:Min.;", LESS_THAN_ONE_MINUTE = "< 1 Minute",
      UNIT_LEVEL_TEMPLATE = "Stufe %d", MEETINGSTONE_LEVEL = "Stufe %d-%d", -- "%1$d-%2$d", which only the client reads
    } },
  { name = "Russian", separator = "", units = { "з", "с", "м" },
    zones = { "Восточные Чумные земли", "Храм Атал'Хаккара", "Тернистая долина" },
    items = { "Яйцо", "Выкройка: струящиеся перчатки серого орла" },
    texts = {
      ITEM_UNSELLABLE = "Не для продажи", SEARCH_LOADING_TEXT = "Идет загрузка...", BATTLE_PET_SOURCE_3 = "Торговец",
      START = "Начало", RESET = "Сброс", HISTORY = "История", ITEMS = "Предметы", TOTAL = "Всего",
      SELL_PRICE = "Цена продажи", RETRIEVING_ITEM_INFO = "Получение сведений о предмете",
      QUEUED_STATUS_SUSPENDED = "Пауза", INCOMPLETE = "Не завершено", UNKNOWN = "Неизвестно",
      COVENANT_MISSIONS_XP_TO_LEVEL = "Следующий уровень", TUTORIAL_TITLE26 = "Отдохнувший",
      QUICKBUTTON_NAME_KILLS = "Убийства", QUESTS_LABEL = "Задания", OTHER = "Другое",
      GUILD_RECRUITMENT_MAXLEVEL = "Максимальный уровень", HOURS_ABBR = "%d ч.", MINUTES_ABBR = "%d мин.",
      LESS_THAN_ONE_MINUTE = "< 1 минуты", UNIT_LEVEL_TEMPLATE = "%d-й уровень", MEETINGSTONE_LEVEL = "Уровень: %d-%d",
    } },
}

-- The game with the addon in one language. Returns {
--   created: every object of the addon
--   getLineHeight(text), getLines(text): how high its letters are, and how many lines it has and how wide they are
--   character: level, xp, xpMax and rested, for a test to change
--   setSize(word), setColorblind(isColorblind)
--   switchTSM(isOn): what the options page will do with the switch of the gold tracker for TradeSkillMaster, TSM for
--     short. It runs and has prices, but is switched off here until a test changes that.
--   playSessions(gold, xp): both trackers take over these saved sessions and draw them, nil for the one before
--   playHistories(gold, xp): both histories open with these entries
--   openLoot(entry): the list of loot opens anew with this entry, nil for the session of the gold tracker
--   lootCoins(): the running session gets 5 copper
--   enter(name): the character goes into this dungeon, or out of it for nil
--   has24Hours: how the clock of the game is set, for a test to change before openLoot
-- } and in the fields tracker, xp, history, xpHistory and loot the five windows.
-- isPlain: true for a game in which the trackers do not know their two notes about another dungeon
local function newGame(language, isPlain)
  local game = { sounds = {}, isColorblind = false }
  local created, Own, createFrame = standIns.newFrames(game)
  local uiParent = createFrame()
  uiParent:SetSize(6000, 3000) -- so that no window is held at an edge
  standIns.addPlaces(game, Own, uiParent)
  local getFontInfo, getLineHeight = standIns.addFonts(Own, FONT_HEIGHTS)

  function Own:SetWordWrap(wraps) self.staysInLine = not wraps end
  -- A text with a width of its own wraps between its words, or is cut there. Returns the lines and the width of the
  -- widest.
  local function getLines(text)
    local height, lines, right, widest = getLineHeight(text), 1, 0, 0
    if not text.width then return 1 end
    if text.staysInLine then return 1, math.min(measureWord(text.text).width * height, text.width) end
    for word in (text.text or ""):gmatch("%S+") do
      local width = measureWord(word).width * height
      local blank = right > 0 and LETTERS[" "] / 1000 * 1.1 * height or 0
      if right > 0 and right + blank + width > text.width then lines, right, blank = lines + 1, 0, 0 end
      right = right + blank + width
      widest = math.max(widest, right)
    end
    return lines, widest
  end
  function Own:GetStringHeight() return getLines(self) * getLineHeight(self) end
  -- As the client tells it. It rounds up what it tells of a sum, but does not hang it by the rounded width.
  function Own:GetUnboundedStringWidthForText(text)
    local height = getLineHeight(self)
    if not IS_SUM[self.font] then return measureWord(text or "").width * height end
    local sum = measureSum(text or "")
    return math.ceil((sum.width - NOT_TOLD / SUM_TEXT * sum.coins) * height - 1e-9)
  end
  function Own:SetAtlas(atlas) self.atlas = atlas end
  function Own:GetStatusBarTexture()
    self.filling = self.filling or self:CreateTexture()
    return self.filling
  end

  -- As in own_frames.lua, but it goes only over what has such a handler, because this runs many thousand times.
  local listeners, isListening = {}, {}
  local function addListener(object)
    if not isListening[object] and (object.scripts.OnShow or object.scripts.OnHide) then
      isListening[object] = true
      table.insert(listeners, object)
    end
  end
  for _, name in ipairs({ "SetScript", "HookScript" }) do
    local set = Own[name]
    Own[name] = function(self, ...)
      set(self, ...)
      addListener(self)
    end
  end
  function Own:SetShown(shown)
    if self.shown == shown then return end
    local script, changing = shown and "OnShow" or "OnHide", {}
    for _, object in ipairs(listeners) do
      if object.scripts[script] and object:IsVisible() ~= shown then table.insert(changing, object) end
    end
    self.shown = shown
    for _, object in ipairs(changing) do
      if object:IsVisible() == shown then object.scripts[script](object) end
    end
  end

  -- As Blizzard_SharedXML/FormattingUtil.lua:72 writes it, with the strings of the client dump for its coins
  local function getMoneyString(copper, separatesThousands)
    local parts = {}
    for index, coin in ipairs({ { 10000, "Gold" }, { 100, "Silver" }, { 1, "Copper" } }) do
      local count = math.floor(copper / coin[1])
      copper = copper % coin[1]
      if count > 0 or index == 3 and #parts == 0 then
        local digits = ("%d"):format(count)
        if separatesThousands and count > 999 then
          digits = digits:reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", ""):gsub(" ", language.separator)
        end
        table.insert(parts, digits .. (game.isColorblind and language.units[index]
          or "|TInterface\\MoneyFrame\\UI-" .. coin[2] .. "Icon:0:0:2:0|t"))
      end
    end
    return table.concat(parts, " ")
  end

  local callbacks = {}
  local function registerCallback(_, event, func, owner)
    callbacks[event] = callbacks[event] or {}
    callbacks[event][owner] = func
  end
  local function unregisterCallback(_, event, owner) callbacks[event][owner] = nil end
  local function doNothing() end
  local gold = { r = 1, g = 0.8, b = 0 }
  local xpGlobals, character = standIns.newXPGlobals()
  local tsmGlobals, tsm = standIns.newTSMGlobals()
  tsm.run()
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, tonumber = tonumber, table = table, math = math,
    UIParent = uiParent, UISpecialFrames = {}, SlashCmdList = {},
    GetTime = function() return 1000 end, GetServerTime = function() return 1797854400 end, -- 21 December 2026
    UnitName = function() return "Thornwick" end, GetRealZoneText = function() return "Duskwood" end,
    issecretvalue = function() return false end,
    C_Timer = { NewTicker = function() return { Cancel = doNothing } end, After = doNothing }, -- no time passes here
    ChatFrameUtil = { DisplaySystemMessageInPrimary = doNothing },
    PlaySound = doNothing, SOUNDKIT = {},
    GetMoneyString = getMoneyString, HOURS_MINUTES_SECONDS = "%.2d:%.2d:%.2d",
    TextSizeManager = { GetScale = function() return 1 end }, GetFontInfo = getFontInfo,
    EventRegistry = {
      RegisterCallback = registerCallback, UnregisterCallback = unregisterCallback,
      TriggerEvent = standIns.newTrigger(callbacks),
    },
    CVarCallbackRegistry = { RegisterCallback = registerCallback, UnregisterCallback = unregisterCallback },
    COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000, NORMAL_FONT_COLOR = gold,
    START = "Start", RESET = "Reset", ITEMS = "Items", TOTAL = "Total", SELL_PRICE = "Sell Price",
    RETRIEVING_ITEM_INFO = "Retrieving item information", QUEUED_STATUS_SUSPENDED = "Paused",

    -- Only for the bags and the price row, which stay closed
    ContainerFrameCombinedBags = standIns.newBagWindow("bag window", { IsVisible = function() return false end }),
    ContainerFrame1 = standIns.newBagWindow("backpack", { IsVisible = function() return false end }),
    NUM_CONTAINER_FRAMES = 0,
    Enum = strict("Enum", {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      AddOnRestrictionType = { Combat = 0 }, ItemClass = { Key = 13 },
      StatusBarInterpolation = { ExponentialEaseOut = 1 }, TooltipDataType = { Item = 0 },
    }),
    C_Item = strict("C_Item", { -- the two items of the language, by their numbers, and any other is still loading
      GetItemClassInfo = standIns.getItemClassInfo,
      GetItemInfoInstant = function(link)
        local id = tonumber(link:match("item:(%d+)"))
        return id, "", "", "", "icon", 0, 0
      end,
      GetItemInfo = function(link)
        local name = language.items[tonumber(link:match("item:(%d+)"))]
        if name then return name, link, 1 end
      end,
    }),
    ColorManager = { GetColorDataForItemQuality = function() return gold end },
    NineSliceUtil = { UpdateCornerCropping = doNothing },
    hooksecurefunc = doNothing,
  }
  for quality = 0, 5 do globals["ITEM_QUALITY" .. quality .. "_DESC"] = "Quality " .. quality end
  for _, more in ipairs({
    (standIns.newHistoryGlobals(createFrame, game)), standIns.newOptionsGlobals(game, createFrame, uiParent),
    (standIns.newRowGlobals(game, createFrame, uiParent)), standIns.newButtonGlobals(game),
    (standIns.newSignGlobals()), xpGlobals, (standIns.newTooltip(gold)), tsmGlobals, standIns.texts.English,
    language.texts,
  }) do
    for name, value in pairs(more) do globals[name] = value end
  end
  local createAnyFrame = globals.CreateFrame -- the one of the price row, which also knows its gear
  function globals.CreateFrame(frameType, name, parent, template)
    local frame = createAnyFrame(frameType, name, parent, template)
    if template == "DefaultPanelFlatTemplate" then
      frame.TitleContainer.height = 20 -- Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.xml:486-491
      frame:SetTitleOffsets(30, -24)
    end
    return frame
  end
  function globals.FormatShortDate(day, month, year)
    if language.name == "English" then return ("%d/%02d/%02d"):format(month, day, year) end
    return ("%d.%02d.%02d"):format(day, month, year)
  end

  local writable = standIns.newWritable(toc)
  local environment = strict("_G", globals, writable)
  globals._G = environment
  local ns = { getVendorPrice = doNothing, startBagWatch = doNothing, stopBagWatch = doNothing }
  standIns.loadFiles(game, toc, environment, ns, "Bags.lua")
  for _, object in ipairs(created) do addListener(object) end -- those that a template has given a handler
  if isPlain then ns.LAST_SAVED, ns.START_SAVES = "", "" end

  local function fire(event, ...)
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
  end
  -- As after another Text Size, which measures and draws an open window anew
  local function drawAnew(window) callbacks["Baggregate.TextSize"][window](window) end

  writable.BaggregateDB, writable.BaggregateCharacterDB = true, true
  globals.BaggregateDB = {}
  local saved = { trackerWindow = { isOpen = true }, xpWindow = { isOpen = true }, trackerTSM = false }
  globals.BaggregateCharacterDB = saved
  fire("ADDON_LOADED", "Baggregate")
  fire("PLAYER_ENTERING_WORLD", true, false)

  game.created, game.getLineHeight, game.getLines, game.character = created, getLineHeight, getLines, character
  game.tracker, game.xp = game.BaggregateTracker, game.BaggregateXP
  game.history, game.xpHistory, game.loot = game.BaggregateHistory, game.BaggregateXPHistory, game.BaggregateLoot
  for _, window in ipairs({ game.tracker, game.xp, game.history, game.xpHistory, game.loot }) do
    window.isPlaced = true -- dragged by the player, so that none looks for its place
  end

  function game.setSize(word)
    globals.BaggregateDB.textSize = word
    ns.applyTextSize()
  end
  function game.setColorblind(isColorblind) game.isColorblind = isColorblind end
  game.switchTSM = ns.switchTrackerTSM
  function game.playSessions(goldSession, xpSession)
    saved.session, saved.xpSession = goldSession, xpSession
    fire("PLAYER_ENTERING_WORLD", false, true) -- a reload, after which a running session goes on
    drawAnew(game.tracker)
    drawAnew(game.xp)
  end
  function game.playHistories(entries, xpEntries)
    globals.BaggregateDB.history, globals.BaggregateDB.xpHistory = entries, xpEntries
    if not game.history:IsShown() then
      ns.toggleHistory(game.tracker)
      ns.toggleXPHistory(game.xp)
    end
    drawAnew(game.history)
    drawAnew(game.xpHistory)
  end
  function game.openLoot(entry)
    ns.closeLoot()
    ns.toggleLoot(game.tracker, entry)
  end
  game.closeLoot = ns.closeLoot
  function game.lootCoins() fire("CHAT_MSG_MONEY", "You loot 5 Copper") end
  function game.enter(name)
    game.instance = name and { name, "party" }
    fire("ZONE_CHANGED_NEW_AREA")
  end
  function game.press(button) button.scripts.OnClick(button, "LeftButton", false) end
  return game
end

-- The parts of a window: { object, kind, what, line }, and in some fields more.
--   kind: for the least distances. what: for the message. line: two parts with the same one stand in one line
--   isCentered, isAtEnd: whether it belongs in the middle of the window, and at the end of the content
--   startsAt: the part with which it stands in the middle together, and which begins further left
--   margin, sideMargin: how much smaller the picture is than its frame, above and below, and at the sides
-- parts.known: [object] = true, also for what is measured nowhere, such as backgrounds.

local function newParts()
  local parts = { known = {} }
  function parts.add(object, kind, what, line, more)
    local part = more or {}
    part.object, part.kind, part.what, part.line = object, kind, what, line or object
    parts.known[object] = true
    table.insert(parts, part)
  end
  return parts
end

local function findAll(game, accepts)
  local found = {}
  for _, object in ipairs(game.created) do
    if accepts(object) then table.insert(found, object) end
  end
  return found
end
local function isIn(object, frame)
  while object do
    if object == frame then return true end
    object = rawget(object, "parent")
  end
  return false
end

-- By the field of the row, in the trackers and in the histories
local AMOUNT_NAMES = {
  gold = "the gold of a row", silver = "the silver of a row", copper = "the copper of a row",
  value = "the amount of a row",
  largerCoin = "the larger coins of a row", smallerCoin = "the smaller coins of a row", amount = "the amount of a row",
}

local function describeTracker(game, window)
  local parts = newParts()
  parts.add(window.title, "title", "the title")
  parts.add(window.closeButton, "corner", "the X of the window", nil, { margin = CORNER_MARGIN,
    sideMargin = CORNER_MARGIN })
  parts.add(window.sizeButton, "corner", "the red arrow", nil, { margin = CORNER_MARGIN, sideMargin = CORNER_MARGIN })
  parts.add(window.number, "number", "the number", nil, { isCentered = true })
  local second = rawget(window, "secondLine")
  if second then
    parts.add(second.name, "secondWord", '"Auction" below the number', second)
    parts.add(second.sum, "secondSum", "the sum below the number", second,
      { isCentered = true, startsAt = parts[#parts] })
  end
  parts.add(window.clock, "time", "the time", nil, { isCentered = true, tolerance = MIDDLE_TOLERANCE })
  parts.add(window.playButton, "play", "the button of the small form")
  parts.add(window.pausedWord, "paused", '"Paused" beside the time')
  parts.add(window.barBox, "bar", "the bar", nil, { margin = BAR_BOX_MARGIN })
  parts.add(window.note, "note", "the note line", nil, { isCentered = true })
  parts.add(window.divider, "divider", "the divider")
  parts.add(window.mainButton, "main", "the first button", "buttons")
  parts.add(window.resetButton, "reset", "Reset", "buttons")
  for _, button in ipairs(findAll(game, function(object)
    return object.template == "UIPanelButtonTemplate" and object.parent == window.body and not parts.known[object]
  end)) do
    parts.add(button, "history", "History", "buttons")
  end
  for _, row in ipairs(findAll(game, function(object)
    return rawget(object, "columns") and object.parent == window.body
  end)) do
    parts.add(row.icon, "icon", "an icon", row)
    parts.add(row.name, "name", "a name", row)
    for index, column in ipairs(row.columns) do
      parts.add(row[column], "amount", AMOUNT_NAMES[column], row, { isAtEnd = index == #row.columns })
    end
    for _, text in ipairs(findAll(game, function(object)
      return object.font and object.parent == row and not parts.known[object]
    end)) do
      parts.add(text, "note", "the line under Items", nil)
    end
    for _, button in ipairs(findAll(game, function(object)
      return object.frameType == "Button" and object.parent == row
    end)) do
      parts.add(button, "icon", "the list button", row)
      for _, object in ipairs(findAll(game, function(object) return isIn(object, button) end)) do
        parts.known[object] = true
      end
    end
  end
  for _, text in ipairs(findAll(game, function(object)
    return object.font and isIn(object, window) and not parts.known[object]
  end)) do
    if isIn(text, window.barBox) then
      parts.add(text, "inBar", "the word in the bar", nil, { isCentered = true })
    elseif text.parent == window.smallBody then
      parts.add(text, "time", "the word in place of the time", nil, { isCentered = true })
    end
  end
  parts.known[window.light], parts.known[window.playButton.pushed] = true, true
  parts.rightMargin = 14 -- from the end of the content to the edge of the window
  return parts
end

local function addFacts(parts, facts, of)
  for _, name in ipairs({ "day", "length", "levels", "character", "word" }) do
    if rawget(facts, name) then parts.add(facts[name], "fact", "the facts of " .. of, facts) end
  end
  if rawget(facts, "sign") then parts.add(facts.sign, "yellowSign", "the yellow sign of " .. of, facts) end
end
local function addZone(parts, zone, of, line)
  parts.add(zone, "name", "the name of " .. of, line)
  parts.add(zone.front, "zoneSign", "the sign before the name of " .. of, line)
  parts.add(zone.behind, "zoneSign", "the sign behind the name of " .. of, line)
end

local function describeHistory(game, window)
  local parts = newParts()
  local content = window.content
  parts.add(window.title, "title", "the title")
  parts.add(window.number, "number", "the number", nil, { isCentered = true })
  parts.known[window.light] = true
  for _, object in ipairs(findAll(game, function(object) return isIn(object, window) end)) do
    if object.template == "UIPanelCloseButtonDefaultAnchors" then
      parts.add(object, "corner", "the X of the window", nil, { margin = CORNER_MARGIN, sideMargin = CORNER_MARGIN })
    elseif object.template == "WowScrollBoxList" then
      parts.list = object
    elseif object.parent == content and rawget(object, "front") then
      addZone(parts, object, "the best session")
    elseif object.parent == content and rawget(object, "day") then
      addFacts(parts, object, "the best session")
    elseif object.atlas == "UI-Character-Info-ScrollLine-Long" then
      parts.add(object, "thinLine", "a thin line")
    elseif rawget(object, "facts") then
      addZone(parts, object.zone, "a row", object)
      for _, name in ipairs({ "largerCoin", "smallerCoin", "amount" }) do
        if rawget(object, name) then
          parts.add(object[name], "amount", AMOUNT_NAMES[name], object, { isAtEnd = name ~= "largerCoin" })
        end
      end
      addFacts(parts, object.facts, "a row")
      parts.add(object.bar, "bar", "the bar of a row", nil, { margin = -BAR_ART, sideMargin = -BAR_ART })
      parts.add(object.delete, "X", "the red X")
      parts.known[object.delete.pushed] = true
      for _, art in ipairs(findAll(game, function(art) return art.parent == object.bar end)) do
        parts.known[art] = true
      end
    end
  end
  -- Those in the middle of the list come first, then those on top.
  for index, name in ipairs({ "the sentence", "the first line without a best session" }) do
    local text = findAll(game, function(object)
      return object.font == "BaggregateFontHighlight" and object.parent == content
    end)[index]
    parts.add(text, "note", name, nil, { isCentered = true })
  end
  for index, name in ipairs({ "what is left out", "the second line without a best session" }) do
    local text = findAll(game, function(object)
      return object.font == "BaggregateFontHighlightSmall" and object.parent == content
    end)[index]
    parts.add(text, "note", name, nil, { isCentered = true })
  end
  parts.rightMargin, parts.amountMargin = 12, 30 -- the scroll bar stands behind the amounts
  return parts
end

-- Call it again when there are new rows.
local function describeLoot(game, window)
  local parts = newParts()
  local content = window.content
  parts.add(window.title, "title", "the title")
  parts.add(window.closeButton, "corner", "the X of the window", nil, { margin = CORNER_MARGIN,
    sideMargin = CORNER_MARGIN })
  parts.add(window.number, "number", "the number", nil, { isCentered = true })
  parts.known[window.light] = true
  local second = window.secondLine
  parts.add(second.name, "secondWord", '"Auction" below the number', second)
  parts.add(second.sum, "secondSum", "the sum below the number", second,
    { isCentered = true, startsAt = parts[#parts] })
  parts.add(window.upperLine, "thinLine", "the upper thin line")
  parts.add(window.lowerLine, "thinLine", "the lower thin line")

  local function textsIn(font) -- without the one that only measures
    return findAll(game, function(object) return object.parent == content and object.font == font end)
  end
  local zone, vendorHead = unpack(textsIn("BaggregateFontNormal"))
  -- The other head stands in what answers to pointing at it, which has no picture of its own at rest.
  local secondHead = findAll(game, function(object)
    return object.font == "BaggregateFontNormal" and object.text == "Auction" and object.parent ~= second
      and object.parent.parent == content
  end)[1]
  addZone(parts, zone, "the session")
  parts.add(vendorHead, "head", "the head of the first values", "heads")
  parts.add(secondHead, "head", "the head of the second values", "heads")
  local newButton = findAll(game, function(object)
    return object.frameType == "Button" and object.parent == content
  end)[1]
  parts.known[newButton] = true
  parts.add(newButton.arrow, "arrow", 'the arrow of "3 new"', "heads")
  parts.add(newButton.label, "newWord", '"3 new"', "heads")
  parts.newWord = newButton.label
  local allFacts = findAll(game, function(object) return object.parent == content and rawget(object, "day") end)
  addFacts(parts, allFacts[1], "the session")
  local started, note = unpack(textsIn("BaggregateFontHighlightSmall"))
  parts.add(started, "note", "when it was started", nil, { isCentered = true })
  parts.add(textsIn("BaggregateFontHighlight")[1], "note", "the sentence", nil, { isCentered = true })
  parts.add(note, "note", "the note", nil, { isCentered = true })

  parts.firstValues = {} -- which end a line only without TSM
  local rows = findAll(game, function(object) return object.parent == window.list and rawget(object, "parts") end)
  for _, row in ipairs(rows) do
    parts.add(row.time, "lootTime", "the time of a line", row)
    parts.add(row.icon, "listIcon", "the icon of a line", row)
    parts.add(row.name, "listName", "the name in a line", row)
    parts.add(row.count, "count", "the count in a line", row)
    parts.add(row.vendor, "value", "the first value of a line", row)
    table.insert(parts.firstValues, parts[#parts])
    parts.add(row.second, "value", "the second value of a line", row, { isAtEnd = true })
    parts.add(row.day, "fact", "a day in the list", row)
  end
  parts.list = window.list
  parts.rightMargin, parts.amountMargin = 12, 30 -- the scroll bar stands behind the values
  return parts
end

-- Stops at everything in the window that can be seen and is not among its parts.
local function expectAllKnown(game, window, parts)
  for _, object in ipairs(findAll(game, function(object) return isIn(object, window) end)) do
    local hasPicture = object.file or object.atlas or object.color or object.font or object.frameType == "Button"
    -- What covers another part is its background or its border. But the line of a list is no background.
    local isInLine = object.parent.covers and rawget(object.parent.covers, "parts") == object.parent
    local isPartOfOther = object.covers or object.parent.covers and not isInLine or rawget(object.parent, "template")
      or isIn(object, window.barBox) and not object.font
    assert(not hasPicture or isPartOfOther or parts.known[object] or object.font and not object.text,
      ("a part of %s is not measured here: %s"):format(window.title.text,
        tostring(object.text or object.file or object.atlas or object.color or object.frameType)))
  end
end

-- Measuring

local caseCount = 0
local case -- what is played at the moment: { language, size, isColorblind, what, hasTSM }
local faults = {} -- [the two parts] = { distance, least, gap, case, count }, all but the last of the worst case
local faultNames = {}
local wrongSizes = {} -- a line for each case in which the list of loot has another size than the sheet

local function getCaseName()
  return ("%s, Text Size %s, %s, %s"):format(case.language, case.size, case.isColorblind and "letters" or "coins",
    case.what)
end
local function expectFree(name, distance, least)
  if distance >= least - TOLERANCE then return end
  local fault = faults[name]
  if not fault then
    fault = { gap = math.huge, count = 0 }
    faults[name] = fault
    table.insert(faultNames, name)
  end
  fault.count = fault.count + 1
  if distance - least < fault.gap - 1e-6 then
    fault.gap, fault.distance, fault.least, fault.case = distance - least, distance, least, getCaseName()
  end
end

local POINTS = {
  TOPLEFT = { 0, 0 }, TOP = { 0.5, 0 }, TOPRIGHT = { 1, 0 }, LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 },
  RIGHT = { 1, 0.5 }, BOTTOMLEFT = { 0, 1 }, BOTTOM = { 0.5, 1 }, BOTTOMRIGHT = { 1, 1 },
}
local places = {} -- [object] = { left, right, top, bottom } in the present case

-- Where the client puts it, from the upper left corner of the window and downwards. A text is as wide as the client
-- tells, but without rounding.
local function locate(game, window, object)
  local place = places[object]
  if place then return place end
  if object == window then
    place = { left = 0, right = window.width, top = 0, bottom = window.height }
  elseif object.covers then
    place = locate(game, window, object.covers)
  else
    local width, height = object.width or 0, object.height or 0
    if object.font then
      local lineHeight = game.getLineHeight(object)
      height = game.getLines(object) * lineHeight
      if not object.width then
        local text = (IS_SUM[object.font] and measureSum or measureWord)(object.text or "")
        width = (text.width - NOT_TOLD / SUM_TEXT * text.coins) * lineHeight
      end
    end
    local left, middle, right, top, center, bottom
    for point, anchor in pairs(assert(object.points, "a part has no place")) do
      local other = locate(game, window, anchor.relativeTo)
      local own, its = POINTS[point], POINTS[anchor.relativePoint]
      local x = other.left + its[1] * (other.right - other.left) + anchor.x
      local y = other.top + its[2] * (other.bottom - other.top) - anchor.y
      if own[1] == 0 then left = x elseif own[1] == 1 then right = x else middle = x end
      if own[2] == 0 then top = y elseif own[2] == 1 then bottom = y else center = y end
    end
    left = left or right and right - width or middle - width / 2
    top = top or bottom and bottom - height or center - height / 2
    place = { left = left, right = right or left + width, top = top, bottom = bottom or top + height }
  end
  places[object] = place
  return place
end

-- Sets the edges that the player sees. Returns whether there is anything to see.
local function look(game, window, part)
  local object = part.object
  if object.font then
    local text = object.text
    if not text or text == "" or not object:IsVisible() then return false end
    local place, height = locate(game, window, object), game.getLineHeight(object)
    local middle = (place.left + place.right) / 2
    if IS_SUM[object.font] then
      local sum = measureSum(text)
      local reach = (sum.coins > 0 and COIN_REACH or DIGIT_REACH) * height
      local center = (place.top + place.bottom) / 2
      middle = middle + SHIFT / SUM_TEXT * sum.coins * height
      part.middle, part.finish = middle, middle + sum.width * height / 2
      part.left = middle - sum.width * height / 2
      if part.startsAt then part.middle = (part.startsAt.left + part.finish) / 2 end
      part.right = part.finish - (sum.coins > 0 and COIN_MARGIN / SUM_TEXT * height or 0)
      part.top, part.bottom = center - reach, center + reach
    else
      local lines, widest = game.getLines(object)
      local word = measureWord(text)
      local width = widest or word.width * height
      part.middle, part.left, part.right = middle, middle - width / 2, middle + width / 2
      part.finish = nil -- a word in the place of a sum
      part.top = (place.top + place.bottom) / 2 - (lines - 1) * height / 2 - TEXT_ABOVE * height
      part.bottom = (place.top + place.bottom) / 2 + (lines - 1) * height / 2
        + (word.hasTail and TAIL_BELOW or TEXT_BELOW) * height
      if part.kind == "title" then
        expectFree(window.name .. ": the title and its room", place.right - place.left - width, 0)
      end
    end
    part.isText = true
    return true
  end
  if not object:IsVisible() then return false end
  if part.kind == "icon" and not (object.file or object.atlas or object.frameType) then return false end -- without one
  local place, margin, sideMargin = locate(game, window, object), part.margin or 0, part.sideMargin or 0
  part.left, part.right = place.left + sideMargin, place.right - sideMargin
  part.top, part.bottom = place.top + margin, place.bottom - margin
  return true
end

local pairNames = {} -- [one kind][another] = their names in the order of the alphabet, as in NEAR
local function getPairName(one, other)
  local names = pairNames[one]
  if not names then
    names = {}
    pairNames[one] = names
  end
  if not names[other] then
    names[other] = one < other and one .. " " .. other or other .. " " .. one
  end
  return names[other]
end
local function getLeast(one, other)
  local pair = getPairName(one.kind, other.kind)
  if NEAR[pair] then return NEAR[pair] end
  if BESIDE_TIMES_SIZE[pair] then return BESIDE_TIMES_SIZE[pair] * SCALES[case.size] end
  if one.line == other.line then return BESIDE[pair] or 0 end
  if one.isText and other.isText then return LINE_TO_LINE end
  return (one.isText and TEXT_TO[other.kind] or other.isText and TEXT_TO[one.kind]) or 0
end
-- Between two boxes, below 0 if they overlap
local function getDistance(one, other)
  local x = math.max(one.left - other.right, other.left - one.right)
  local y = math.max(one.top - other.bottom, other.top - one.bottom)
  if x > 0 and y > 0 then return math.sqrt(x * x + y * y) end
  return math.max(x, y)
end

local arrows = {
  { kind = "arrow", what = "the upper arrow of the scroll bar" },
  { kind = "arrow", what = "the lower arrow of the scroll bar" },
}
local seen = {}

-- Compares each two parts of the window as it is now.
-- parts: what describeTracker, describeHistory or describeLoot has returned
-- hasScrollBar: whether the list has more rows than room
local function measure(game, window, parts, name, hasScrollBar)
  caseCount = caseCount + 1
  window.name = name
  for object in pairs(places) do places[object] = nil end
  local count = 0
  for _, part in ipairs(parts) do
    if look(game, window, part) then
      count = count + 1
      seen[count] = part
    end
  end
  if hasScrollBar then
    local bar = locate(game, window, parts.list.scrollBar)
    for index, arrow in ipairs(arrows) do
      arrow.left = bar.left + (SCROLL_BAR_WIDTH - ARROW_WIDTH) / 2
      arrow.right = arrow.left + ARROW_WIDTH
      arrow.top = index == 1 and bar.top or bar.bottom - ARROW_HEIGHT
      arrow.bottom, arrow.line = arrow.top + ARROW_HEIGHT, arrow
      count = count + 1
      seen[count] = arrow
    end
  end

  local left, right = 18, window.width - parts.rightMargin
  local middle, amountEnd = (left + right) / 2, window.width - (parts.amountMargin or parts.rightMargin)
  for index = 1, count do
    local part = seen[index]
    if part.isText and part.kind ~= "title" then
      local finish = (part.kind == "amount" or part.kind == "value") and amountEnd or right
      if part.left < left or part.right > finish then -- asked here, so that names are put together only for a fault
        expectFree(name .. ": " .. part.what .. " and the end of the content",
          math.min(part.left - left, finish - part.right), 0)
      end
      if part.isAtEnd and amountEnd - (part.finish or part.right) > TOLERANCE then
        expectFree(name .. ": " .. part.what .. " ends before the end of the content",
          (part.finish or part.right) - amountEnd, 0)
      end
      if part.isCentered and (part.kind ~= "time" or part.line.text:find("^%D")) then
        local distance = math.abs(part.middle - middle)
        if distance > (part.tolerance or TOLERANCE) then
          expectFree(name .. ": " .. part.what .. " and the middle of the window", -distance, 0)
        end
      end
    end
    for before = 1, index - 1 do
      local other = seen[before]
      local distance, least = getDistance(part, other), getLeast(part, other)
      if distance < least - TOLERANCE then
        expectFree(name .. ": " .. other.what .. " and " .. part.what, distance, least)
      end
    end
  end
  for index = count + 1, #seen do seen[index] = nil end
end

-- The cases

local function gold(amount, silver, copper) return amount * 10000 + (silver or 0) * 100 + (copper or 0) end
local AMOUNTS = { 1, gold(99, 99, 99), gold(1234), gold(88888, 88, 88), gold(1234567) }
local AMOUNTS_IN_WORDS = {
  "1 copper", "99 gold 99 silver 99 copper", "1,234 gold", "88,888 gold 88 silver 88 copper", "1,234,567 gold",
}
local XP_AMOUNTS = { 1, 2500, 12345, 888888, 8888888 } -- so that the next level is minutes, hours and days away
local TIMES = { 59 * 60, 100 * 3600 - 1, 100 * 3600 }
local SIZES = { "small", "medium", "large", "extraLarge", "huge", "gigantic" }
local FORMS = { "large", "small" }
-- Of the gold tracker without a session, in English and with coins: large and small, without TSM and with it. From the
-- sheet, but at 200% the row with the usual amount is wider than the buttons, see design.md. Its parts: 24 + 8 for the
-- icon, 69 for "Coins", 16, 112 for the gold, 8, 62 for the silver, 8 and 62 for the copper, and 32 for the edges. With
-- TSM the widest name is "Auction" with 90, which makes 422, as in the build-sheet.md of name-auction-prices.
local WINDOW_SIZES = {
  medium = { { "269 254", "269 84" }, { "269 294", "269 100" } },
  gigantic = { { "401 352", "401 122" }, { "422 418", "422 152" } },
}

local function newSession(seconds, isRunning, fields)
  local session = { activeSeconds = seconds, runningSince = isRunning and 1000 or nil, waiting = {}, coins = 0,
    items = 0, isIncomplete = false }
  for key, value in pairs(fields or {}) do session[key] = value end
  return session
end
-- With TSM. second: its sum by the prices of TSM, amount: by those of a vendor. More in fields as for newSession
local function newSecondSession(seconds, isRunning, amount, second, fields)
  local session = newSession(seconds, isRunning, fields)
  session.items, session.secondMore, session.lines, session.listed = amount, second - amount, {}, amount
  return session
end
local function newXPSession(seconds, isRunning, fields)
  local session = { activeSeconds = seconds, runningSince = isRunning and 1000 or nil, kills = 0, quests = 0, other = 0,
    inLevel = 300, level = 59, xp = 700, xpMax = 217400, unnamed = 0, named = {} }
  for key, value in pairs(fields or {}) do session[key] = value end
  return session
end

-- plain: the same game without the two notes about another dungeon
local function playTrackers(game, plain, language)
  local windows = {
    { game.tracker, describeTracker(game, game.tracker), "gold tracker" },
    { game.xp, describeTracker(game, game.xp), "XP tracker" },
  }
  local function measureForms(what)
    for index, form in ipairs(FORMS) do
      case.what = what .. (case.hasTSM and ", with TSM" or "")
      for place = 1, case.hasTSM and 1 or 2 do -- the XP tracker has nothing of TSM
        local window = windows[place]
        measure(game, window[1], window[2], ("the %s %s"):format(form, window[3]))
        standIns.clickArrow(window[1], index == 1 and "Minimize" or "Maximize")
      end
    end
  end
  local function expectSizes()
    local sizes = WINDOW_SIZES[case.size]
    if not sizes or case.language ~= "English" or case.isColorblind then return end
    for index, form in ipairs(FORMS) do
      local size = game.tracker.width .. " " .. game.tracker.height
      local expected = sizes[case.hasTSM and 2 or 1][index]
      assert(size == expected, ("the %s gold tracker%s at %s: %s instead of %s"):format(form,
        case.hasTSM and " with TSM" or "", case.size, size, expected))
      standIns.clickArrow(game.tracker, index == 1 and "Minimize" or "Maximize")
    end
  end
  local function play(what, goldSession, xpSession)
    game.playSessions(goldSession, xpSession)
    measureForms(what)
  end

  if not game.hasPlayed then -- only once, because the addon keeps its session until Reset
    game.playSessions()
    measureForms("no session after a login")
  end
  for index, amount in ipairs(AMOUNTS) do
    for _, seconds in ipairs(TIMES) do
      local what = ("%s in %d seconds"):format(AMOUNTS_IN_WORDS[index], seconds)
      game.character.rested = XP_AMOUNTS[index]
      play(what .. ", running", newSession(seconds, true, { coins = amount, hasShare = true }),
        newXPSession(seconds, true, { kills = XP_AMOUNTS[index] }))
      play(what .. ", paused and loading", newSession(seconds, false, { items = amount, waiting = { link = 1 } }),
        newXPSession(seconds, false, { quests = XP_AMOUNTS[index], other = 1 }))
    end
    play(AMOUNTS_IN_WORDS[index] .. " in the first minute", newSession(30, true, { coins = amount }),
      newXPSession(30, true, { kills = XP_AMOUNTS[index] }))
  end
  play("1,000 hours, paused and incomplete",
    newSession(1000 * 3600, false, { coins = AMOUNTS[4], items = AMOUNTS[4], isIncomplete = true }),
    newXPSession(1000 * 3600, false, { kills = XP_AMOUNTS[5] }))
  game.character.level, game.character.rested = 60, nil
  play("an hour at the highest level", newSession(3600), newXPSession(3600, false, { kills = 12345 }))
  game.character.level = 59
  for _, window in ipairs(windows) do game.press(window[1].resetButton) end
  game.playSessions()
  measureForms("no session after Reset")
  expectSizes()

  -- With TSM: the line below the number and the row below Total, each amount once beside the same one and once beside
  -- the one from the other end of the list, and every note.
  case.hasTSM = true
  game.switchTSM(true)
  measureForms("switched on without a session")
  expectSizes()
  for index, amount in ipairs(AMOUNTS) do
    for _, other in ipairs({ index, #AMOUNTS + 1 - index }) do
      local second = AMOUNTS[other]
      local of = ("%s, and %s by TSM"):format(AMOUNTS_IN_WORDS[index], AMOUNTS_IN_WORDS[other])
      for _, seconds in ipairs(TIMES) do
        local what = ("%s, in %d seconds"):format(of, seconds)
        play(what .. ", running", newSecondSession(seconds, true, amount, second, { secondMissed = true }))
        play(what .. ", paused and loading",
          newSecondSession(seconds, false, amount, second, { waiting = { link = 1 } }))
      end
      play(of .. ", in the first minute", newSecondSession(30, true, amount, second))
      play(of .. ", in the first full minute", newSecondSession(60, true, amount, second, { hasShare = true }))
    end
  end
  -- The highest sum there can be, 200,000,000 gold, in the shortest time that has a value per hour, and one too high
  play("the highest sum", newSecondSession(60, true, 1, 2e12))
  play("a sum too high", newSecondSession(3600, false, 1, 2e12, { coins = 1, isIncomplete = true }))
  for what, session in pairs({
    ["saved"] = newSecondSession(3600, false, AMOUNTS[2], AMOUNTS[3]), ["too short"] = newSession(59),
    ["nothing"] = newSession(3600), ["0 copper per hour"] = newSession(3600 * 24, false, { coins = 1 }),
  }) do
    game.playSessions(session)
    game.press(game.tracker.resetButton)
    measureForms("no session after Reset, " .. what)
  end

  -- The two notes about another dungeon, without TSM and with it: right behind the door, and while a session is paused
  -- there, where the button says "Start". Neither makes a window larger than it would be without them, large and small.
  for _, hasTSM in ipairs({ false, true }) do
    case.hasTSM = hasTSM or nil
    for text, isRunning in pairs({
      ["Your last session was saved."] = true, ["Start saves this session first."] = false,
    }) do
      local sizes = {}
      for index, of in ipairs({ game, plain }) do
        of.switchTSM(hasTSM)
        if not isRunning then of.enter(language.zones[2]) end
        of.playSessions(newSession(3600, isRunning, { coins = AMOUNTS[2], zones = {}, zonedSeconds = 3600 }),
          newXPSession(3600, isRunning, { kills = XP_AMOUNTS[2], zones = {}, zonedSeconds = 3600 }))
        if isRunning then of.enter(language.zones[2]) end
        sizes[index] = ""
        for _, window in ipairs({ of.tracker, of.xp }) do
          if of == game then
            assert(window.note.text == text, "the note behind a door: " .. window.note.text)
            local word = window.mainButton.text
            assert(word == (isRunning and "Pause" or language.texts and language.texts.START or "Start"), word)
          end
          for _, action in ipairs({ "Minimize", "Maximize" }) do
            sizes[index] = sizes[index] .. ("%g by %g, "):format(window.width, window.height)
            standIns.clickArrow(window, action)
          end
        end
      end
      assert(sizes[1] == sizes[2], ("%s at %s: with the note %s, without it %s"):format(language.name, case.size,
        sizes[1], sizes[2]))
      measureForms('with "' .. text .. '"')
      for _, of in ipairs({ game, plain }) do
        of.press(of.tracker.resetButton)
        of.press(of.xp.resetButton)
        of.enter(nil)
      end
    end
  end
  for _, window in ipairs(windows) do expectAllKnown(game, window[1], window[2]) end
  game.playSessions()
  game.switchTSM(false)
  case.hasTSM = nil
  game.hasPlayed = true
end

-- seconds: 1 hour if left out. zones: of the entry, as standIns.spendIn takes them
local function newEntry(copper, character, isIncomplete, seconds, ...)
  return standIns.spendIn({
    startedAt = 1797854400, character = character, seconds = seconds or 3600, copper = copper,
    isIncomplete = isIncomplete or false,
  }, ...)
end
local function newXPEntry(xp, character, levels, seconds, ...)
  local entry = newEntry(nil, character, false, seconds, ...)
  entry.kills, entry.quests, entry.other = xp, 0, 0
  entry.startLevel, entry.level = levels[1], levels[2]
  return entry
end

local function playHistories(game, language)
  local open, dungeon, mixed = language.zones[1], language.zones[2], language.zones[3]
  local OPEN, DUNGEON, RAID = { open, 3600 }, { dungeon, 3600, "party" }, { "Molten Core", 3600, "raid" }
  local PLUS, VISIT, RAID_VISIT = { mixed, 2400 }, { dungeon, 1200, "party" }, { "Molten Core", 1200, "raid" }
  local FAR, NEAR_60 = { 20, 21 }, { 58, 59 } -- the first is not compared
  local lists = {
    { "nothing saved", {}, {} },
    { "one session of 1 copper",
      { newEntry(1, "Al", false, nil, OPEN) },
      { newXPEntry(1, "Al", NEAR_60, nil, OPEN) } },
    { "one session of 99 gold 99 silver, in a dungeon",
      { newEntry(gold(99, 99, 99), "Thornwick", true, nil, DUNGEON) },
      { newXPEntry(12345, "Thornwick", NEAR_60, 100 * 3600, DUNGEON) } },
    { "one session of 1,234,567 gold, with a dungeon",
      { newEntry(gold(1234567), "Grimhollow", true, nil, PLUS, VISIT) },
      { newXPEntry(8888888, "Grimhollow", NEAR_60, nil, PLUS, VISIT) } },
    { "four sessions", {
      newEntry(gold(1234), "Al", true, nil, PLUS, RAID_VISIT),
      newEntry(gold(88888, 88), "Grimhollow", false, nil, DUNGEON),
      newEntry(gold(0, 88, 88), "Thornwick", true, 100 * 3600, DUNGEON),
      newEntry(gold(88, 88), "Al", true, nil, DUNGEON),
    }, {
      newXPEntry(888888, "Al", FAR, nil, PLUS, RAID_VISIT), newXPEntry(12345, "Grimhollow", NEAR_60, nil, DUNGEON),
      newXPEntry(1, "Thornwick", { 59, 59 }, 60, OPEN), newXPEntry(8888888, "Al", { 60, 60 }, nil, DUNGEON),
    } },
    { "six sessions", {
      newEntry(gold(88, 88), "Thornwick", false, nil, OPEN), newEntry(gold(99, 99, 99), "Al", true, nil, PLUS, VISIT),
      newEntry(gold(1234, 88), "Grimhollow", true, nil, DUNGEON), newEntry(1, "Al", false, nil, RAID),
      newEntry(gold(88888, 88, 88), "Thornwick", true, 59 * 60, OPEN), newEntry(gold(0, 99), "Al", false, nil, OPEN),
    }, {
      newXPEntry(12345, "Thornwick", NEAR_60, nil, OPEN), newXPEntry(888888, "Al", FAR, nil, PLUS, VISIT),
      newXPEntry(2500, "Grimhollow", NEAR_60, nil, DUNGEON), newXPEntry(1, "Al", FAR, 60, RAID),
      newXPEntry(8888888, "Thornwick", { 59, 59 }, 59 * 60, OPEN), newXPEntry(99, "Al", { 59, 59 }, nil, OPEN),
    } },
    { "three sessions of 0 copper per hour", {
      newEntry(0, "Grimhollow", true, nil, PLUS, VISIT), newEntry(0, "Al", false, nil, DUNGEON),
      newEntry(1, "Thornwick", true, 100 * 3600, OPEN),
    }, { newXPEntry(12345, "Grimhollow", NEAR_60, nil, PLUS, VISIT) } },
    { "none is compared", { newEntry(gold(8, 8), "Al", false, nil, OPEN) },
      { newXPEntry(12345, "Al", FAR, nil, OPEN), newXPEntry(888888, "Grimhollow", FAR, nil, DUNGEON) } },
  }
  local windows = { { game.history, "the gold history", 2 }, { game.xpHistory, "the XP history", 3 } }
  for _, list in ipairs(lists) do
    game.playHistories(list[2], list[3])
    for _, window in ipairs(windows) do
      if window.objects ~= #game.created then -- there are new rows
        window.parts, window.objects = describeHistory(game, window[1]), #game.created
        expectAllKnown(game, window[1], window.parts)
      end
      local hasScrollBar = #list[window[3]] > 5
      case.what = list[1]
      measure(game, window[1], window.parts, window[2], hasScrollBar)
      for index, row in ipairs(window.parts.list.getRows()) do
        row.scripts.OnEnter(row)
        case.what = ("%s, pointing at row %d"):format(list[1], index)
        assert(row.delete:IsVisible(), "a row without its X")
        assert(window[1] ~= game.history or row.largerCoin.text .. row.smallerCoin.text ~= "",
          "a row without its amount")
        measure(game, window[1], window.parts, window[2], hasScrollBar)
        row.scripts.OnLeave(row)
      end
    end
  end
end

-- The list of loot. Its sizes in English, from the sheet: the width with 24 hours, with 12 hours and the same two with
-- TSM, and the heights without and with it. The widths there are those of colorblind mode, with letters in place of
-- coins. With coins each column is wider, because "88 88 88" is: three coins of 17.75 instead of the letters of 7.5,
-- 6.8 and 6.8, times 14 / 15, so 99.35 instead of 69.35, which is 30 more at 100% and 60 at 200%. There without TSM the
-- letters leave the width to the longest note, 522.1 + 48, with 24 hours, and to the columns, 540 + 48, with 12 hours.
-- With coins it is 89 + 10 + 20 + 6 + 225 + 12 + 199 + 48.
local LOOT_SIZES = {
  medium = { letters = { 361, 380, 447, 466 }, coins = { 391, 410, 507, 526 }, heights = { 392, 412 } },
  gigantic = { letters = { 571, 588, 704, 743 }, coins = { 609, 648, 824, 863 }, heights = { 578, 612 } },
}
local EGG, PATTERN, UNKNOWN_ITEM = "item:1::::::::20:1491", "item:2::::::::20:1491", "item:3::::::::20:1491"
local LOOTED_AT = 1797854400 -- 21 December 2026

local function playLoot(game, language)
  local window, name = game.loot, "the list of loot"
  local parts, objects
  local function measureList(what, rowCount)
    if objects ~= #game.created then -- there are new rows
      parts, objects = describeLoot(game, window), #game.created
      expectAllKnown(game, window, parts)
    end
    local hasSecond = window.secondLine:IsShown()
    for _, part in ipairs(parts.firstValues) do part.isAtEnd = not hasSecond end
    case.what = ("%s, %s hours%s"):format(what, game.has24Hours and 24 or 12, hasSecond and ", with TSM" or "")
    measure(game, window, parts, name, (rowCount or 0) > 10)
  end

  -- Each amount in either column, for coins, a share and an item with each of its names, from 1 to 1,000 of it
  local lines, count = {}, 1
  local function add(line) table.insert(lines, LOOTED_AT + #lines * 61 .. " " .. line) end
  for index, amount in ipairs(AMOUNTS) do
    add(amount)
    add(amount .. " s")
    for _, item in ipairs({ EGG, PATTERN, UNKNOWN_ITEM }) do
      add(("%.0f %.0f %d %s"):format(amount, AMOUNTS[#AMOUNTS + 1 - index], count, item))
      count = count % 1000 * 10
      add(("%.0f - 1 %s"):format(amount, item))
    end
  end
  for _, item in ipairs({ EGG, PATTERN }) do
    add("0 - 2 " .. item)
    add("0 1234 1 " .. item)
    add("? - 12 " .. item)
    add("x - 1 " .. item)
  end
  local function newSaved(fields, ...)
    local entry = newEntry(gold(88888, 88, 88), "Thornwick", false, nil, ...)
    for key, value in pairs(fields) do entry[key] = value end
    return entry
  end
  local OPEN, DUNGEON = { language.zones[1], 3600 }, { language.zones[2], 3600, "party" }
  local PLUS, VISIT = { language.zones[3], 2400 }, { language.zones[2], 1200, "party" }
  -- Nothing in these is wider than what there is always room for.
  local FEW = { LOOTED_AT .. " 888888", ("%d 8800 88 3 %s"):format(LOOTED_AT, PATTERN) }
  local TWO_DAYS = { LOOTED_AT .. " 5", LOOTED_AT + 3600 * 24 .. " 8888", LOOTED_AT + 3600 * 25 .. " 1 s" }
  local LOADING_LINE = LOOTED_AT .. " ? - 10 " .. UNKNOWN_ITEM

  local sizes = language.name == "English" and LOOT_SIZES[case.size]
  local function expectSize(index)
    if not sizes then return end
    local width = sizes[case.isColorblind and "letters" or "coins"][index]
    local height = sizes.heights[index > 2 and 2 or 1]
    -- At most 1 off, because each part is rounded up by itself.
    if math.abs(window.width - width) > 1 or window.height ~= height then
      table.insert(wrongSizes, ("%s: %g %g instead of %d %d"):format(getCaseName(), window.width, window.height, width,
        height))
    end
  end

  for _, hasTSM in ipairs({ false, true }) do
    game.switchTSM(hasTSM)
    for _, has24Hours in ipairs({ true, false }) do
      game.has24Hours = has24Hours
      local sizeCase = (hasTSM and 2 or 0) + (has24Hours and 1 or 2)

      -- The running session. Every state with a line of the usual width, and those without one, has the same size.
      local function newLoot(isRunning, fields)
        local session = newSession(3600, isRunning, fields)
        session.startedAt, session.lines = LOOTED_AT, session.lines or FEW
        session.listed = session.coins + session.items
        return session
      end
      for what, session in pairs({
        ["running"] = newLoot(true, { coins = 888888 }),
        ["paused, and TSM was off"] = newLoot(false, { items = 888888, secondMore = 5, secondMissed = true }),
        ["just started"] = newLoot(true, { lines = {} }),
        ["cut"] = newLoot(true, { coins = 1, isCut = true }),
        ["running during the update"] = newLoot(true, { coins = 5, isUnlisted = true }),
        ["only loot from before the update"] = newLoot(false, { coins = 5, isUnlisted = true, lines = {} }),
        ["loading"] = newLoot(true, { coins = 88, lines = { LOADING_LINE },
          waiting = { ["|H" .. UNKNOWN_ITEM .. "|h"] = 10 } }),
        ["two days"] = newLoot(true, { coins = 8894, lines = TWO_DAYS }),
      }) do
        game.playSessions(session)
        game.openLoot()
        measureList(what)
        expectSize(sizeCase)
      end
      for _, amount in ipairs(AMOUNTS) do
        game.playSessions(newLoot(true, { items = amount, secondMore = 1234567 }))
        game.openLoot()
        measureList("a sum of " .. amount)
      end
      -- What waits while the player reads. Four digits only once for each language, because each one is looted here.
      local isLongest = case.size == "gigantic" and hasTSM and has24Hours
      game.playSessions(newLoot(true, { items = gold(88888, 88, 88), lines = { unpack(lines) } }))
      game.openLoot()
      window.list.scroll(5)
      for index = 1, isLongest and 1000 or 3 do
        game.lootCoins()
        if index <= 3 or index == 1000 then
          measureList(index .. " new", #lines)
          assert(parts.newWord:IsVisible() and parts.newWord.text == index .. " new", "nothing waits")
        end
      end
      game.playSessions(newSession(30))
      game.press(game.tracker.resetButton)
      game.openLoot()
      measureList("no session")
      expectSize(sizeCase)

      -- Saved sessions
      for what, entry in pairs({
        ["saved, incomplete"] = newSaved({ lines = FEW, isIncomplete = true, secondMore = 5 }, OPEN),
        ["saved, in a dungeon"] = newSaved({ lines = FEW, isIncomplete = true, secondMore = 5, isCut = true },
          DUNGEON),
        ["saved, with a dungeon"] = newSaved({ lines = FEW, secondMore = 5, secondMissed = true }, PLUS, VISIT),
        ["saved, its price never came"] = newSaved({ lines = { LOADING_LINE }, secondMore = 0 }, OPEN),
        ["saved before the update"] = newSaved({}, DUNGEON),
        ["dropped"] = newSaved({ isDropped = true, secondMore = 5, secondMissed = true }, PLUS, VISIT),
      }) do
        game.openLoot(entry)
        measureList(what)
      end
      game.openLoot(newSaved({ lines = lines, secondMore = 5 }, OPEN))
      for step = 0, #lines - 10, 10 do
        measureList("scrolled by " .. step, #lines)
        window.list.scroll(10)
      end
      for index, row in ipairs(window.list.getRows()) do
        row.scripts.OnEnter(row)
        measureList("pointing at line " .. index, #lines)
        row.scripts.OnLeave(row)
      end
    end
  end
  game.switchTSM(false)
  game.closeLoot()
end

for _, language in ipairs(LANGUAGES) do
  local game, plain = newGame(language), newGame(language, true)
  for _, size in ipairs(SIZES) do
    for _, isColorblind in ipairs({ false, true }) do
      for _, of in ipairs({ game, plain }) do
        of.setColorblind(isColorblind)
        of.setSize(size)
      end
      case = { language = language.name, size = size, isColorblind = isColorblind }
      playTrackers(game, plain, language)
      playHistories(game, language)
      playLoot(game, language)
    end
  end
end

if #faultNames > 0 then
  table.sort(faultNames)
  local lines = {}
  for index, name in ipairs(faultNames) do
    local fault = faults[name]
    lines[index] = ("%s: %.2f free, at least %.2f are needed, in %d cases. The worst: %s"):format(name, fault.distance,
      fault.least, fault.count, fault.case)
  end
  for _, line in ipairs(wrongSizes) do table.insert(lines, "the size of the list of loot, " .. line) end
  error(("%d pairs are too near in %d cases:\n%s"):format(#faultNames, caseCount, table.concat(lines, "\n")), 0)
end
assert(#wrongSizes == 0, "the size of the list of loot:\n" .. table.concat(wrongSizes, "\n"))
print(("window_spacing_test: ok, %d cases"):format(caseCount))
