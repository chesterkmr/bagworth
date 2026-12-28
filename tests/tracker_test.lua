-- Run from the repo root: luajit tests/tracker_test.lua
-- Loads the files of Baggregate.toc, except Bags.lua, with stand-ins for the game's functions, plays logging in
-- and out, the clock, the loot, the way through several zones, the mouse and the settings, and looks at what the
-- tracker window shows and what Reset saves. What the TOC lets the game save is copied from one login to the next. The
-- stand-ins stop the test at any global name they do not have. The second value of a session is checked twice: by what
-- is saved, and by what the window shows.

local standIns = dofile("tests/own_frames.lua")
local strict = standIns.strict
local toc = standIns.readToc()

local SCREEN_WIDTH, SCREEN_HEIGHT = 1600, 900
local SIZE = "252 254" -- of the window, from the build sheet
-- 352 is from the build sheet. At 200% the three buttons are the widest part, with the letters of this test.
local SIZE_AT_200 = 32 + 324 .. " 352"
local FIRST_CORNER = "16 577" -- 16 from the left, in the middle: 900 / 2 + 254 / 2
local LETTER_WIDTH = 0.5 -- of the height of the font

-- Of the game's fonts at the normal Text Size
local FONT_HEIGHTS = {
  NumberFontNormalLarge = 16, GameFontNormal = 12, GameFontHighlight = 12, GameFontHighlightOutline = 12,
  GameFontHighlightSmall = 10, GameFontDisable = 12, NumberFontNormalRight = 14,
}

local FIRST_MINUTE, INCOMPLETE = "Shown after one minute.", "Some loot could not be counted."
local LAST_SAVED = "Your last session was saved."
local SAVED_LINE = "Baggregate: Your gold session was saved to the history. A new one started in %s." -- in the chat
local SECOND_MISSED = "Auction prices were off for some loot."
local GROUP_SHARE = "Coins include your group share."
local SAVED, TOO_SHORT = "Saved to the history.", "Not saved: under one minute."
local NOTHING_COUNTED = "Not saved: nothing was counted."
local LOADING = "Retrieving item information"
local ONLY_COINS = "Not counted in this language"
local NOTHING = "-- | -- | -- | -- | --"
-- What pointing at the prices from TradeSkillMaster says, letter for letter from texts.md of plain-texts, the credit
-- from the build sheet of name-auction-prices: in the large form, and at the end of the tooltip of the small one
local CREDIT = "Pricing data from TradeSkillMaster (white)\ntradeskillmaster.com (white)"
local AUCTION_HINT = "Auction\nThe market value of your loot, before the auction house takes its cut. (gold)\n"
  .. "Soulbound and gray items, and items without an auction price, count at their vendor price. (gold)\n\n" .. CREDIT
local AUCTION_NOTE = "\n\n"
  .. "Auction is the market value before the auction house cut. Loot without an auction price counts at its vendor "
  .. "price. (gold)\n" .. CREDIT

local ENGLISH, RUSSIAN, KOREAN = standIns.texts.English, standIns.texts.Russian, standIns.texts.Korean
local CLOTH = "|cnIQ1:|Hitem:2589::::::::1:1491:::::::::|h[Linen Cloth]|h|r"
local SWORD = "|cnIQ2:|Hitem:2488::::::::1:1491:::::::::|h[Gladius]|h|r"

local MONDAY = 1797854400 -- 21 December 2026, in seconds since 1970
local TUESDAY = MONDAY + 24 * 3600

local PLAGUELANDS, STRATHOLME = standIns.places.PLAGUELANDS, standIns.places.STRATHOLME
local SCHOLOMANCE = standIns.places.SCHOLOMANCE

-- A message that the game hides. Whoever looks into it gets an error.
local HIDDEN = setmetatable({}, { __index = function() error("the addon looks into a hidden message", 2) end })

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

-- What the game writes to the disk and reads again: other tables with the same values.
local function copy(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for key, member in pairs(value) do result[key] = copy(member) end
  return result
end

local function savedSession(fields)
  local session = { activeSeconds = 0, coins = 0, items = 0, waiting = {}, isIncomplete = false }
  for key, value in pairs(fields) do session[key] = value end
  return { character = { session = session } }
end

-- saved: { character, account }, the two saved tables, scale, the game's Text Size, 1 if left out, zone and instance,
-- where the character is, Duskwood if left out, hasCoins, true for a test that wants coins and not only letters,
-- broken, the name of a function of Earnings.lua that raises an error, neverSplits, true if no dungeon may end a
-- session, and market, a function that gets the addon TradeSkillMaster of standIns.newTSMGlobals before the login.
-- Without it that addon is not installed.
-- now: what GetTime starts at.
-- arrival: "login", "reload", or "loading" for a game that is still behind its first loading screen.
-- texts: texts of the client to use instead of the usual ones.
-- prices: [link] = copper for what the client knows at once. More can arrive later. Every item is Common and never
-- binds, unless game.kinds[link] is { quality, a number of Enum.ItemBind }.
local function newGame(saved, now, arrival, texts, prices)
  local game = { sounds = {}, chat = {}, isColorblind = false, asked = 0, texts = 0 }
  game.prices, game.kinds = prices or {}, {}
  game.scale, game.hasCoins = saved and saved.scale or 1, saved and saved.hasCoins
  game.errors = 0 -- raised by it while the game was calling the addon for an event
  game.player, game.serverTime = "Anna", TUESDAY -- a test can change them at any time, and where the character is
  game.zone, game.instance = saved and saved.zone or "Duskwood", saved and saved.instance
  local tickers, callbacks = {}, {}
  local function getTime() return now end
  local after, callBack = standIns.newAfter(getTime)

  -- Our own frames, with sizes, places and texts that can be measured

  local created, Own, createFrame = standIns.newFrames(game)
  local uiParent = createFrame()
  uiParent:SetSize(SCREEN_WIDTH, SCREEN_HEIGHT)
  local edgesOf = standIns.addPlaces(game, Own, uiParent)

  local getFontInfo, getLineHeight = standIns.addFonts(Own, FONT_HEIGHTS)
  function Own:GetStringHeight() return (getLineHeight(self)) end
  function Own:GetUnboundedStringWidthForText(text)
    return #standIns.dropCoins(text) * self:GetStringHeight() * LETTER_WIDTH
  end

  function Own:SetAlpha(alpha) self.alpha = alpha end
  function Own:SetEnabled(enabled) self.isDisabled = not enabled end
  local setText = Own.SetText
  function Own:SetText(text)
    game.texts = game.texts + 1
    setText(self, text)
  end

  -- Motion: a glide or a fade remembers the amount that the window showed when it began.
  function Own:SetValue(value, interpolation)
    if not interpolation then
      self.motion = nil
    elseif value ~= self.value then
      self.motion = game.total and game.total() or "too early"
    end
    self.value = value
  end
  function Own:SetToTargetValue() self.motion = nil end
  function Own:Restart() self.motion = game.amountIn(self.parent.parent) end
  function Own:Stop() self.motion = nil end
  function Own:SetStatusBarColor(...) self.barColor = table.concat({ ... }, " ") end

  -- Money looks like "3g 40s 15c", in colorblind mode like "3 gold 40 silver 15 copper".
  local function getMoneyString(copper, separatesThousands)
    local units = game.isColorblind and { " gold", " silver", " copper" } or game.hasCoins and standIns.COINS
      or { "g", "s", "c" }
    local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if gold > 0 then
      local digits = tostring(gold)
      if separatesThousands then digits = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "") end
      table.insert(parts, digits .. units[1])
    end
    if silver > 0 then table.insert(parts, silver .. units[2]) end
    if rest > 0 or #parts == 0 then table.insert(parts, rest .. units[3]) end
    return table.concat(parts, " ")
  end

  -- An owner has one callback per event, so a second one ends the first.
  local function registerCallback(_, event, func, owner)
    callbacks[event] = callbacks[event] or {}
    callbacks[event][owner] = func
  end
  local triggerEvent = standIns.newTrigger(callbacks)

  local function newTicker(seconds, callback)
    expectEqual("seconds between two ticks", seconds, 1)
    local ticker = {}
    tickers[ticker] = callback
    function ticker.Cancel() tickers[ticker] = nil end
    return ticker
  end

  local function doNothing() end
  local gold = { r = 1, g = 0.8, b = 0 }
  local tooltipGlobals, tooltip = standIns.newTooltip(gold)
  local slashCommands, specialFrames = {}, {}
  local globals = {
    ipairs = ipairs, pairs = pairs, next = next, type = type, tonumber = tonumber, table = table, math = math,
    CreateFrame = createFrame, UIParent = uiParent, UISpecialFrames = specialFrames, SlashCmdList = slashCommands,
    GetTime = getTime,
    GetServerTime = function() return game.serverTime end,
    GetRealZoneText = function() return game.zone end,
    UnitName = function(unit)
      expectEqual("whose name", unit, "player")
      return game.player, "Realm"
    end,
    C_Timer = { NewTicker = newTicker, After = after },
    ChatFrameUtil = strict("ChatFrameUtil", {
      DisplaySystemMessageInPrimary = function(text) table.insert(game.chat, text) end,
    }),
    issecretvalue = function(value) return value == HIDDEN end,
    PlaySound = function(sound) table.insert(game.sounds, sound) end,
    SOUNDKIT = strict("SOUNDKIT", {
      IG_MAINMENU_OPTION_CHECKBOX_ON = "on", IG_MAINMENU_OPTION_CHECKBOX_OFF = "off", IG_MAINMENU_QUIT = "quit",
    }),
    GetMoneyString = getMoneyString, HOURS_MINUTES_SECONDS = "%.2d:%.2d:%.2d",
    TextSizeManager = strict("TextSizeManager", { GetScale = function() return game.scale end }),
    GetFontInfo = getFontInfo,
    EventRegistry = { RegisterCallback = registerCallback, TriggerEvent = triggerEvent },
    CVarCallbackRegistry = { RegisterCallback = registerCallback },
    COPPER_PER_SILVER = 100, COPPER_PER_GOLD = 10000,
    NORMAL_FONT_COLOR = gold,
    START = "Start", RESET = "Reset", ITEMS = "Items", TOTAL = "Total", SELL_PRICE = "Sell Price",
    RETRIEVING_ITEM_INFO = LOADING, QUEUED_STATUS_SUSPENDED = "Paused",

    -- Only for the price row and the bags
    ContainerFrameCombinedBags = standIns.newBagWindow("bag window", {
      IsVisible = function() return false end, GetLeft = doNothing, GetTop = doNothing,
    }),
    ContainerFrame1 = standIns.newBagWindow("backpack", { IsVisible = function() return false end }),
    NUM_CONTAINER_FRAMES = 0,
    Enum = strict("Enum", {
      ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 },
      AddOnRestrictionType = { Combat = 0 },
      ItemClass = { Key = 13 },
      ItemBind = strict("Enum.ItemBind", { None = 0, OnAcquire = 1, OnEquip = 2, OnUse = 3, Quest = 4 }),
      AddOnEnableState = strict("Enum.AddOnEnableState", { None = 0 }),
      StatusBarInterpolation = { ExponentialEaseOut = 1 }, TooltipDataType = { Item = 0 },
    }),
    C_Item = strict("C_Item", { GetItemClassInfo = standIns.getItemClassInfo }),
    ColorManager = { GetColorDataForItemQuality = function() return gold end },
    NineSliceUtil = { UpdateCornerCropping = doNothing },
    hooksecurefunc = doNothing,
  }
  for quality = 0, 5 do globals["ITEM_QUALITY" .. quality .. "_DESC"] = "Quality " .. quality end
  for name, value in pairs(standIns.newHistoryGlobals(createFrame, game)) do globals[name] = value end
  for name, value in pairs(standIns.newOptionsGlobals(game, createFrame, uiParent)) do globals[name] = value end
  local tsmGlobals, tsm = standIns.newTSMGlobals()
  tsmGlobals.issecretvalue = nil -- the one above knows the hidden message
  for name, value in pairs(tsmGlobals) do globals[name] = value end
  if saved and saved.market then saved.market(tsm) end
  game.tsm = tsm
  local rowGlobals, menu = standIns.newRowGlobals(game, createFrame, uiParent)
  for name, value in pairs(rowGlobals) do globals[name] = value end
  for name, value in pairs(standIns.newButtonGlobals(game)) do globals[name] = value end
  for name, value in pairs((standIns.newSignGlobals())) do globals[name] = value end
  for name, value in pairs(standIns.newXPGlobals()) do globals[name] = value end
  for name, value in pairs(tooltipGlobals) do globals[name] = value end
  for name, text in pairs(ENGLISH) do globals[name] = text end
  for name, text in pairs(texts or {}) do globals[name] = text end

  -- Loading. The saved tables are there only when the files have run, and nothing may ask for them before.

  local writable = standIns.newWritable(toc)
  local environment = strict("_G", globals, writable)
  globals._G = environment
  local ns = { startBagWatch = function(_, callback) callback({}) end, stopBagWatch = doNothing }
  function ns.getVendorPrice(link)
    game.asked = game.asked + 1
    local price = game.prices[link]
    if game.onAsk then game.onAsk(link) end
    if price then return price, unpack(game.kinds[link] or { 1, 0 }) end -- nothing at all while the item loads
  end
  standIns.loadFiles(game, toc, environment, ns, "Bags.lua")
  local broken = saved and saved.broken
  if broken then
    assert(ns[broken], "there is no function " .. broken)
    ns[broken] = function() error("broken by the test") end
  end
  if saved and saved.neverSplits then
    assert(ns.isSplitAt)
    ns.isSplitAt = function() return false end
  end

  function game.fire(event, ...)
    for index = 1, #created do
      local frame = created[index]
      if frame.events[event] then
        if broken then -- the client shows an error and goes on with the next frame
          local isWithoutError, message = pcall(frame.scripts.OnEvent, frame, event, ...)
          if not isWithoutError then
            assert(message:find("broken by the test", 1, true), message)
            game.errors = game.errors + 1
          end
        else
          frame.scripts.OnEvent(frame, event, ...)
        end
      end
    end
  end

  writable.BaggregateDB, writable.BaggregateCharacterDB = true, true
  if toc.account.BaggregateDB then globals.BaggregateDB = copy(saved and saved.account) end
  if toc.character.BaggregateCharacterDB then globals.BaggregateCharacterDB = copy(saved and saved.character) end
  game.fire("ADDON_LOADED", "Baggregate")

  local window = game.BaggregateTracker
  if arrival ~= "loading" then
    game.fire("PLAYER_ENTERING_WORLD", arrival == "login", arrival == "reload")
  end

  -- Logout or reload. Returns what the game has saved.
  function game.leave()
    game.fire("PLAYER_LEAVING_WORLD")
    game.fire("PLAYER_LOGOUT")
    return {
      account = toc.account.BaggregateDB and copy(globals.BaggregateDB),
      character = toc.character.BaggregateCharacterDB and copy(globals.BaggregateCharacterDB),
    }
  end

  -- The session itself, for what only loot can change.
  function game.session() return globals.BaggregateCharacterDB.session end
  -- All sessions in words, the first one first: start in seconds after MONDAY, zone, seconds, copper. Behind "|" the
  -- one that has not ended, with the zone where it has begun
  function game.sessions()
    local lines, status = {}, ns.getGoldStatus()
    for _, entry in ipairs(globals.BaggregateDB.history) do
      table.insert(lines, 1, ("%d %s %g %d%s"):format(entry.startedAt - MONDAY, tostring(entry.zone), entry.seconds,
        entry.copper, entry.isIncomplete and " incomplete" or ""))
    end
    local session = game.session()
    if session then
      table.insert(lines, ("%d %s %g %d%s"):format(session.startedAt - MONDAY, tostring(session.zone), status.seconds,
        session.coins + session.items, status.isPaused and " paused" or ""))
    end
    return table.concat(lines, ", ", 1, session and #lines - 1 or #lines) .. (session and " | " .. lines[#lines] or "")
  end

  function game.entry(place) return globals.BaggregateDB.history[place] end
  -- The lines of the session, or those of the entry at this place of the history. "none" if it has no list
  function game.lines(place)
    local lines = (place and game.entry(place) or game.session()).lines
    return lines and table.concat(lines, "\n") or "none"
  end

  -- What the session, or the entry at this place of the history, has of the second value: how much more it is and
  -- whether some items were counted without it
  function game.second(place)
    local amounts = place and game.entry(place) or game.session()
    return tostring(amounts.secondMore) .. (amounts.secondMissed and ", some missed" or "")
  end
  function game.hasSecondValue() return ns.hasSecondValue() end
  -- What the box on the options page will do with the switch. Returns what is saved of the choice then.
  function game.switchTSM(isOn)
    ns.switchTrackerTSM(isOn)
    return globals.BaggregateCharacterDB.trackerTSM
  end
  function game.isTSMOn() return ns.isTrackerTSMOn(), ns.isTSMOn() end -- in the tracker, in the price row

  function game.savedWindow() return standIns.listFields(globals.BaggregateCharacterDB.trackerWindow) end

  -- The zones of the saved session that was started last
  function game.savedZones() return standIns.listZones(globals.BaggregateDB.history[1].zones) end
  -- The saved sessions from the first to the last: start, zone, character, seconds, copper
  function game.history()
    local lines = {}
    for _, entry in ipairs(globals.BaggregateDB.history) do
      table.insert(lines, table.concat({
        entry.startedAt, tostring(entry.zone), entry.character, entry.seconds, entry.copper,
        entry.isIncomplete and "incomplete" or nil,
      }, " "))
    end
    return table.concat(lines, ", ")
  end

  -- Time

  game.nextFrame = callBack
  function game.pass(seconds)
    now = now + seconds
    if seconds >= 1 then -- longer than any motion
      for _, object in ipairs(created) do object.motion = nil end
    end
  end
  standIns.addTravel(game, created)
  function game.tick()
    for _, callback in pairs(copy(tickers)) do callback() end
  end
  function game.wait(seconds)
    for _ = 1, seconds do
      game.nextFrame()
      game.pass(1)
      game.tick()
    end
  end
  function game.countTickers()
    local count = 0
    for _ in pairs(tickers) do count = count + 1 end
    return count
  end

  -- Loot

  local function format(name, ...) return (texts and texts[name] or ENGLISH[name]):format(...) end
  -- As the game may write them, with the grammar codes still in the text.
  function game.lootCoins(silver, copper)
    local amount = format("SILVER_AMOUNT", silver) .. ", " .. format("COPPER_AMOUNT", copper)
    game.fire("CHAT_MSG_MONEY", format("YOU_LOOT_MONEY", amount), "Anna")
  end
  function game.lootItem(link, count)
    game.fire("CHAT_MSG_LOOT",
      count and format("LOOT_ITEM_SELF_MULTIPLE", link, count) or format("LOOT_ITEM_SELF", link), "Anna")
  end
  function game.shareCoins(silver)
    game.fire("CHAT_MSG_MONEY", format("LOOT_MONEY_SPLIT", format("SILVER_AMOUNT", silver)), "Anna")
  end
  -- Another member of the group loots an item and 10 silver, of which 2 are for the player.
  function game.anotherLoots(link)
    game.fire("CHAT_MSG_LOOT", format("LOOT_ITEM", "Berta", link), "Berta")
    game.fire("CHAT_MSG_MONEY", format("LOOT_MONEY", "Berta", format("SILVER_AMOUNT", 10)), "Berta")
    game.shareCoins(2)
  end
  function game.arrive(link, price)
    game.prices[link] = price
    game.fire("GET_ITEM_INFO_RECEIVED", tonumber(link:match("|Hitem:(%d+)")), true)
  end

  -- What the addon listens to beyond logging in and out
  function game.listens()
    local events = {}
    for _, frame in ipairs(created) do
      for event in pairs(frame.events) do
        local short = event:match("^CHAT_MSG_(%u+)$") or event:match("^GET_(ITEM)_INFO_RECEIVED$")
        if short then table.insert(events, short) end
      end
    end
    table.sort(events)
    return table.concat(events, " ")
  end

  -- The player

  local function find(what, accepts)
    for _, object in ipairs(created) do
      if accepts(object) then return object end
    end
    error("there is no " .. what)
  end

  local function buttonWith(word)
    return find("button " .. word, function(object)
      return object.template == "UIPanelButtonTemplate" and object.text == word
    end)
  end

  -- In which order the game calls the last two handlers is not confirmed, so the button has to be right in both.
  function game.press(word, isClickFirst)
    local button = buttonWith(word)
    assert(button:IsVisible() and not button.isDisabled, word .. " cannot be pressed")
    button.scripts.OnMouseDown(button, "LeftButton")
    if isClickFirst then button.scripts.OnClick(button, "LeftButton", false) end
    button.scripts.OnMouseUp(button, "LeftButton")
    if not isClickFirst then button.scripts.OnClick(button, "LeftButton", false) end
  end

  -- A click on the gear of the price row, which opens its menu
  function game.clickGear()
    assert(ns.priceRow.gear:IsVisible(), "the price row is closed")
    ns.priceRow.gear.pressByGame()
  end
  -- Clicks the gear, then the entry of the gold tracker, and then somewhere else, which closes the menu.
  function game.clickGoldEntry()
    game.clickGear()
    menu.click("Gold tracker")
    menu.close()
  end
  -- How the gold tracker stands in that menu: "checked", "unchecked" or "gone". Without a sound
  function game.goldEntry()
    local sounds = game.sounds
    game.sounds = {}
    game.clickGear()
    local text = menu.read()
    menu.close()
    game.sounds = sounds
    return text:find("[x] Gold tracker", 1, true) and "checked"
      or text:find("[ ] Gold tracker", 1, true) and "unchecked"
      or assert(not text:find("Gold") and "gone")
  end

  function game.close()
    local button = find("X", function(object) return object.template == "UIPanelCloseButtonDefaultAnchors" end)
    assert(button.parent == window and button:IsVisible(), "the X is not on the window")
    button.scripts.OnClick(button, "LeftButton", false)
  end

  function game.clickArrow(word) standIns.clickArrow(window, word) end
  function game.clickPlay() standIns.clickPlay(window) end

  -- The mouse on Reset. A disabled button does not notice that it comes.
  function game.pointAtReset()
    local button = window.resetButton
    if not button.isDisabled then button.scripts.OnEnter(button, true) end
  end
  function game.pointAway() window.resetButton.scripts.OnLeave(window.resetButton, true) end
  -- The mouse on our entry in the game's list of addons at the minimap
  function game.pointAtEntry()
    environment[toc.entry.enter]("Baggregate", standIns.strict("line of the list", {
      IsVisible = function() return true end, UpdateTooltip = false,
      GetLeft = function() return 1150 end, GetRight = function() return 1300 end,
      GetTop = function() return 600 end, GetBottom = function() return 580 end,
      GetEffectiveScale = function() return 1 end,
    }))
  end
  local moveMouse = standIns.newMouse()
  local pointer = standIns.newPointer(created, edgesOf, moveMouse)
  game.nextMouse = pointer.nextFrame -- what the mouse is on by now hears of it
  -- part: "window", "X", "play", "list" for the button in front of Total, "line" or "row" for what says "Auction" in
  -- the large form or, as standIns.clickArrow has it, the word of the arrow. Nothing: away from all.
  function game.pointAt(part)
    if part == "line" or part == "row" then return game.moveTo(part) end
    local parts = { window = window, X = window.closeButton, play = window.playButton, list = game.listButton() }
    pointer.leave()
    moveMouse(part and (parts[part] or window.sizeButton[part .. "Button"]))
  end
  game.takeTooltip, game.tooltip, game.updateTooltip = tooltip.take, tooltip.read, tooltip.update
  function game.countTooltips() return tooltip.takenCount end
  -- How large the client tells the tooltip, whatever is in it
  function game.sizeTooltip(width, height) tooltip.width, tooltip.height = width, height end
  -- Whether the player sees all of the tooltip and all of this window, the tracker if left out: "beside", or "over" if
  -- the tooltip covers a part. Stops the test if a part of it is not on the screen.
  function game.lookAtTooltip(frame)
    local left, right, top, bottom = tooltip.see(edgesOf, uiParent)
    assert(left >= 0 and bottom >= 0 and right <= uiParent.width and top <= uiParent.height - 25,
      "a part of the tooltip is not on the screen")
    local ownLeft, ownRight, ownTop, ownBottom = edgesOf(frame or window)
    return left < ownRight and right > ownLeft and bottom < ownTop and top > ownBottom and "over" or "beside"
  end
  -- Gives a frame a tooltip with the word "Hint" that hangs on the frame itself. places, delay: as the addon takes them
  function game.addHint(frame, places, delay)
    ns.addTooltip(frame, function() return ns.hangTooltip(frame, frame, places) end, function()
      globals.GameTooltip_SetTitle(globals.GameTooltip, "Hint")
    end, nil, delay)
  end
  game.moveMouse = moveMouse
  function game.setScreen(width, height) uiParent:SetSize(width, height) end

  function game.openPlain(...) return standIns.openPlain(ns, ...) end
  function game.hang(...) ns.hangSum(...) end
  function game.seeText(text) return standIns.seeSum(text, edgesOf, getLineHeight) end
  function game.type(text) slashCommands.BAGGREGATE(text) end
  function game.clickMinimap() environment[toc.entry.click]("Baggregate", "LeftButton") end
  function game.toggleSilently() ns.toggleTracker(true) end -- as the menu of the price row does
  -- What the options page does with the switch of the gold tracker. It never makes a sound.
  function game.switch(isOn)
    local sounds = #game.sounds
    ns.switchTracker(isOn)
    expectEqual("sounds of the switch", #game.sounds, sounds)
  end
  function game.showInterface(shown) uiParent:SetShown(shown) end

  -- When the mouse is released, the game picks the anchor. Here it is the lower right corner.
  function game.startDrag(left, top)
    window.scripts.OnDragStart(window, window.dragButton)
    assert(window.isMoving and window.dragButton == "LeftButton", "the window does not follow the mouse")
    window.points = { BOTTOMRIGHT = {
      relativeTo = uiParent, relativePoint = "BOTTOMRIGHT",
      x = left + window.width - uiParent.width, y = top - window.height,
    } }
  end
  function game.drag(left, top)
    game.startDrag(left, top)
    window.scripts.OnDragStop(window)
    assert(not window.isMoving, "the window still follows the mouse")
  end

  -- What the client does before the first loading screen ends, for a window that was dragged before the last logout.
  -- frame: the tracker if left out.
  function game.restorePlace(left, top, frame)
    frame = frame or window
    frame.isPlaced = true
    frame.points = { TOPLEFT = { relativeTo = uiParent, relativePoint = "BOTTOMLEFT", x = left, y = top } }
  end

  -- setting: "scale" or "isColorblind"
  function game.set(setting, value)
    game[setting] = value
    triggerEvent(nil, setting == "scale" and "TextSizeManager.OnTextScaleUpdated" or "colorblindMode")
    local event = setting == "scale" and "Baggregate.TextSize" or "colorblindMode"
    local count = 0
    for _ in pairs(callbacks[event]) do count = count + 1 end
    expectEqual("windows that listen to " .. event, count, setting == "scale" and 6 or 4)
  end
  -- What the options page does with the Text Size of our windows. nil for the game's.
  function game.choose(textSize)
    globals.BaggregateDB.textSize = textSize
    ns.applyTextSize()
  end

  -- How high the text of a button is while nothing happens to it, while the player points at it and while it is gray.
  -- All our buttons get their fonts in the same place.
  function game.buttonTexts()
    local button, heights = window.mainButton, {}
    for index, font in ipairs({ button.Text.font, button.highlightFont, button.disabledFont }) do
      heights[index] = (getLineHeight({ font = font }))
    end
    return table.concat(heights, " ")
  end

  -- What the window shows

  local function rowOf(name)
    return find("row " .. name, function(object)
      return object.text == name and object.parent.copper and object.parent.parent == window.body
    end).parent
  end
  local function smallTextIn(parent)
    return find("small text", function(object)
      return object.font == "BaggregateFontHighlightSmall" and object.parent == parent
    end)
  end
  local coins, items, total = rowOf("Coins"), rowOf(globals.ITEMS), rowOf(globals.TOTAL)
  local secondLine, secondRow = window.secondLine, rowOf("Auction")
  local clock = find("clock", function(object)
    return object.font == "BaggregateFontNumber" and object.parent.parent == window.content
      and not object.parent.copper
  end)
  local pausedText = find("word in the bar", function(object)
    return object.text == globals.QUEUED_STATUS_SUSPENDED and object.parent.edge
  end)
  local listButton = find("list button", function(object)
    return object.frameType == "Button" and object.parent == total
  end)
  function game.listButton() return listButton end
  -- Moves the mouse to a place of the window, where whatever lies on top hears of it. what: "word" or "sum" of the line
  -- below the number, "line" for its middle, "row" for that of the row below Total, "row name" or "row copper" in it,
  -- "clock" or "Total". right, down: from the middle of that
  function game.moveTo(what, right, down)
    pointer.move(({ word = secondLine.name, sum = secondLine.sum, line = secondLine, row = secondRow, clock = clock,
      ["row name"] = secondRow.name, ["row copper"] = secondRow.copper, Total = total.name })[what], right, down)
  end
  -- Whether a click or a drag where the mouse is goes to the window itself
  function game.reachesWindow() return pointer.find(true) == window end
  -- The strips in sight: left, top, width and height of each, from the upper left corner of the window. "" for none.
  -- The letters on one have to lie above it.
  function game.strips()
    local strips = {}
    for _, object in ipairs(created) do
      if object.alpha == 0.2 and object.covers and object:IsVisible() then
        local left, right, top, bottom = edgesOf(object)
        table.insert(strips, ("%g %g %g %g"):format(left - window:GetLeft(), window:GetTop() - top, right - left,
          top - bottom))
        local count = 0
        for _, text in ipairs(created) do
          if text.font and (text.text or "") ~= "" and text.points and text:IsVisible() then
            local textLeft, textRight, textTop, textBottom = edgesOf(text)
            if textLeft < right and textRight > left and textBottom < top and textTop > bottom then
              count = count + 1
              assert(text.parent:GetFrameLevel() > object:GetFrameLevel(), "the strip can hide " .. text.text)
            end
          end
        end
        assert(count > 0, "a strip without letters")
      end
    end
    return table.concat(strips, ", ")
  end
  local bars = {}
  for _, object in ipairs(created) do
    if object.edge and object.parent.parent == window.body then table.insert(bars, object) end
  end

  local function amountOf(row)
    local parts = {}
    for _, coin in ipairs({ "gold", "silver", "copper" }) do
      if row[coin].text ~= "" then table.insert(parts, row[coin].text) end
    end
    return table.concat(parts, " ")
  end

  -- What the window shows of the second value: the sum in its line, and in the large form also that in its row. "none"
  -- if there is nothing of it.
  function game.shown()
    if not secondLine:IsVisible() then
      assert(not secondRow:IsVisible(), "the row of the second value without its line")
      return "none"
    end
    expectEqual("the word in the line", secondLine.name.text, "Auction")
    expectEqual("alpha of the line", secondLine.sum.alpha, window.number.alpha)
    expectEqual("the row in the large form only", secondRow:IsVisible(), window.body:IsVisible())
    if not secondRow:IsVisible() then return secondLine.sum.text end
    for _, coin in ipairs({ "gold", "silver", "copper" }) do
      expectEqual("alpha of the row", secondRow[coin].alpha, window.number.alpha)
    end
    return secondLine.sum.text .. " | " .. amountOf(secondRow)
  end
  -- The upper edge from that of the window and the height, of the line and of the last two rows
  function game.secondPlaces()
    local places = {}
    for index, object in ipairs({ secondLine, total, secondRow }) do
      local _, _, top, bottom = edgesOf(object)
      places[index] = ("%g %g"):format(window:GetTop() - top, top - bottom)
    end
    return table.concat(places, ", ")
  end
  -- Whether one of our windows says something about auction prices, seen or not. A hidden part says nothing.
  function game.saysAuction(frame)
    local function isIn(object) return object ~= nil and (object == frame or isIn(object.parent)) end
    for _, object in ipairs(created) do
      if object.text and object.text:find("Auction") and object:IsVisible() and isIn(object) then return true end
    end
    return false
  end

  function game.total() return amountOf(total) end
  function game.amountIn(row) return row.name.text .. " " .. amountOf(row) end

  -- The rows that light up and the parts of the bar that glide, with the amount shown when that began
  function game.motion()
    local motions = {}
    for _, object in ipairs(created) do
      if object.motion then
        table.insert(motions, (object.edge and "bar " or "") .. object.motion)
      end
    end
    return table.concat(motions, ", ")
  end

  function game.isOpen() return window:IsVisible() end

  -- Gold per hour, time, coins, items, Total
  function game.values()
    assert(game.isOpen(), "the window is closed")
    assert(not window.smallBody:IsVisible(), "parts of the small form in the large one")
    return table.concat({ window.number.text, clock.text, amountOf(coins), amountOf(items), amountOf(total) }, " | ")
  end

  -- The note line, the line under Items, the word on the first button
  function game.words()
    return table.concat({ smallTextIn(window.body).text, smallTextIn(items).text, game.mainWord() }, " | ")
  end
  function game.mainWord()
    return find("first button", function(object)
      return object.template == "UIPanelButtonTemplate" and object.parent == window.body
    end).text
  end

  -- Everything that is not a text, in words
  function game.signs()
    local signs = {}
    local function add(isTrue, word)
      if isTrue then table.insert(signs, word) end
    end
    add(window.light:IsVisible(), "light")
    add(pausedText:IsVisible(), "Paused")
    local bright, dark = "1 0.8 0, 0.7 0.7 0.7", "0.32 0.256 0, 0.224 0.224 0.224"
    local colors = bars[1].barColor .. ", " .. bars[2].barColor
    assert(colors == bright or colors == dark, "colors of the bars: " .. colors)
    add(colors == dark, "dark bars")
    local alpha = window.number.alpha
    for _, row in ipairs({ items, total }) do
      for _, coin in ipairs({ "gold", "silver", "copper" }) do
        expectEqual("alpha of the amounts", row[coin].alpha, alpha)
      end
    end
    expectEqual("alpha of the coins", coins.copper.alpha, nil)
    assert(alpha == 1 or alpha == 0.65, "alpha of the number")
    add(alpha == 0.65, "dimmed")
    add(buttonWith(globals.RESET).isDisabled, "no Reset")
    return table.concat(signs, ", ")
  end

  -- The right end of both parts of the bar, and whether there is a line between them
  function game.bar()
    assert(#bars == 2 and not bars[2].edge:IsShown(), "the last part has no line")
    return ("%.2f %.2f %s"):format(bars[1].value, bars[2].value, bars[1].edge:IsShown() and "line" or "no line")
  end

  -- See standIns.readSmall and standIns.measureSmall.
  function game.small() return standIns.readSmall(window, created) end
  function game.smallLayout() return standIns.measureSmall(window, edgesOf) end

  -- Where the player sees a part of the window, from its left edge: a sum, or any other text, with its left and right
  -- end and how high its letters are. what: "number", "clock", "paused", or a name and a coin such as "Total gold", or
  -- "word" or "sum" of the line for the second value
  function game.see(what)
    local rows = { Coins = coins, Items = items, Total = total, Auction = secondRow }
    local name, coin = what:match("^(%S+) ?(%S*)$")
    local text = rows[name] and rows[name][coin] or ({ number = window.number, clock = clock,
      paused = window.pausedWord, word = secondLine.name, sum = secondLine.sum })[what]
    local left, right, height = standIns.seeSum(text, edgesOf, getLineHeight)
    return left - window:GetLeft(), right - window:GetLeft(), height
  end

  function game.size() return window.width .. " " .. window.height end
  -- The left and the upper edge of a window that hangs on one point of the screen. frame: the tracker if left out.
  function game.corner(frame)
    frame = frame or window
    local point, anchor = next(frame.points)
    assert(anchor.relativeTo == uiParent and not next(frame.points, point), "the window has another anchor")
    return frame:GetLeft() .. " " .. frame:GetTop()
  end

  -- Size and place of the window and of both buttons
  function game.layout()
    local places = { game.size(), game.corner() }
    for _, word in ipairs({ game.mainWord(), globals.RESET }) do
      local button = buttonWith(word)
      local point, anchor = next(button.points)
      table.insert(places, table.concat({ button.width, button.height, point, anchor.x, anchor.y }, " "))
    end
    return table.concat(places, ", ")
  end

  function game.escapeCloses() return table.concat(specialFrames, " ") end

  return game
end

local function expect(name, game, values, words, signs)
  expectEqual(name .. ", values", game.values(), values)
  expectEqual(name .. ", words", game.words(), words)
  expectEqual(name .. ", signs", game.signs(), signs)
end

-- 00:42:17 with 1 gold 22 silver 35 copper in coins and 2 gold 17 silver 80 copper in items
local FARMED = "1g 22s 35c | 2g 17s 80c | 3g 40s 15c"
local function farmed(fields)
  local saved = savedSession({ activeSeconds = 2537, coins = 12235, items = 21780 })
  for key, value in pairs(fields or {}) do saved.character.session[key] = value end
  return saved
end

-- The states, one after the other

do
  local game = newGame(nil, 1000, "login")
  expectEqual("no session after login: open", game.isOpen(), false)
  game.type("tracker")
  expect("no session", game, NOTHING, " | Sell Price | Start", "no Reset")
  expectEqual("no session, bar", game.bar(), "0.00 0.00 no line")

  game.press("Start")
  expect("start", game, "-- | 00:00:00 | 0c | 0c | 0c", FIRST_MINUTE .. " | Sell Price | Pause", "light")
  expectEqual("start, bar", game.bar(), "0.00 0.00 no line")
  game.wait(40)
  expect("first minute", game, "-- | 00:00:40 | 0c | 0c | 0c", FIRST_MINUTE .. " | Sell Price | Pause", "light")
  game.press("Pause")
  expect("first minute, paused", game, "-- | 00:00:40 | 0c | 0c | 0c", FIRST_MINUTE .. " | Sell Price | Resume",
    "Paused, dark bars")
  game.pass(300)
  game.tick()
  expectEqual("time while paused", game.values(), "-- | 00:00:40 | 0c | 0c | 0c")
  game.press("Resume")
  expect("resume", game, "-- | 00:00:40 | 0c | 0c | 0c", FIRST_MINUTE .. " | Sell Price | Pause", "light")
  game.wait(20)
  expect("the minute is full", game, "0c | 00:01:00 | 0c | 0c | 0c", " | Sell Price | Pause", "light")
  game.press("Reset")
  expect("reset while running", game, NOTHING, NOTHING_COUNTED .. " | Sell Price | Start", "no Reset")
  expectEqual("sounds", table.concat(game.sounds, " "), "on on off on off")
  expectEqual("nothing is saved after reset", game.leave().character.session, nil)
end

do
  local game = newGame(farmed(), 1000, "login")
  expect("paused with loot", game, "4g 82s | 00:42:17 | " .. FARMED, " | Sell Price | Resume", "Paused, dark bars")
  expectEqual("paused with loot, bar", game.bar(), "0.36 1.00 line")
  game.press("Resume")
  expect("running with loot", game, "4g 82s | 00:42:17 | " .. FARMED, " | Sell Price | Pause", "light")
  game.press("Pause")
  game.press("Reset")
  expect("reset while paused", game, NOTHING, SAVED .. " | Sell Price | Start", "no Reset")
  expectEqual("reset, bar", game.bar(), "0.00 0.00 no line")
  game.press("Start")
  expectEqual("a new session starts at zero", game.values(), "-- | 00:00:00 | 0c | 0c | 0c")
end

do
  local game = newGame(savedSession({ activeSeconds = 1800, coins = 4005 }), 1000, "login")
  expectEqual("below one gold", game.values(), "80s 10c | 00:30:00 | 40s 5c | 0c | 40s 5c")
  expectEqual("only coins, bar", game.bar(), "1.00 1.00 no line")
  game = newGame(savedSession({ activeSeconds = 1800, items = 1234567889 }), 1000, "login")
  expectEqual("large amounts", game.values(),
    "246,913g 57s | 00:30:00 | 0c | 123,456g 78s 89c | 123,456g 78s 89c")
  expectEqual("only items, bar", game.bar(), "0.00 1.00 no line")
end

-- The clock and the tens of gold per hour

do
  local game = newGame(nil, 1000.3, "login")
  game.type("tracker")
  game.press("Start")
  game.pass(59.9)
  game.tick()
  expect("59.9 seconds", game, "-- | 00:00:59 | 0c | 0c | 0c", FIRST_MINUTE .. " | Sell Price | Pause", "light")
  game.pass(0.2)
  game.tick()
  expect("60.1 seconds", game, "0c | 00:01:00 | 0c | 0c | 0c", " | Sell Price | Pause", "light")
end

do
  local game = newGame(savedSession({ activeSeconds = 100, coins = 10000, runningSince = 7 }), 1000, "reload")
  expectEqual("100 seconds", game.values(), "36g | 00:01:40 | 1g | 0c | 1g")
  game.wait(9)
  expectEqual("109 seconds", game.values(), "36g | 00:01:49 | 1g | 0c | 1g")
  game.wait(1)
  expectEqual("110 seconds", game.values(), "32g 72s | 00:01:50 | 1g | 0c | 1g")
  game.wait(9)
  expectEqual("119 seconds", game.values(), "32g 72s | 00:01:59 | 1g | 0c | 1g")
  game.pass(2.5)
  game.tick()
  expectEqual("a late tick, 121.5 seconds", game.values(), "29g 62s | 00:02:01 | 1g | 0c | 1g")
  game.pass(3)
  game.press("Pause")
  expectEqual("a button between two tens, 124.5 seconds", game.values(), "28g 91s | 00:02:04 | 1g | 0c | 1g")
end

do
  local game = newGame(savedSession({ activeSeconds = 25 * 3600 + 61 }), 1000, "login")
  expectEqual("more than a day", game.values(), "0c | 25:01:01 | 0c | 0c | 0c")
end

-- The ticker

do
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  expectEqual("tickers without a session", game.countTickers(), 0)
  game.press("Start")
  expectEqual("tickers while running", game.countTickers(), 1)
  game.press("Pause")
  expectEqual("tickers while paused", game.countTickers(), 0)
  game.type("tracker")
  game.type("tracker")
  expectEqual("tickers while paused, opened again", game.countTickers(), 0)
  game.press("Resume")
  expectEqual("tickers after resume", game.countTickers(), 1)
  game.set("scale", 2)
  expectEqual("tickers after another text size", game.countTickers(), 1)
  game.type("tracker")
  expectEqual("tickers while closed", game.countTickers(), 0)
  game.pass(75)
  game.type("tracker")
  expectEqual("tickers after opening again", game.countTickers(), 1)
  expectEqual("time went on while closed", game.values(), "0c | 00:01:15 | 0c | 0c | 0c")
  game.wait(1)
  expectEqual("the clock moves again", game.values(), "0c | 00:01:16 | 0c | 0c | 0c")
  game.press("Reset")
  expectEqual("tickers after reset", game.countTickers(), 0)
end

-- Logout, reload and loading screens. What GetTime says starts anew, below or above the saved value.

for _, later in ipairs({ 3, 500000 }) do
  local at = ", GetTime from " .. later
  local game = newGame(farmed({ activeSeconds = 2500 }), 9000, "login")
  game.press("Resume")
  game.wait(20)
  local saved = game.leave()

  game = newGame(saved, later, "login")
  expect("login" .. at, game, "4g 85s | 00:42:00 | " .. FARMED, " | Sell Price | Resume", "Paused, dark bars")
  expectEqual("opening by itself has no sound", #game.sounds, 0)
  game.pass(100)
  game.press("Resume")
  game.wait(17)
  game.press("Pause")
  expectEqual("resumed after login" .. at, game.values(), "4g 82s | 00:42:17 | " .. FARMED)

  game = newGame(saved, later, "reload")
  expect("reload while running" .. at, game, "4g 85s | 00:42:00 | " .. FARMED, " | Sell Price | Pause", "light")
  game.wait(17)
  game.press("Pause")
  expectEqual("the clock goes on after a reload" .. at, game.values(), "4g 82s | 00:42:17 | " .. FARMED)

  game = newGame(game.leave(), later, "reload")
  game.pass(50)
  expect("reload while paused" .. at, game, "4g 82s | 00:42:17 | " .. FARMED, " | Sell Price | Resume",
    "Paused, dark bars")
end

do
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  game.press("Start")
  game.wait(30)
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  game.wait(40)
  expect("a loading screen on the way", game, "0c | 00:01:10 | 0c | 0c | 0c", " | Sell Price | Pause", "light")
  game.type("tracker")
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  expectEqual("a loading screen opens the window", game.isOpen(), false)

  local saved = game.leave()
  local names = {}
  for name in pairs(saved.account) do table.insert(names, name) end
  table.sort(names)
  expectEqual("saved for the whole account", table.concat(names, " "), "history xpHistory")
  expectEqual("saved for the character", saved.character.session.activeSeconds, 70)

  game = newGame({ account = saved.account }, 1000, "login")
  expectEqual("another character: open", game.isOpen(), false)
  game.type("tracker")
  expectEqual("another character", game.values(), NOTHING)
end

do
  local game = newGame(farmed({ runningSince = 9000 }), 5, "loading")
  game.set("scale", 2)
  local saved = game.leave()
  expectEqual("logout behind the loading screen, seconds", saved.character.session.activeSeconds, 2537)
  expectEqual("logout behind the loading screen, clock", saved.character.session.runningSince, 9000)
end

-- Open or closed, as the player left it

do
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  game.press("Start")
  game.lootCoins(3, 8)
  game.wait(40)
  game.close()
  game = newGame(game.leave(), 5, "reload", nil, { [CLOTH] = 13 })
  expectEqual("closed while running, open after a reload", game.isOpen(), false)
  expectEqual("closed while running, raised after a reload", game.raised, nil)
  game.lootCoins(2, 0)
  game.lootItem(CLOTH, 2)
  game.wait(50)
  game.type("tracker")
  expect("the session went on behind the closed window", game, "2g 13s | 00:01:30 | 5s 8c | 26c | 5s 34c",
    " | Sell Price | Pause", "light")
end

for _, arrival in ipairs({ "login", "reload" }) do
  local at = ", after a " .. arrival
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  game = newGame(game.leave(), 1000, arrival)
  expect("left open without a session" .. at, game, NOTHING, " | Sell Price | Start", "no Reset")
  expectEqual("left open without a session, corner" .. at, game.corner(), FIRST_CORNER)
  expectEqual("left open without a session, sounds" .. at, #game.sounds, 0)
  game.press("Start")
  game.press("Pause")
  game = newGame(game.leave(), 1000, arrival)
  expectEqual("left open with a session" .. at, game.values(), "-- | 00:00:00 | 0c | 0c | 0c")
  game.close()
  game = newGame(game.leave(), 1000, arrival)
  expectEqual("left closed with a session" .. at, game.isOpen(), false)
  game.type("tracker")
  game.press("Reset")
  game.close()
  game = newGame(game.leave(), 1000, arrival)
  expectEqual("left closed without a session" .. at, game.isOpen(), false)
end

-- The first login after the update, also with a table that is none. The window opens if there is a usable session.
for _, window in ipairs({ "missing", "text", 5, true }) do
  for name, session in pairs({ usable = farmed().character.session, missing = false, damaged = { coins = 5 } }) do
    for _, arrival in ipairs({ "login", "reload" }) do
      local at = (", window %s, session %s, %s"):format(tostring(window), name, arrival)
      local isOpen = name == "usable"
      local game = newGame({ character = {
        session = session or nil, trackerWindow = window ~= "missing" and window or nil,
      } }, 1000, arrival)
      expectEqual("open after the update" .. at, game.isOpen(), isOpen)
      expectEqual("saved after the update" .. at, game.savedWindow(), "isOpen " .. tostring(isOpen))
      game = newGame(game.leave(), 1000, arrival)
      expectEqual("open the next time" .. at, game.isOpen(), isOpen)
      game.type("tracker")
      game = newGame(game.leave(), 1000, arrival)
      expectEqual("open after the player has changed it" .. at, game.isOpen(), not isOpen)
    end
  end
end
for _, case in ipairs({ { {}, false }, { { isOpen = "text" }, true }, { { isOpen = {} }, true } }) do
  local saved = farmed()
  saved.character.trackerWindow = case[1]
  local game = newGame(saved, 1000, "login")
  expectEqual("open with a damaged field", game.isOpen(), case[2])
  game.type("tracker")
  expectEqual("saved over a damaged field", game.savedWindow(), "isOpen " .. tostring(not case[2]))
end

do
  local game = newGame(farmed(), 1000, "login")
  game.close()
  local first = game.leave()
  game = newGame({ account = first.account }, 1000, "login")
  game.type("tracker")
  local second = game.leave()
  for name, case in pairs({ first = { first, false }, second = { second, true } }) do
    game = newGame({ account = second.account, character = case[1].character }, 1000, "login")
    expectEqual("two characters, open for the " .. name, game.isOpen(), case[2])
  end
end

-- What the player did not do is not saved, and a loading screen opens and closes nothing.
for _, isOpen in ipairs({ true, false }) do
  local at = isOpen and ", window open" or ", window closed"
  local game = newGame(farmed(), 1000, "login")
  if not isOpen then game.close() end
  game.raised = nil
  local function expectSame(name)
    expectEqual("open after " .. name .. at, game.BaggregateTracker:IsShown(), isOpen)
    expectEqual("saved after " .. name .. at, game.savedWindow(), "isOpen " .. tostring(isOpen))
  end
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  expectSame("a loading screen")
  game.showInterface(false)
  expectSame("hiding the interface")
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  expectSame("a loading screen without the interface")
  game.showInterface(true)
  expectSame("showing the interface")
  expectEqual("raised by any of them" .. at, game.raised, nil)
  game.showInterface(false)
  expectEqual("logged out while the interface was hidden" .. at, newGame(game.leave(), 1000, "login").isOpen(), isOpen)
end

-- Every way to close and to open it
for name, act in pairs({
  ["the menu of the gear"] = function(game) game.clickGoldEntry() end,
  ["the command"] = function(game) game.type("tracker") end,
  ["the X"] = function(game)
    if game.isOpen() then game.close() else game.type("tracker") end
  end,
  ["the command while the interface is hidden"] = function(game)
    game.showInterface(false)
    game.type("tracker")
    game.showInterface(true)
  end,
}) do
  local game = newGame(farmed(), 1000, "login")
  game.type("")
  for _, isOpen in ipairs({ false, true }) do
    act(game)
    expectEqual("open after " .. name, game.isOpen(), isOpen)
    expectEqual("saved after " .. name, game.savedWindow(), "isOpen " .. tostring(isOpen))
  end
  act(game)
  expectEqual("open after a login after " .. name, newGame(game.leave(), 1000, "login").isOpen(), false)
end

-- An error while the window opens, here because the client has no Text Size, does not change what the player wanted.
do
  local game = newGame(farmed(), 1000, "loading")
  game.scale = nil
  expectEqual("opening by itself with an error works", pcall(game.fire, "PLAYER_ENTERING_WORLD", true, false), false)
  expectEqual("saved after an error at login", game.savedWindow(), "isOpen true")
  game = newGame(nil, 1000, "login")
  game.scale = nil
  expectEqual("opening with an error works", pcall(game.type, "tracker"), false)
  expectEqual("saved after an error at the command", game.savedWindow(), "isOpen true")
end

-- Text Size, colorblind mode and the place of the window

do
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  expectEqual("size", game.size(), SIZE)
  expectEqual("first place", game.corner(), FIRST_CORNER)

  for _, corner in ipairs({ FIRST_CORNER, "1000 400" }) do
    if corner ~= FIRST_CORNER then game.drag(1000, 400) end
    local at = ", window at " .. corner
    expectEqual("before the change" .. at, game.corner(), corner)

    game.set("scale", 2)
    expectEqual("size at 200%" .. at, game.size(), SIZE_AT_200)
    expectEqual("corner at 200%" .. at, game.corner(), corner)
    game.close()
    game.set("scale", 1)
    game.type("tracker")
    expectEqual("size after a change while closed" .. at, game.size(), SIZE)
    expectEqual("corner after a change while closed" .. at, game.corner(), corner)

    game.press("Start")
    game.set("isColorblind", true)
    expectEqual("colorblind mode" .. at, game.values(), "-- | 00:00:00 | 0 copper | 0 copper | 0 copper")
    assert(game.size() ~= SIZE, "words need more room than icons")
    expectEqual("corner in colorblind mode" .. at, game.corner(), corner)
    game.close()
    game.set("isColorblind", false)
    expectEqual("tickers after a change while closed", game.countTickers(), 0)
    game.type("tracker")
    expectEqual("size after colorblind mode ended while closed" .. at, game.size(), SIZE)
    expectEqual("corner after colorblind mode ended while closed" .. at, game.corner(), corner)
    expectEqual("money after colorblind mode" .. at, game.values(), "-- | 00:00:00 | 0c | 0c | 0c")
    game.press("Reset")
  end

  game.startDrag(700, 500)
  game.type("tracker")
  expectEqual("closed in the middle of a drag, moving", game.BaggregateTracker.isMoving, false)
  game.set("scale", 2)
  game.type("tracker")
  expectEqual("the corner stays where the drag has ended", game.corner(), "700 500")
end

-- Beside another window of the addon, here a plain one of the size of the XP tracker. Its upper edge is 616.5 high.
do
  local plainCorner, besideIt = "16 616.5", "276 616.5"
  local game = newGame(nil, 1000, "login")
  local plain = game.openPlain(252, 333)
  expectEqual("raised first", game.raised, plain)
  game.type("tracker")
  expectEqual("the XP tracker was opened first", game.corner(), besideIt)
  expectEqual("raised second", game.raised, game.BaggregateTracker)
  expectEqual("the XP tracker does not move", game.corner(plain), plainCorner)
  plain:Hide()
  expectEqual("an open tracker does not move", game.corner(), besideIt)
  game.type("tracker")
  game.type("tracker")
  expectEqual("the place at the edge is free again", game.corner(), FIRST_CORNER)

  expectEqual("opened by itself, alone", newGame(farmed(), 1000, "login").corner(), FIRST_CORNER)
  game = newGame(farmed(), 1000, "loading")
  game.openPlain(252, 333)
  game.fire("PLAYER_ENTERING_WORLD", true, false)
  expectEqual("opened by itself, beside the XP tracker", game.corner(), besideIt)
  expectEqual("opened by itself, raised", game.raised, game.BaggregateTracker)

  game = newGame(farmed(), 1000, "loading")
  game.restorePlace(100, 600)
  plain = game.openPlain(252, 333)
  expectEqual("a dragged window that is hidden is not in the way", game.corner(plain), plainCorner)
  game.fire("PLAYER_ENTERING_WORLD", true, false)
  expectEqual("dragged before the update", game.corner(), "100 600")
  expectEqual("dragged before the update, raised", game.raised, game.BaggregateTracker)
end

-- Both trackers were left open. The gold tracker opens first, when the XP tracker is not in sight yet.
for _, arrival in ipairs({ "login", "reload" }) do
  for _, session in ipairs({ false, farmed().character.session }) do
    local at = (", %s session, after a %s"):format(session and "with a" or "without a", arrival)
    -- goldPlace, xpPlace: { left, top } of a window that was dragged
    local function expectCorners(name, goldPlace, xpPlace, gold, xp)
      local game = newGame({ character = {
        session = session or nil, trackerWindow = { isOpen = true }, xpWindow = { isOpen = true },
      } }, 1000, "loading")
      if goldPlace then game.restorePlace(goldPlace[1], goldPlace[2]) end
      if xpPlace then game.restorePlace(xpPlace[1], xpPlace[2], game.BaggregateXP) end
      game.fire("PLAYER_ENTERING_WORLD", arrival == "login", arrival == "reload")
      expectEqual(name .. ", gold tracker" .. at, game.corner(), gold)
      expectEqual(name .. ", XP tracker" .. at, game.corner(game.BaggregateXP), xp)
      expectEqual(name .. ", raised" .. at, game.raised, game.BaggregateXP)
    end
    expectCorners("none dragged", nil, nil, FIRST_CORNER, "276 577")
    -- The XP tracker is 301 wide, because this test counts the grammar codes in its texts as letters.
    expectCorners("XP dragged to the place of gold", nil, { 20, 550 }, "329 550", "20 550")
    expectCorners("XP dragged elsewhere", nil, { 1000, 550 }, FIRST_CORNER, "1000 550")
    expectCorners("gold dragged to the place of XP", { 20, 550 }, nil, "20 550", "280 550")
    expectCorners("both dragged, one over the other", { 30, 560 }, { 20, 550 }, "30 560", "20 550")
  end
end

do
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  local layout = game.layout()
  for _, word in ipairs({ "Start", "Pause", "Resume" }) do
    game.press(word)
    expectEqual("size and places after " .. word, game.layout(), layout)
  end
  game.session().items = 1234567889
  game.session().waiting.link = 1
  game.session().isIncomplete = true
  game.wait(1)
  expect("large amounts and both notes", game, "-- | 00:00:01 | 0c | 123,456g 78s 89c | 123,456g 78s 89c",
    INCOMPLETE .. " | " .. LOADING .. " | Pause", "light, dimmed")
  expectEqual("size and places with large amounts and both notes", game.layout(), layout)
  game.press("Reset")
  expectEqual("size and places after Reset", game.layout(), layout)
end

-- Sums with coins, which the client draws wider and further right than it tells. All numbers from the sheet of
-- extend-gold-tracker. The content begins 18 from the left edge of the window and ends 14 before the right one.
local function expectNear(name, actual, expected)
  assert(math.abs(actual - expected) < 1e-6, ("%s: expected %g, got %g"):format(name, expected, actual))
end

-- "The middle of the window" and "Coins at the end of a row"
for _, scale in ipairs({ 1, 2 }) do
  for _, isColorblind in ipairs({ false, true }) do
    local at = (", Text Size %d, %s"):format(scale, isColorblind and "letters" or "coins")
    local saved = farmed()
    saved.scale, saved.hasCoins = scale, true
    local game = newGame(saved, 1000, "login")
    game.set("isColorblind", isColorblind)
    local function look(name)
      local width = game.BaggregateTracker.width
      local left, right = game.see("number")
      expectNear("middle of the number" .. name .. at, (left + right) / 2, (18 + width - 14) / 2)
      for _, row in ipairs({ "Coins", "Items", "Total" }) do
        local lastLeft, lastRight = game.see(row .. " copper")
        expectNear("end of " .. row .. name .. at, lastRight, width - 14)
        local _, silverRight = game.see(row .. " silver")
        assert(lastLeft - silverRight >= 8, "the coins of " .. row .. name .. at)
      end
    end
    look(", three columns")
    game.press("Resume")
    game.lootCoins(77, 65) -- so that Coins has two coins, and copper is empty: 1g 22s 35c and 77s 65c are 2g
    expectEqual("full gold" .. at, standIns.dropCoins(game.values()):match("| ([^|]+) | [^|]+ | [^|]+$"),
      isColorblind and "2 gold" or "2g")
    game.press("Reset")
    look(", no session") -- "--", which has no coin
  end
end

-- One text gets another number of coins, and hangs anew each time.
do
  local game = newGame({ hasCoins = true }, 1000, "login")
  local frame = game.openPlain(200, 100)
  local text = frame.number
  text:SetFontHeight(30) -- so each coin counts 4 further right and 2.8 wider
  for point, edge in pairs({ LEFT = 0, CENTER = 100, RIGHT = 200 }) do
    for _, money in ipairs({
      "1g|TGold|t 2s|TSilver|t 3c|TCopper|t", "5g|TGold|t", "--", "4s|TSilver|t 5c|TCopper|t",
    }) do
      text:ClearAllPoints()
      text:SetText(money)
      game.hang(text, 30, point, frame, point, 0, 0)
      local left, right = game.seeText(text)
      local seen = ({ LEFT = left, CENTER = (left + right) / 2, RIGHT = right })[point] - frame:GetLeft()
      expectNear(money .. " by its " .. point, seen, edge)
    end
  end
end

-- "More than 88,888 gold". A letter of a sum is 14 wide at 200%, and a coin column needs 1.4 x 28 / 15 more. So with
-- "1,234,567g" the row is 24 + 8 + 60 + 16 + 143 + 8 + 45 + 8 + 45 = 357 wide. With "88,888g" the buttons, 324.
do
  local FIFTH = 12345670000 / 5
  local saved = savedSession({ activeSeconds = 7200, coins = 2, runningSince = 7 })
  saved.scale, saved.hasCoins = 2, true
  local function start()
    local game = newGame(saved, 1000, "reload", nil, { [CLOTH] = FIFTH })
    game.drag(500, 600)
    expectEqual("size before", game.size(), SIZE_AT_200)
    return game
  end
  local WIDE = 32 + 357 .. " 352"
  local function expectWide(name, game)
    expectEqual(name .. ", size", game.size(), WIDE)
    expectEqual(name .. ", corner", game.corner(), "500 600")
    expectEqual(name .. ", Total", standIns.dropCoins(game.values()):match("[^|]+$"), " 1,234,567g 2c")
    for _, row in ipairs({ "Items", "Total" }) do -- the names are "Items" and "Total", 60 wide behind the icon
      assert(game.see(row .. " gold") >= 18 + 24 + 8 + 60 + 16, name .. ": the name lies on the gold of " .. row)
    end
    local _, right = game.see("Total copper")
    expectNear(name .. ", end of Total", right, 32 + 357 - 14)
  end

  local game = start()
  game.lootItem(CLOTH, 5)
  expectWide("loot in the large form", game)
  game.press("Reset")
  expectEqual("after Reset, size", game.size(), WIDE)
  game.press("Start")
  expectEqual("after Start, size", game.size(), WIDE)
  game.close()
  game.type("tracker")
  expectEqual("opened again, size", game.size(), SIZE_AT_200)
  expectEqual("opened again, corner", game.corner(), "500 600")

  game = start()
  game.clickArrow("Minimize")
  game.lootItem(CLOTH, 5)
  expectEqual("loot in the small form, size", game.size(), 32 + 357 .. " 122")
  game.clickArrow("Maximize")
  expectWide("loot in the small form", game)

  game = start()
  game.close()
  game.lootItem(CLOTH, 5)
  game.type("tracker")
  expectWide("loot behind the closed window", game)

  -- In the middle of a drag it waits for the next drawing.
  game = start()
  game.startDrag(500, 600)
  game.lootItem(CLOTH, 5)
  expectEqual("loot while the window is dragged, size", game.size(), SIZE_AT_200)
  game.BaggregateTracker.scripts.OnDragStop(game.BaggregateTracker)
  game.wait(10)
  expectWide("loot while the window was dragged", game)
end

-- "Large number in the small form". The button ends 26 behind the beginning of the content, and 8 have to stay free on
-- both sides. "1,234,567g 88s" would be 14 x 24 + 2 x 1.4 x 48 / 15 = 345 wide, and the same amount in Total makes the
-- content 357 wide, see above. So there is room for 357 - 2 x 34 = 289.
do
  local saved = savedSession({ activeSeconds = 3600, coins = 12345678800 })
  saved.scale, saved.hasCoins = 2, true
  local game = newGame(saved, 1000, "login")
  local heights = {}
  for index, word in ipairs({ "Minimize", "Maximize" }) do
    game.clickArrow(word)
    local left, right, height = game.see("number")
    heights[index] = height
    local width = game.BaggregateTracker.width
    assert(left >= 18 + 26 + 8 - 1e-6, "the number reaches the button, after " .. word .. ": " .. left)
    expectNear("middle of the large number, after " .. word, (left + right) / 2, (18 + width - 14) / 2)
    expectNear("height of the large number, after " .. word, height, 48 * 289 / 345)
    expectEqual("size with a large number, after " .. word, game.size(),
      32 + 357 .. (word == "Minimize" and " 122" or " 352"))
  end
  expectEqual("height of the number in both forms", heights[1], heights[2])
  game.press("Reset")
  local _, _, height = game.see("number")
  expectEqual("height of the number after Reset", height, 48)
end

-- "100 hours", in the moment when they are full. A digit is 14 wide at 200%, and "Paused" is so long here, 14 letters
-- of 9, that time and word decide the width: 8 x 14 + 2 x (8 + 126) = 380 before and 14 more afterwards.
for _, isSmall in ipairs({ false, true }) do
  local at = isSmall and ", small" or ", large"
  local height = isSmall and " 122" or " 352"
  local texts = { QUEUED_STATUS_SUSPENDED = "Pausiert jetzt" }
  local saved = savedSession({ activeSeconds = 359998, coins = 10000, runningSince = 7 })
  saved.scale, saved.hasCoins = 2, true
  local game = newGame(saved, 1000, "reload", texts)
  game.drag(500, 600)
  if isSmall then game.clickArrow("Minimize") end
  game.wait(1)
  expectEqual("99:59:59, size" .. at, game.size(), 32 + 380 .. height)
  game.startDrag(500, 600)
  game.wait(1)
  expectEqual("100 hours while the window is dragged, size" .. at, game.size(), 32 + 380 .. height)
  game.BaggregateTracker.scripts.OnDragStop(game.BaggregateTracker)
  game.wait(1)
  expectEqual("100 hours, size" .. at, game.size(), 32 + 394 .. height)
  expectEqual("100 hours, corner" .. at, game.corner(), "500 600")
  if not isSmall then game.clickArrow("Minimize") end
  game.clickPlay()
  expectEqual("100 hours, paused" .. at, standIns.dropCoins(game.small()),
    "99c | 100:00:01 | Pausiert jetzt | play")
  local _, timeRight = game.see("clock")
  assert(game.see("paused") - timeRight >= 8, "the time reaches Paused" .. at)
  local _, pausedRight = game.see("paused")
  assert(pausedRight <= 18 + 394, "Paused stands out over the end" .. at)
  game = newGame({ character = game.leave().character, scale = 2, hasCoins = true }, 1000, "login", texts)
  expectEqual("100 hours, size after a login" .. at, game.size(), 32 + 394 .. " 122")
end

-- In Chinese the small font is 15 high instead of 10. The window has two lines of it.
do
  FONT_HEIGHTS.GameFontHighlightSmall = 15
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  expectEqual("height with a higher small font", game.BaggregateTracker.height, 254 + 2 * 5)
  game.set("scale", 2)
  expectEqual("height with a higher small font at 200%", game.BaggregateTracker.height, 352 + 2 * 10)
  FONT_HEIGHTS.GameFontHighlightSmall = 10
end

-- Each text of the client counts for the width, shown or not. 32: the edges of the window. A text has 100 letters.
for name, expected in pairs({
  START = 32 + (600 + 28) + 8 + (30 + 28) + 16 + (42 + 28), RESET = 32 + (36 + 28) + 8 + (600 + 28) + 16 + (42 + 28),
  HISTORY = 32 + (36 + 28) + 8 + (30 + 28) + 16 + (600 + 28),
  ITEMS = 32 + 24 + 8 + 600 + 16 + 49 + 8 + 21 + 8 + 21, TOTAL = 32 + 24 + 8 + 600 + 16 + 49 + 8 + 21 + 8 + 21,
  SELL_PRICE = 32 + 32 + 500, RETRIEVING_ITEM_INFO = 32 + 32 + 500,
}) do
  local game = newGame(nil, 1000, "login", { [name] = ("x"):rep(100) })
  game.type("tracker")
  expectEqual("width with a long " .. name, game.BaggregateTracker.width, expected)
end

-- The small form. Where it goes on the screen is in tests/xp_test.lua, for both trackers.

local SMALL_SIZE, SMALL_SIZE_AT_200 = "252 84", 32 + 324 .. " 122" -- 84 and 122 are from the build sheet

local function openSmall(...)
  local game = newGame(...)
  if not game.isOpen() then game.type("tracker") end
  game.clickArrow("Minimize")
  return game
end

-- Every state, one after the other. None changes the size or moves anything.
for _, scale in ipairs({ 1, 2 }) do
  local at = ", Text Size " .. scale
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  game.set("scale", scale)
  local largeSize, corner, places = game.size(), game.corner(), game.smallLayout()
  game.clickArrow("Minimize")
  local function expectSmall(name, expected)
    expectEqual("small, " .. name .. at, game.small(), expected)
    expectEqual("small, " .. name .. ", size" .. at, game.size(), scale == 1 and SMALL_SIZE or SMALL_SIZE_AT_200)
    expectEqual("small, " .. name .. ", corner" .. at, game.corner(), corner)
    expectEqual("small, " .. name .. ", places" .. at, game.smallLayout(), places)
  end

  expectSmall("no session", "-- | -- | play")
  game.clickPlay()
  expectSmall("start", "-- | 00:00:00 | pause | light")
  game.wait(40)
  expectSmall("first minute", "-- | 00:00:40 | pause | light")
  game.clickPlay()
  expectSmall("paused", "-- | 00:00:40 | Paused | play")
  expectEqual("small, paused, tickers" .. at, game.countTickers(), 0)
  expectEqual("small, paused, listens to" .. at, game.listens(), "")
  game.pass(300)
  game.clickPlay()
  expectSmall("resumed", "-- | 00:00:40 | pause | light")
  expectEqual("small, resumed, tickers" .. at, game.countTickers(), 1)
  expectEqual("small, resumed, listens to" .. at, game.listens(), "LOOT MONEY")
  game.lootCoins(3, 0)
  game.wait(20)
  expectSmall("the minute is full", "1g 80s | 00:01:00 | pause | light")
  expectEqual("sounds of arrow and play button" .. at, table.concat(game.sounds, " "), "on on on off on")

  game.clickArrow("Maximize")
  expect("large again" .. at, game, "1g 80s | 00:01:00 | 3s | 0c | 3s", " | Sell Price | Pause", "light")
  expectEqual("large again, size" .. at, game.size(), largeSize)
  expectEqual("large again, corner" .. at, game.corner(), corner)
  expectEqual("large again, places" .. at, game.smallLayout(), places)
  expectEqual("sounds after Maximize" .. at, table.concat(game.sounds, " "), "on on on off on on")
  game.press("Reset")
  game.clickArrow("Minimize")
  expectSmall("after Reset", "-- | -- | play")

  -- The box of the title, arrow, X, the box of the clock, "Paused" and play button
  expectEqual("places in the small form" .. at, places, scale == 1
    and "58 1 142 0, 196 -3 28 28, 224 -3 28 28, 100 54 56 16, 164 56 36 12, 12 33 32 32"
    or "58 1 246 0, 300 -3 28 28, 328 -3 28 28, 124 78 112 30, 244 84 54 18, 12 52 32 32")
end

do -- after login, with loot and with a price that is missing
  local game = openSmall(farmed(), 1000, "login")
  expectEqual("small after login", game.small(), "4g 82s | 00:42:17 | Paused | play")
  game = openSmall(farmed({ waiting = { link = 1 }, isIncomplete = true, hasShare = true }), 1000, "login")
  expectEqual("small with every note", game.small(), "4g 82s | 00:42:17 | Paused | play")
  game = openSmall(nil, 1000, "login", KOREAN)
  expectEqual("small with only coins", game.small(), "-- | -- | play")
end

-- The sizes at every Text Size, and with long words for "Paused"
do
  local game = openSmall(nil, 1000, "login")
  game.set("scale", 0.8)
  expectEqual("never lower than the corners of the frame need", game.BaggregateTracker.height, 80)
end
for letters, width in pairs({ [10] = 32 + 324, [20] = 32 + 112 + 2 * (8 + 180) }) do
  local game = newGame(nil, 1000, "login", { QUEUED_STATUS_SUSPENDED = ("x"):rep(letters) })
  game.type("tracker")
  game.set("scale", 2)
  expectEqual(letters .. " letters for Paused, large", game.size(), width .. " 352")
  game.clickArrow("Minimize")
  expectEqual(letters .. " letters for Paused, small", game.size(), width .. " 122")
end

-- Counting goes on as in the large form, but nothing lights up.
do
  local game = openSmall(farmed({ runningSince = 7 }), 1000, "reload", nil, { [CLOTH] = 13 })
  game.lootCoins(3, 0)
  expectEqual("coins while small", game.small(), "4g 86s | 00:42:17 | pause | light")
  game.lootItem(CLOTH, 100)
  expectEqual("an item while small", game.small(), "5g 5s | 00:42:17 | pause | light")
  game.clickArrow("Maximize")
  expectEqual("loot while small, large again", game.values(), "5g 5s | 00:42:17 | 1g 25s 35c | 2g 30s 80c | 3g 56s 15c")
  expectEqual("loot while small, motion", game.motion(), "")

  game.lootCoins(3, 0)
  game.clickArrow("Minimize")
  game.clickArrow("Maximize")
  expectEqual("motion that had begun before", game.motion(), "")

  game.clickArrow("Minimize")
  game.fire("CHAT_MSG_LOOT", HIDDEN)
  game.lootItem(SWORD)
  game.wait(1)
  expectEqual("hidden loot and a missing price while small", game.small(), "5g 9s | 00:42:18 | pause | light")
  game.clickArrow("Maximize")
  expectEqual("their notes after Maximize", game.words(), INCOMPLETE .. " | " .. LOADING .. " | Pause")
  game.clickArrow("Minimize")
  game.arrive(SWORD, 200)
  game.nextFrame()
  expectEqual("a price while small", game.small(), "5g 12s | 00:42:18 | pause | light")
end

-- Another Text Size and colorblind mode while small, open and closed
for name, change in pairs({
  ["200%"] = function(game) game.set("scale", 2) end,
  ["colorblind mode"] = function(game) game.set("isColorblind", true) end,
}) do
  for _, isClosed in ipairs({ false, true }) do
    local at = ", " .. name .. (isClosed and ", window closed" or ", window open")
    -- expected: large when the setting changes
    local game, expected = openSmall(farmed(), 1000, "login"), newGame(farmed(), 1000, "login")
    for _, each in ipairs({ game, expected }) do
      if isClosed then each.close() end
      change(each)
      if isClosed then each.type("tracker") end
    end
    local corner = expected.corner()
    if not isClosed then expectEqual("changed while large, corner" .. at, corner, FIRST_CORNER) end
    expected.clickArrow("Minimize")
    expectEqual("changed while small" .. at, game.small(), expected.small())
    expectEqual("changed while small, size" .. at, game.size(), expected.size())
    expectEqual("changed while small, corner" .. at, game.corner(), corner)
    game.clickArrow("Maximize")
    expected.clickArrow("Maximize")
    expectEqual("changed while small, large again" .. at, game.values(), expected.values())
    expectEqual("changed while small, size of the large form" .. at, game.size(), expected.size())
    expectEqual("changed while small, places of the large form" .. at, game.layout(), expected.layout())
  end
end

-- A Text Size of our own takes the place of the game's. The sizes at 100% and 200% are those that the game's gives.

-- game, ours: both Text Sizes. The game's is there before the login, and so is ours, as it is saved.
local function openAt(game, ours)
  local character = { trackerWindow = { isOpen = true } }
  return newGame({ scale = game, account = { textSize = ours }, character = character }, 1000, "login")
end
-- Size and place of the window and of what is in it, in the large form and in the small one
local function measureForms(game)
  local large = game.size() .. ", " .. game.corner() .. ", " .. game.layout() .. ", " .. game.smallLayout()
  game.clickArrow("Minimize")
  local small = game.size() .. ", " .. game.corner() .. ", " .. game.smallLayout()
  game.clickArrow("Maximize")
  return large .. "\n" .. small
end
local AT_100, AT_200 = measureForms(openAt(1)), measureForms(openAt(2))
assert(AT_100:find(SIZE, 1, true) and AT_100:find("\n" .. SMALL_SIZE, 1, true), "sizes at 100%")
assert(AT_200:find(SIZE_AT_200, 1, true) and AT_200:find("\n" .. SMALL_SIZE_AT_200, 1, true), "sizes at 200%")

for name, case in pairs({
  ["the game at 200%, ours medium"] = { 2, "medium", AT_100 },
  ["the game at 100%, ours gigantic"] = { 1, "gigantic", AT_200 },
  ["a word that nobody knows"] = { 2, "tiny", AT_200 },
  ["a number"] = { 2, 1, AT_200 },
}) do
  expectEqual(name, measureForms(openAt(case[1], case[2])), case[3])
end

for word, heights in pairs({ medium = "12 12 12", gigantic = "24 24 24" }) do
  expectEqual("a button in every state, " .. word, openAt(1, word).buttonTexts(), heights)
end

-- The game's Text Size changes.
do
  local game = openAt(1, "medium")
  game.set("scale", 2)
  expectEqual("the game changes, ours is medium", measureForms(game), AT_100)
  expectEqual("the game has changed, medium after the next login",
    measureForms(openAt(2, game.leave().account.textSize)), AT_100)
  game.choose(nil)
  expectEqual("the game's Text Size again, size", game.size(), SIZE_AT_200)
  game.set("scale", 1)
  expectEqual("the game changes, without ours, size", game.size(), SIZE)
end

-- Ours changes, with the window in both forms, open and closed.
for _, isSmall in ipairs({ false, true }) do
  for _, isClosed in ipairs({ false, true }) do
    local at = (isSmall and ", small" or ", large") .. (isClosed and ", closed in between" or ", open")
    local game = openAt(1)
    game.drag(500, 600)
    if isSmall then game.clickArrow("Minimize") end
    for _, case in ipairs({
      { "gigantic", SIZE_AT_200, SMALL_SIZE_AT_200 }, { "medium", SIZE, SMALL_SIZE },
      { "gigantic", SIZE_AT_200, SMALL_SIZE_AT_200 }, { nil, SIZE, SMALL_SIZE },
    }) do
      if isClosed then game.close() end
      game.choose(case[1])
      if isClosed then game.type("tracker") end
      local name = tostring(case[1]) .. at
      expectEqual("size, " .. name, game.size(), isSmall and case[3] or case[2])
      expectEqual("corner, " .. name, game.corner(), "500 600")
    end
  end
end

-- Small stays small, large stays large
for _, arrival in ipairs({ "login", "reload" }) do
  local at = ", after a " .. arrival
  local word = arrival == "login" and "Paused | play" or "pause | light"
  local game = openSmall(farmed({ runningSince = 7 }), 1000, "reload")
  expectEqual("saved as small" .. at, game.savedWindow(), "isOpen true, isSmall true")
  game.close()
  game.type("tracker")
  expectEqual("small, closed and opened" .. at, game.small(), "4g 82s | 00:42:17 | pause | light")
  game = newGame(game.leave(), 1000, arrival)
  expectEqual("left open and small" .. at, game.small(), "4g 82s | 00:42:17 | " .. word)
  expectEqual("left open and small, size" .. at, game.size(), SMALL_SIZE)
  expectEqual("left open and small, sounds" .. at, #game.sounds, 0)
  game.close()
  game = newGame(game.leave(), 1000, arrival)
  expectEqual("left closed and small: open" .. at, game.isOpen(), false)
  expectEqual("left closed and small, sounds" .. at, #game.sounds, 0)
  expectEqual("left closed and small, raised" .. at, game.raised, nil)
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  game.type("tracker")
  expectEqual("left closed and small, opened" .. at, game.small(), "4g 82s | 00:42:17 | " .. word)
  game.clickArrow("Maximize")
  expectEqual("saved as large" .. at, game.savedWindow(), "isOpen true, isSmall false")
  game = newGame(game.leave(), 1000, arrival)
  expectEqual("left large, size" .. at, game.size(), SIZE)
  game.clickArrow("Minimize") -- the only one that can be clicked
end

-- The interface is hidden while the window is small, and the command closes and opens it meanwhile.
do
  local game = openSmall(farmed(), 1000, "login")
  game.showInterface(false)
  game.showInterface(true)
  expectEqual("small after the interface was hidden", game.small(), "4g 82s | 00:42:17 | Paused | play")
  game.showInterface(false)
  game.type("tracker")
  game.type("tracker")
  game.showInterface(true)
  expectEqual("small, closed and opened while the interface was hidden", game.small(),
    "4g 82s | 00:42:17 | Paused | play")
  expectEqual("saved after that", game.savedWindow(), "isOpen true, isSmall true")
end

-- What is saved counts as yes or no, whatever it holds.
for _, case in ipairs({ { "text", SMALL_SIZE }, { {}, SMALL_SIZE }, { 0, SMALL_SIZE }, { false, SIZE } }) do
  local saved = farmed()
  saved.character.trackerWindow = { isOpen = true, isSmall = case[1] }
  expectEqual("size with a damaged field", newGame(saved, 1000, "login").size(), case[2])
end

do
  local small = openSmall(farmed(), 1000, "login").leave()
  local game = newGame({ account = small.account }, 1000, "login")
  game.type("tracker")
  expectEqual("the size for another character", game.size(), SIZE)
  game = newGame({ account = game.leave().account, character = small.character }, 1000, "login")
  expectEqual("the size for the first one again", game.size(), SMALL_SIZE)
end

do -- one small, one large
  local game = newGame(farmed(), 1000, "login")
  game.type("xp")
  local xp = game.BaggregateXP
  local size, corner = xp.width .. " " .. xp.height, game.corner(xp)
  game.clickArrow("Minimize")
  expectEqual("size of the XP tracker", xp.width .. " " .. xp.height, size)
  expectEqual("corner of the XP tracker", game.corner(xp), corner)
  expectEqual("form of the XP tracker", xp.body:IsVisible(), true)
end

-- Saved sessions that wait for a price, are incomplete or damaged

do
  local game = newGame(farmed({ waiting = { link = 2 } }), 1000, "login")
  expect("a waiting item", game, "4g 82s | 00:42:17 | " .. FARMED, " | " .. LOADING .. " | Resume",
    "Paused, dark bars, dimmed")
  game.press("Resume")
  game.wait(1)
  game.session().waiting = {}
  game.wait(1)
  expect("the last price has arrived", game, "4g 82s | 00:42:19 | " .. FARMED, " | Sell Price | Pause", "light")
  game.session().waiting = { link = 1 }
  expectEqual("the note does not come before the next tick", game.signs(), "light")
  game.wait(1)
  expect("a price is missing", game, "4g 82s | 00:42:20 | " .. FARMED, " | " .. LOADING .. " | Pause",
    "light, dimmed")
  game.press("Reset")
  expect("reset with a waiting item", game, NOTHING, SAVED .. " | Sell Price | Start", "no Reset")
end

do
  local game = newGame(farmed({ isIncomplete = true }), 1000, "login")
  expect("incomplete", game, "4g 82s | 00:42:17 | " .. FARMED, INCOMPLETE .. " | Sell Price | Resume",
    "Paused, dark bars")
  game = newGame(game.leave(), 1000, "reload")
  expectEqual("incomplete after a reload", game.words(), INCOMPLETE .. " | Sell Price | Resume")
  game.press("Reset")
  expect("reset of an incomplete session", game, NOTHING, SAVED .. " | Sell Price | Start", "no Reset")
  game = newGame(savedSession({ activeSeconds = 20, isIncomplete = true }), 1000, "login")
  expectEqual("incomplete in the first minute", game.words(), INCOMPLETE .. " | Sell Price | Resume")
end

do
  local damaged = { "text", { session = 5 }, { session = {} } }
  for _, waiting in ipairs({ { link = "text" }, { link = {} }, { [5] = 1 } }) do
    table.insert(damaged, farmed({ waiting = waiting }).character)
  end
  for _, field in ipairs({ "activeSeconds", "coins", "items", "waiting" }) do
    local character = farmed({ runningSince = 9000 }).character
    character.session[field] = nil
    table.insert(damaged, character)
    character = farmed().character
    character.session[field] = "text"
    table.insert(damaged, character)
  end
  for index, character in ipairs(damaged) do
    for _, arrival in ipairs({ "login", "reload" }) do
      local game = newGame({ character = character }, 1000, arrival)
      expectEqual("damaged session " .. index .. ": open", game.isOpen(), false)
      game.type("tracker")
      expectEqual("damaged session " .. index, game.values(), NOTHING)
      game.press("Start")
      expectEqual("saved after damaged session " .. index, game.leave().character.session.activeSeconds, 0)
    end
  end
end

-- Opening and closing

do
  local game = newGame(nil, 1000, "login")
  game.type("")
  expectEqual("/baggregate opens the price row", game.BaggregatePriceRow:IsShown(), true)
  expectEqual("/baggregate opens the tracker", game.isOpen(), false)
  game.type("Tracker")
  expectEqual("/baggregate Tracker opens the tracker", game.isOpen(), true)
  game.type("something else")
  expectEqual("any other word closes the price row", game.BaggregatePriceRow:IsShown(), false)
  expectEqual("any other word closes the tracker", game.isOpen(), true)
  expectEqual("windows that Escape closes", game.escapeCloses(),
    "BaggregatePriceRow BaggregateHistory BaggregateXPHistory BaggregateLoot")

  game.press("Start")
  game.wait(5)
  game.close()
  expectEqual("open after the X", game.isOpen(), false)
  expectEqual("sounds of the window", table.concat(game.sounds, " "), "on on quit")
  game.pass(60)
  game.type("tracker")
  expect("the session went on after the X", game, "0c | 00:01:05 | 0c | 0c | 0c", " | Sell Price | Pause", "light")
end

-- "The menu shows that the window is open": its entry in the menu of the gear on the price row

do
  local game = newGame(nil, 1000, "login")
  game.type("")
  expectEqual("entry at first", game.goldEntry(), "unchecked")
  game.clickGoldEntry()
  expectEqual("the entry opens the window", game.isOpen(), true)
  expectEqual("entry after a click", game.goldEntry(), "checked")
  game.clickGoldEntry()
  expectEqual("the entry closes the window", game.isOpen(), false)
  expectEqual("entry after a second click", game.goldEntry(), "unchecked")
  -- The entry has a sound of its own, so the window makes none.
  expectEqual("sounds of two clicks", table.concat(game.sounds, ", "),
    "menu opens, entry, menu closes, menu opens, entry, menu closes")
end

-- Everything else that opens and closes the window makes a sound.
do
  local game = newGame(nil, 1000, "login")
  game.type("")
  for _, isOpen in ipairs({ true, false, true }) do
    game.toggleSilently()
    expectEqual("without a sound, open", game.isOpen(), isOpen)
    expectEqual("without a sound, saved", game.savedWindow(), "isOpen " .. tostring(isOpen))
    expectEqual("without a sound, sounds", #game.sounds, 0)
  end
  game.close()
  game.type("tracker")
  game.close()
  game.clickMinimap()
  game.clickMinimap()
  expectEqual("X, command, X, minimap, minimap: sounds", table.concat(game.sounds, " "), "quit on quit on quit")
end

do
  local game = newGame(nil, 1000, "login")
  game.type("")
  game.type("tracker")
  expectEqual("entry after the command", game.goldEntry(), "checked")
  game.close()
  expectEqual("entry after the X", game.goldEntry(), "unchecked")
  game.type("tracker")
  game.type("tracker")
  expectEqual("entry after the command has closed the window", game.goldEntry(), "unchecked")

  game.type("tracker")
  game.type("")
  game.type("")
  expectEqual("entry after the row was closed and opened", game.goldEntry(), "checked")
  game.type("")
  game.close()
  game.type("")
  expectEqual("entry after the X while the row was closed", game.goldEntry(), "unchecked")

  game.type("tracker")
  game.BaggregateTracker:Hide()
  expectEqual("entry after another addon has closed the window", game.goldEntry(), "unchecked")
end

do
  local game = newGame(farmed(), 1000, "login")
  game.type("")
  expectEqual("entry when the window has opened by itself", game.goldEntry(), "checked")
  game.showInterface(false)
  game.showInterface(true)
  expectEqual("entry after the interface was hidden", game.goldEntry(), "checked")
  game.showInterface(false)
  game.type("tracker")
  game.showInterface(true)
  expectEqual("window closed while the interface was hidden: open", game.isOpen(), false)
  expectEqual("entry after that", game.goldEntry(), "unchecked")
end

-- Loot

for language, texts in pairs({ English = ENGLISH, Russian = RUSSIAN }) do
  for _, isClosed in ipairs({ false, true }) do
    local at = ", " .. language .. (isClosed and ", window closed" or ", window open")
    local game = newGame(nil, 1000, "login", texts, { [CLOTH] = 13, [SWORD] = 200 })
    game.type("tracker")
    game.press("Start")
    if isClosed then game.close() end
    local textsBefore = game.texts
    game.lootCoins(3, 8)
    game.lootItem(CLOTH, 5)
    game.lootItem(SWORD)
    if isClosed then
      expectEqual("texts written" .. at, game.texts, textsBefore)
      game.type("tracker")
    end
    expect("coins and items" .. at, game, "-- | 00:00:00 | 3s 8c | 2s 65c | 5s 73c",
      FIRST_MINUTE .. " | Sell Price | Pause", "light")
    expectEqual("coins and items, bar" .. at, game.bar(), "0.54 1.00 line")
  end
end

do
  local game = newGame(savedSession({ activeSeconds = 1800, coins = 4005, runningSince = 7 }), 1000, "reload", nil,
    { [CLOTH] = 13 })
  game.wait(5)
  game.lootCoins(1, 0)
  expectEqual("gold per hour follows the coins at once", game.values(), "81s 87c | 00:30:05 | 41s 5c | 0c | 41s 5c")
  game.pass(3)
  game.lootItem(CLOTH, 100)
  expectEqual("gold per hour follows the items at once", game.values(),
    "1g 7s | 00:30:05 | 41s 5c | 13s | 54s 5c")

  -- Whatever is no loot of the player changes nothing, not even the number.
  game.pass(3)
  local texts = game.texts
  for _, message in ipairs({
    "You receive item: " .. CLOTH, "You create: " .. CLOTH .. ".", "Berta receives loot: " .. CLOTH .. ".",
  }) do
    game.fire("CHAT_MSG_LOOT", message)
  end
  game.fire("CHAT_MSG_MONEY", "Berta loots 5 Silver.")
  game.fire("CHAT_MSG_MONEY", "Received 50 Silver.")
  expectEqual("texts written for what is no loot", game.texts, texts)
  expectEqual("marked for what is no loot", game.session().isIncomplete, false)

  -- Loot destroyed or sold, and the bags opened and closed
  for _, event in ipairs({ "BAG_UPDATE", "BAG_UPDATE_DELAYED", "PLAYER_MONEY", "MERCHANT_SHOW", "MERCHANT_CLOSED" }) do
    game.fire(event, 0)
  end
  game.type("")
  game.type("")
  game.nextFrame()
  expectEqual("texts written when bags and money change", game.texts > texts, true)
  expectEqual("sums when bags and money change", game.values(), "1g 7s | 00:30:05 | 41s 5c | 13s | 54s 5c")
end

do
  local game = newGame(farmed({ runningSince = 7 }), 1000, "reload", nil, { [CLOTH] = 10 })
  game.lootItem(CLOTH)
  expectEqual("a Poor item", game.session().items, 21790)
end

do
  local game = newGame(nil, 1000, "login", nil, { [CLOTH] = 13 })
  local function loot()
    game.lootCoins(3, 8)
    game.lootItem(CLOTH)
    game.fire("CHAT_MSG_LOOT", HIDDEN)
    game.nextFrame()
  end
  expectEqual("listens to without a session", game.listens(), "")
  game.type("tracker")
  loot()
  expect("loot without a session", game, NOTHING, " | Sell Price | Start", "no Reset")
  game.press("Start")
  expectEqual("listens to while running", game.listens(), "LOOT MONEY")
  game.close()
  expectEqual("listens to while running, window closed", game.listens(), "LOOT MONEY")
  game.type("tracker")
  game.press("Pause")
  expectEqual("listens to while paused", game.listens(), "")
  loot()
  expect("loot while paused", game, "-- | 00:00:00 | 0c | 0c | 0c", FIRST_MINUTE .. " | Sell Price | Resume",
    "Paused, dark bars")
  game.press("Resume")
  expectEqual("listens to after Resume", game.listens(), "LOOT MONEY")

  local saved = game.leave()
  expectEqual("listens to after a reload", newGame(saved, 1000, "reload").listens(), "LOOT MONEY")
  expectEqual("listens to after a login", newGame(saved, 1000, "login").listens(), "")
  game.press("Reset")
  expectEqual("listens to after Reset", game.listens(), "")
end

-- Coins in a group

-- Starts a session, lets it run and opens the window.
local function newGroup(seconds, texts)
  local game = newGame(nil, 1000, "login", texts, { [CLOTH] = 13, [SWORD] = 200 })
  game.type("tracker")
  game.press("Start")
  game.wait(seconds)
  return game
end

for language, texts in pairs({ English = ENGLISH, Russian = RUSSIAN }) do
  for _, isClosed in ipairs({ false, true }) do
    local at = ", " .. language .. (isClosed and ", window closed" or ", window open")
    local game = newGroup(5 * 60, texts)
    expect("before another member loots" .. at, game, "0c | 00:05:00 | 0c | 0c | 0c", " | Sell Price | Pause", "light")
    if isClosed then game.close() end
    game.anotherLoots(SWORD)
    if isClosed then game.type("tracker") end
    expect("another member loots" .. at, game, "24s | 00:05:00 | 2s | 0c | 2s", GROUP_SHARE .. " | Sell Price | Pause",
      "light")
    expectEqual("another member loots, motion" .. at, game.motion(), isClosed and "" or "bar 2s, Coins 2s, bar 2s")
    game.wait(60)
    expect("a minute later" .. at, game, "20s | 00:06:00 | 2s | 0c | 2s", GROUP_SHARE .. " | Sell Price | Pause",
      "light")
    game.anotherLoots(SWORD)
    expect("another member loots again" .. at, game, "40s | 00:06:00 | 4s | 0c | 4s",
      GROUP_SHARE .. " | Sell Price | Pause", "light")
  end
end

do -- alone first, then in a group
  local game = newGroup(0)
  game.lootCoins(3, 0)
  game.lootItem(CLOTH)
  expect("alone in the first minute", game, "-- | 00:00:00 | 3s | 13c | 3s 13c",
    FIRST_MINUTE .. " | Sell Price | Pause", "light")
  game.wait(5 * 60)
  game.lootCoins(2, 0)
  expect("alone after five minutes", game, "61s 56c | 00:05:00 | 5s | 13c | 5s 13c", " | Sell Price | Pause", "light")
  game.shareCoins(5)
  expect("the first share", game, "1g 21s | 00:05:00 | 10s | 13c | 10s 13c", GROUP_SHARE .. " | Sell Price | Pause",
    "light")
  game.lootCoins(5, 0)
  expect("alone again", game, "1g 81s | 00:05:00 | 15s | 13c | 15s 13c", GROUP_SHARE .. " | Sell Price | Pause",
    "light")

  -- After the group: the shares are still in Coins.
  game.press("Pause")
  expectEqual("the share while paused", game.words(), GROUP_SHARE .. " | Sell Price | Resume")
  for _, arrival in ipairs({ "reload", "login" }) do
    game = newGame(game.leave(), 1000, arrival)
    expect("the share after a " .. arrival, game, "1g 81s | 00:05:00 | 15s | 13c | 15s 13c",
      GROUP_SHARE .. " | Sell Price | Resume", "Paused, dark bars")
  end
  game.press("Resume")
  expectEqual("the share after Resume", game.words(), GROUP_SHARE .. " | Sell Price | Pause")
end

do
  local game = newGroup(20)
  game.shareCoins(2)
  expect("a share in the first minute", game, "-- | 00:00:20 | 2s | 0c | 2s", FIRST_MINUTE .. " | Sell Price | Pause",
    "light")
  game.wait(39)
  expect("a share, second 59", game, "-- | 00:00:59 | 2s | 0c | 2s", FIRST_MINUTE .. " | Sell Price | Pause", "light")
  game.wait(1)
  expect("a share, second 60", game, "1g 20s | 00:01:00 | 2s | 0c | 2s", GROUP_SHARE .. " | Sell Price | Pause",
    "light")
end

for _, isHiddenFirst in ipairs({ false, true }) do
  local at = isHiddenFirst and ", hidden loot first" or ", share first"
  local game = newGroup(5 * 60)
  if isHiddenFirst then game.fire("CHAT_MSG_LOOT", HIDDEN) end
  game.shareCoins(2)
  if not isHiddenFirst then
    expectEqual("the share alone", game.words(), GROUP_SHARE .. " | Sell Price | Pause")
    game.fire("CHAT_MSG_LOOT", HIDDEN)
  end
  expect("share and hidden loot" .. at, game, "24s | 00:05:00 | 2s | 0c | 2s", INCOMPLETE .. " | Sell Price | Pause",
    "light")
  game.wait(10)
  game.shareCoins(2)
  expect("share and hidden loot, later" .. at, game, "46s 45c | 00:05:10 | 4s | 0c | 4s",
    INCOMPLETE .. " | Sell Price | Pause", "light")
  game.press("Reset")
  expect("share and hidden loot, Reset" .. at, game, NOTHING, SAVED .. " | Sell Price | Start", "no Reset")
end

do
  local game = newGroup(5 * 60)
  game.press("Pause")
  game.anotherLoots(SWORD)
  expect("a share while paused", game, "0c | 00:05:00 | 0c | 0c | 0c", " | Sell Price | Resume", "Paused, dark bars")
  game.press("Resume")
  expect("a share while paused, after Resume", game, "0c | 00:05:00 | 0c | 0c | 0c", " | Sell Price | Pause", "light")
end

do -- what v0.0.3-alpha has saved
  local game = newGame(farmed({ runningSince = 7 }), 1000, "reload")
  expect("shares from before the update", game, "4g 82s | 00:42:17 | " .. FARMED, " | Sell Price | Pause", "light")
  game.shareCoins(2)
  expect("the first share after the update", game, "4g 85s | 00:42:17 | 1g 24s 35c | 2g 17s 80c | 3g 42s 15c",
    GROUP_SHARE .. " | Sell Price | Pause", "light")
end

-- Hidden and unreadable messages

for name, message in pairs({
  ["a hidden item"] = { "CHAT_MSG_LOOT", HIDDEN },
  ["hidden coins"] = { "CHAT_MSG_MONEY", HIDDEN },
  ["unreadable coins"] = { "CHAT_MSG_MONEY", "You loot 1,234 Gold" },
  ["coins with a second amount"] = { "CHAT_MSG_MONEY", "You loot 5 Silver (1 Silver deposited to guild bank)" },
}) do
  for _, isClosed in ipairs({ false, true }) do
    local at = name .. (isClosed and ", window closed" or ", window open")
    local game = newGame(nil, 1000, "login")
    game.type("tracker")
    game.press("Start")
    if isClosed then game.close() end
    game.fire(unpack(message))
    if isClosed then game.type("tracker") end
    expect(at, game, "-- | 00:00:00 | 0c | 0c | 0c", INCOMPLETE .. " | Sell Price | Pause", "light")
    game.wait(70)
    game.lootCoins(3, 8)
    expect(at .. ", later", game, "1g 58s | 00:01:10 | 3s 8c | 0c | 3s 8c",
      INCOMPLETE .. " | Sell Price | Pause", "light")
    game.press("Reset")
    game.press("Start")
    expectEqual(at .. ", after Reset", game.words(), FIRST_MINUTE .. " | Sell Price | Pause")
  end
end

-- Prices that are missing at first

local function newWaiting()
  local game = newGame(nil, 1000, "login", nil, { [CLOTH] = 13 })
  game.pass(5) -- what Leftovers.lua waits for after a login, so that the frames below have only what the tracker does
  for _ = 1, 2 do game.nextFrame() end
  game.type("tracker")
  game.press("Start")
  game.lootItem(SWORD, 2)
  expect("no note before the next tick", game, "-- | 00:00:00 | 0c | 0c | 0c", FIRST_MINUTE .. " | Sell Price | Pause",
    "light")
  expectEqual("listens to while an item waits", game.listens(), "ITEM LOOT MONEY")
  return game
end

do
  local game = newWaiting()
  game.arrive(SWORD, 200)
  expectEqual("nothing is counted at the event", game.values(), "-- | 00:00:00 | 0c | 0c | 0c")
  game.nextFrame()
  expect("price before the next tick", game, "-- | 00:00:00 | 0c | 4s | 4s", FIRST_MINUTE .. " | Sell Price | Pause",
    "light")
  expectEqual("listens to when nothing waits any more", game.listens(), "LOOT MONEY")
  game.wait(1)
  expect("the tick after it", game, "-- | 00:00:01 | 0c | 4s | 4s", FIRST_MINUTE .. " | Sell Price | Pause", "light")
end

do
  local game = newWaiting()
  game.wait(1)
  expect("a price is missing at the tick", game, "-- | 00:00:01 | 0c | 0c | 0c",
    FIRST_MINUTE .. " | " .. LOADING .. " | Pause", "light, dimmed")
  game.lootItem(CLOTH)
  game.lootCoins(3, 8)
  expect("other loot leaves the note", game, "-- | 00:00:01 | 3s 8c | 13c | 3s 21c",
    FIRST_MINUTE .. " | " .. LOADING .. " | Pause", "light, dimmed")
  game.arrive(SWORD, 200)
  game.arrive(SWORD, 200)
  expectEqual("counts for two events in one frame", game.nextFrame(), 1)
  expect("price after the tick", game, "-- | 00:00:01 | 3s 8c | 4s 13c | 7s 21c",
    FIRST_MINUTE .. " | Sell Price | Pause", "light")
  game.prices[SWORD] = nil
  game.lootItem(SWORD)
  game.arrive(SWORD, 200)
  game.nextFrame()
  expectEqual("the next late price", game.values(), "-- | 00:00:01 | 3s 8c | 6s 13c | 9s 21c")
end

do
  local game = newWaiting()
  game.wait(1)
  game.arrive(SWORD, 0)
  game.nextFrame()
  expect("an item without a vendor price takes the note away", game, "-- | 00:00:01 | 0c | 0c | 0c",
    FIRST_MINUTE .. " | Sell Price | Pause", "light")
end

-- The price arrives inside the call that asks for it, which may still return nothing.
for _, isKnown in ipairs({ false, true }) do
  local at = isKnown and ", returned at once" or ", not returned"
  local game = newGame(nil, 1000, "login", nil, { [SWORD] = isKnown and 200 or nil })
  game.type("tracker")
  game.press("Start")
  function game.onAsk(link)
    game.onAsk = nil
    game.arrive(link, 200)
  end
  game.lootItem(SWORD, 2)
  expectEqual("a price inside its call" .. at, game.values(), isKnown and "-- | 00:00:00 | 0c | 4s | 4s"
    or "-- | 00:00:00 | 0c | 0c | 0c")
  game.nextFrame()
  game.nextFrame()
  expect("a price inside its call, next frame" .. at, game, "-- | 00:00:00 | 0c | 4s | 4s",
    FIRST_MINUTE .. " | Sell Price | Pause", "light")
  expectEqual("a price inside its call, listens to" .. at, game.listens(), "LOOT MONEY")
end

do
  local game = newWaiting()
  game.press("Pause")
  expectEqual("a price is missing at Pause", game.words(), FIRST_MINUTE .. " | " .. LOADING .. " | Resume")
  expectEqual("listens to while paused and an item waits", game.listens(), "ITEM")
  game.arrive(SWORD, 200)
  game.nextFrame()
  expect("price while paused", game, "-- | 00:00:00 | 0c | 4s | 4s", FIRST_MINUTE .. " | Sell Price | Resume",
    "Paused, dark bars")
  expectEqual("listens to while paused and nothing waits", game.listens(), "")
end

for _, startsAgain in ipairs({ false, true }) do
  local game = newWaiting()
  game.arrive(SWORD, 200)
  game.press("Reset")
  if startsAgain then game.press("Start") end
  expectEqual("counts that are still to come after Reset", game.nextFrame(), 1)
  expectEqual("a count after Reset", game.values(), startsAgain and "-- | 00:00:00 | 0c | 0c | 0c" or NOTHING)
  expectEqual("listens to after Reset with a waiting item", game.listens(), startsAgain and "LOOT MONEY" or "")
end

do
  local game = newWaiting()
  local asked = game.asked
  game.fire("GET_ITEM_INFO_RECEIVED", 2488, false)
  expectEqual("counts after a failed load", game.nextFrame(), 0)
  expectEqual("price calls after a failed load", game.asked, asked)
  game.wait(1)
  expectEqual("a failed load leaves the note", game.words(), FIRST_MINUTE .. " | " .. LOADING .. " | Pause")
  game.prices[SWORD] = 200
  game.lootItem(CLOTH)
  expectEqual("asked again with the next item", game.values(), "-- | 00:00:01 | 0c | 4s 13c | 4s 13c")
end

-- Items that other addons ask for. A waiting item is not asked for again because of them, and its own event still
-- counts it, also after a failed load. how: what happened to the session before
for how, change in pairs({
  ["running"] = function(game) return game end,
  ["paused and closed"] = function(game)
    game.press("Pause")
    game.close()
    return game
  end,
  ["after a login"] = function(game) return newGame(game.leave(), 1000, "login") end,
  ["after a reload"] = function(game) return newGame(game.leave(), 1000, "reload") end,
}) do
  local game = change(newWaiting())
  game.pass(5) -- what Leftovers.lua waits for after a login, as in newWaiting
  for _ = 1, 2 do game.nextFrame() end
  local asked = game.asked
  for number = 1, 100 do
    game.fire("GET_ITEM_INFO_RECEIVED", number, true)
    expectEqual("counts because of another item, " .. how, game.nextFrame(), 0)
  end
  expectEqual("price calls because of other items, " .. how, game.asked, asked)

  game.fire("GET_ITEM_INFO_RECEIVED", 2488, false)
  game.arrive(SWORD, 200)
  game.nextFrame()
  expectEqual("the item itself after them, " .. how, game.session().items, 400)
  expectEqual("its price calls, " .. how, game.asked, asked + 1)
  expectEqual("its line, " .. how, game.lines():match("%S+ %S+ %S+ %S+"), TUESDAY .. " 400 - 2")
end

do -- Two items wait, and the second arrives inside the question for the first.
  local game = newWaiting()
  local knife = SWORD:gsub("2488", "2092")
  game.lootItem(knife)
  function game.onAsk(link)
    if link == SWORD then
      game.onAsk = nil
      game.arrive(knife, 100)
    end
  end
  game.fire("GET_ITEM_INFO_RECEIVED", 2488, true) -- without a price, so the sword goes on waiting
  for _ = 1, 2 do game.nextFrame() end
  expectEqual("an item that arrives inside the question for another one", game.session().items, 100)
  game.arrive(SWORD, 200)
  game.nextFrame()
  expectEqual("the other one after it", game.session().items, 500)
  expectEqual("listens to after both", game.listens(), "LOOT MONEY")
end

do -- A saved link that names no number: nobody can tell which event is its own, so each one counts.
  local game = newGame(savedSession({ waiting = { ["a damaged link"] = 3 } }), 1000, "login")
  game.fire("GET_ITEM_INFO_RECEIVED", 7, true)
  game.nextFrame()
  expectEqual("a damaged link without a price", game.session().items, 0)
  game.prices["a damaged link"] = 5
  game.fire("GET_ITEM_INFO_RECEIVED", 7, true)
  game.nextFrame()
  expectEqual("a damaged link with a price", game.session().items, 15)
end

do
  local game = newWaiting()
  local saved = game.leave()
  for _, arrival in ipairs({ "login", "reload" }) do
    local word = arrival == "login" and "Resume" or "Pause"
    local signs = arrival == "login" and "Paused, dark bars" or "light"

    game = newGame(saved, 1000, arrival, nil, { [SWORD] = 200 })
    expect("price known at " .. arrival, game, "-- | 00:00:00 | 0c | 4s | 4s",
      FIRST_MINUTE .. " | Sell Price | " .. word, signs)
    expectEqual("price known at " .. arrival .. ", motion", game.motion(), "")

    game = newGame(saved, 1000, arrival)
    expect("price missing at " .. arrival, game, "-- | 00:00:00 | 0c | 0c | 0c",
      FIRST_MINUTE .. " | " .. LOADING .. " | " .. word, signs .. ", dimmed")
    game.arrive(SWORD, 200)
    game.nextFrame()
    expect("price after " .. arrival, game, "-- | 00:00:00 | 0c | 4s | 4s",
      FIRST_MINUTE .. " | Sell Price | " .. word, signs)
    expectEqual("counted once after " .. arrival,
      newGame(game.leave(), 1000, "reload", nil, { [SWORD] = 200 }).session().items, 400)
  end
end

-- The lines of the session. What they may look like and what happens to damaged ones is in tests/earnings_test.lua.

local CLOTH_PART, SWORD_PART = "item:2589::::::::1:1491:::::::::", "item:2488::::::::1:1491:::::::::"

-- Each line: seconds after TUESDAY, and the rest of the line
local function expectIncomes(name, actual, ...)
  local lines = {}
  for index, line in ipairs({ ... }) do lines[index] = TUESDAY + line[1] .. " " .. line[2] end
  expectEqual(name .. ", lines", actual, table.concat(lines, "\n"))
end

for language, texts in pairs({ English = ENGLISH, Russian = RUSSIAN }) do
  for _, form in ipairs({ "large", "small", "closed" }) do
    local at = (", %s, window %s"):format(language, form)
    local game = newGame(nil, 1000, "login", texts, { [CLOTH] = 13 })
    game.type("tracker")
    game.press("Start")
    if form == "small" then game.clickArrow("Minimize") end
    if form == "closed" then game.close() end
    expectIncomes("just started" .. at, game.lines())
    game.serverTime = TUESDAY + 5
    game.lootCoins(3, 8)
    game.lootItem(CLOTH, 5)
    game.lootItem(SWORD, 2)
    game.serverTime = TUESDAY + 9
    game.anotherLoots(SWORD)
    game.lootItem(CLOTH)
    local first, second = { 5, "308" }, { 5, "65 - 5 " .. CLOTH_PART }
    local fourth, fifth = { 9, "200 s" }, { 9, "13 - 1 " .. CLOTH_PART }
    expectIncomes("loot" .. at, game.lines(), first, second, { 5, "? - 2 " .. SWORD_PART }, fourth, fifth)

    game.serverTime = TUESDAY + 20
    game.arrive(SWORD, 200)
    game.nextFrame()
    expectIncomes("a price later" .. at, game.lines(), first, second, { 5, "400 - 2 " .. SWORD_PART }, fourth, fifth)
    expectEqual("loot, amounts" .. at, game.session().coins .. " " .. game.session().items, "508 478")
  end
end

do -- "Not counted", a pause, and "Hidden message"
  local game = newGame(nil, 1000, "login", nil, { [CLOTH] = 13 })
  game.type("tracker")
  game.press("Start")
  game.lootCoins(1, 0)
  for _, message in ipairs({
    "You receive item: " .. CLOTH, "You create: " .. CLOTH .. ".", "Berta receives loot: " .. CLOTH .. ".",
  }) do
    game.fire("CHAT_MSG_LOOT", message)
  end
  game.fire("CHAT_MSG_MONEY", "Berta loots 5 Silver.")
  game.fire("CHAT_MSG_MONEY", "Received 50 Silver.")
  expectIncomes("what is no loot", game.lines(), { 0, "100" })

  game.press("Pause")
  game.lootCoins(2, 0)
  game.lootItem(CLOTH)
  expectIncomes("loot while paused", game.lines(), { 0, "100" })
  game.press("Resume")
  game.serverTime = TUESDAY + 60
  game.lootItem(CLOTH)
  expectIncomes("loot after a pause", game.lines(), { 0, "100" }, { 60, "13 - 1 " .. CLOTH_PART })

  game.fire("CHAT_MSG_LOOT", HIDDEN)
  game.fire("CHAT_MSG_MONEY", HIDDEN)
  game.fire("CHAT_MSG_MONEY", "You loot 5 Silver (1 Silver deposited to guild bank)")
  expectIncomes("hidden and unreadable loot", game.lines(), { 0, "100" }, { 60, "13 - 1 " .. CLOTH_PART })
  expectEqual("hidden and unreadable loot, words", game.words(), INCOMPLETE .. " | Sell Price | Pause")
end

do -- where only coins count
  local game = newGame(nil, 1000, "login", KOREAN, { [CLOTH] = 13 })
  game.type("tracker")
  game.press("Start")
  game.lootItem(CLOTH)
  game.lootCoins(3, 8)
  expectIncomes("only coins", game.lines(), { 0, "308" })
end

-- A login and a reload in between, with an item that waits. knownAt: when the game knows its price
for _, arrival in ipairs({ "login", "reload" }) do
  for _, knownAt in ipairs({ "at once", "later" }) do
    local at = (", %s, price known %s"):format(arrival, knownAt)
    local game = newWaiting()
    game.lootCoins(3, 8)
    game = newGame(game.leave(), 5, arrival, nil, { [SWORD] = knownAt == "at once" and 200 or nil })
    game.serverTime = TUESDAY + 100
    if knownAt == "later" then
      expectIncomes("after a login" .. at, game.lines(), { 0, "? - 2 " .. SWORD_PART }, { 0, "308" })
      game.arrive(SWORD, 200)
      game.nextFrame()
    end
    expectIncomes("the price after a login" .. at, game.lines(), { 0, "400 - 2 " .. SWORD_PART }, { 0, "308" })
    if arrival == "login" then game.press("Resume") end
    game.lootItem(SWORD)
    expectIncomes("loot after a login" .. at, game.lines(), { 0, "400 - 2 " .. SWORD_PART }, { 0, "308" },
      { 100, "200 - 1 " .. SWORD_PART })
    expectEqual("loot after a login, not listed" .. at, game.session().isUnlisted, nil)
    expectEqual("loot after a login, values" .. at, game.values(), "-- | 00:00:00 | 3s 8c | 6s | 9s 8c")
  end
end

do -- "Running during the update"
  local game = newGame(savedSession({ activeSeconds = 1800, coins = 40000 }), 1000, "login")
  game.press("Resume")
  game.lootCoins(2, 0)
  expectEqual("running during the update, values", game.values(), "8g 4s | 00:30:00 | 4g 2s | 0c | 4g 2s")
  expectIncomes("running during the update", game.lines(), { 0, "200" })
  expectEqual("running during the update, not listed", game.session().isUnlisted, true)
  game.press("Reset")
  expectEqual("running during the update, history", game.history(), TUESDAY .. " nil Anna 1800 40200")
  expectIncomes("running during the update, saved", game.lines(1), { 0, "200" })
  expectEqual("running during the update, not listed in the history", game.entry(1).isUnlisted, true)
end

do -- Reset that saves, then one that does not, and the 21st list
  local history = {}
  for index = 1, 20 do
    history[index] = { startedAt = MONDAY - index, character = "Anna", seconds = 60, copper = 100, lines = { "1 100" } }
  end
  local saved = { account = { history = history } }
  local game = newGame(saved, 1000, "login", nil, { [CLOTH] = 13 })
  local before = game.history()
  game.type("tracker")
  game.press("Start")
  game.lootCoins(3, 8)
  game.pass(59)
  game.press("Reset")
  expectEqual("Reset that saves nothing, history", game.history(), before)
  expectEqual("Reset that saves nothing, the last list", game.lines(20), "1 100")

  game.press("Start")
  expectIncomes("the session after it", game.lines())
  game.lootCoins(5, 0)
  game.lootItem(CLOTH)
  game.lootItem(SWORD)
  game.pass(60)
  game.press("Reset")
  expectEqual("Reset that saves, history", game.history(), TUESDAY .. " Duskwood Anna 60 513 incomplete, " .. before)
  expectIncomes("Reset that saves", game.lines(1), { 0, "500" }, { 0, "13 - 1 " .. CLOTH_PART },
    { 0, "? - 1 " .. SWORD_PART })
  expectEqual("Reset that saves, the 20th list", game.lines(20), "1 100")
  expectEqual("Reset that saves, the 21st list", game.lines(21), "none")
  expectEqual("Reset that saves, whether it is dropped", game.entry(21).isDropped, true)
  expectEqual("the lists after a login", newGame(game.leave(), 1000, "login").lines(1), game.lines(1))
end

-- An error in the lines costs lines, never an amount: the same session with each of these functions broken in turn,
-- and once with none. false: none
for _, broken in ipairs({ false, "readLine", "moveLines", "limitLists" }) do
  local at = broken and ", with an error in " .. broken or ", without an error"
  local prices = { [CLOTH] = 13 }
  local function relog(game, arrival)
    local saved = game.leave()
    saved.zone, saved.instance, saved.broken = "The Barrens", { "Wailing Caverns", "party" }, broken
    game = newGame(saved, 1000, arrival, nil, prices)
    expectEqual("errors after a " .. arrival .. at, game.errors, broken == "readLine" and 1 or 0)
    expectEqual("open after a " .. arrival .. at, game.isOpen(), true)
    return game
  end

  local game = newGame({ broken = broken }, 1000, "login", nil, prices)
  game.type("tracker")
  game.press("Start")
  game.lootCoins(3, 8)
  game.lootItem(CLOTH, 5)
  game.lootItem(SWORD, 2)
  game.pass(50)
  game.travel(0, "The Barrens", "Wailing Caverns", "party")
  game.pass(50)
  game = relog(game, "reload") -- it goes on, and has to hear the next loot
  game.pass(1)
  game.nextFrame() -- after an error in the lines the place comes only now
  game.pass(999)
  game.shareCoins(2)
  game.lootItem(CLOTH)
  game.arrive(SWORD, 200)
  game.nextFrame()
  expect("after a reload" .. at, game, "32s 26c | 00:01:40 | 5s 8c | 4s 78c | 9s 86c",
    GROUP_SHARE .. " | Sell Price | Pause", "light")
  game = relog(game, "login")
  game.press("Resume")
  game.lootCoins(10, 0)
  game.pass(350)
  game.travel(0, "Duskwood")
  game.pass(50)
  game.prices[SWORD] = nil
  game.lootItem(SWORD)
  game.arrive(SWORD, 200)
  game.tick()
  expect("before Reset" .. at, game, "47s 66c | 00:25:00 | 15s 8c | 4s 78c | 19s 86c",
    GROUP_SHARE .. " | " .. LOADING .. " | Pause", "light, dimmed")

  -- The client shows the error, and the click has done everything that comes before it.
  local isWithoutError, message = pcall(game.press, "Reset")
  local isBrokenAtReset = broken == "moveLines" or broken == "limitLists"
  expectEqual("whether Reset has no error" .. at, isWithoutError, not isBrokenAtReset)
  assert(isWithoutError or message:find("broken by the test", 1, true), message)
  local entry = TUESDAY .. " Wailing Caverns Anna 1500 2186"
  expectEqual("history" .. at, game.history(), entry)
  expectEqual("zones" .. at, game.savedZones(),
    ("Wailing Caverns party %d, Duskwood 100"):format(broken == "readLine" and 1399 or 1400))
  expect("after Reset" .. at, game, NOTHING, SAVED .. " | Sell Price | Start", "no Reset")
  expectEqual("listens to after Reset" .. at, game.listens(), "")
  expectEqual("the session after Reset" .. at, game.session(), nil)

  game.press("Start")
  game.lootCoins(5, 0)
  game.pass(60)
  pcall(game.press, "Reset")
  entry = TUESDAY .. " Duskwood Anna 60 500, " .. entry
  expectEqual("the next session" .. at, game.history(), entry)
  expect("after the next Reset" .. at, game, NOTHING, SAVED .. " | Sell Price | Start", "no Reset")

  -- Two doors with the same error: each session is saved, and none twice.
  game.press("Start")
  game.lootCoins(4, 0)
  game.pass(60)
  local errors = game.errors
  game.goTo(SCHOLOMANCE)
  game.lootCoins(3, 0)
  game.pass(57)
  game.goTo(STRATHOLME)
  game.lootCoins(2, 0)
  expectEqual("errors at two doors" .. at, game.errors - errors, isBrokenAtReset and 2 or 0)
  expectEqual("history after two doors" .. at, game.history(),
    TUESDAY .. " Scholomance Anna 65 300, " .. TUESDAY .. " Duskwood Anna 65 400, " .. entry)
  expectEqual("the session after two doors" .. at, game.session().coins, 200)
  game.tick()
  expect("after two doors" .. at, game, "-- | 00:00:03 | 2s | 0c | 2s", LAST_SAVED .. " | Sell Price | Pause", "light")
end

-- The second value from the addon TradeSkillMaster, TSM for short. How it is worked out is in tests/earnings_test.lua,
-- and what TSM answers in tests/tsm_test.lua.

local HERB = "|cnIQ1:|Hitem:765::::::::1:1491:::::::::|h[Silverleaf]|h|r"
local HERB_PART = "item:765::::::::1:1491:::::::::"

-- Every item is worth 1 silver to a vendor and 1 gold by TSM, unless the test changes that.
local function sellAll(tsm)
  tsm.run()
  for _, link in ipairs({ CLOTH, SWORD, HERB }) do tsm.prices["i:" .. link] = 10000 end
end
local function newPrices() return { [CLOTH] = 100, [SWORD] = 100, [HERB] = 100 } end

-- A session that has just begun. saved: as for newGame, but with TSM if it says nothing about that
local function newMarket(saved, prices)
  saved = saved or {}
  saved.market = saved.market or sellAll
  local game = newGame(saved, 1000, "login", nil, prices or newPrices())
  game.type("tracker")
  game.press("Start")
  return game
end

-- The way from a message to the second value: quality and how the item binds come from the client.
for name, case in pairs({
  ["never binds"] = { { 1, 0 }, "9900" }, ["binds when equipped"] = { { 2, 2 }, "9900" },
  ["binds when picked up"] = { { 2, 1 }, "nil" }, ["gray"] = { { 0, 0 }, "nil" }, ["not told"] = { {}, "nil" },
}) do
  local game = newMarket()
  game.kinds[SWORD] = case[1]
  game.lootItem(SWORD)
  expectEqual("loot that " .. name .. ", values", game.values(), "-- | 00:00:00 | 0c | 1s | 1s")
  expectEqual("loot that " .. name .. ", the second value", game.second(), case[2])
  expectIncomes("loot that " .. name, game.lines(), { 0, (case[2] == "nil" and "100 -" or "100 10000") .. " 1 "
    .. SWORD_PART })
end

do -- "Switched on in the middle"
  local game = newMarket()
  expectEqual("the choice after switching off", game.switchTSM(false), false)
  expectEqual("off, whether there is a second value", game.hasSecondValue(), false)
  game.tsm.takeCounts()
  game.lootItem(CLOTH, 100)
  expectEqual("off, what is asked", game.tsm.takeCounts(), "")
  expectEqual("off", game.second(), "nil, some missed")
  expectEqual("the choice after switching on", game.switchTSM(true), nil)
  expectEqual("on again, whether there is a second value", game.hasSecondValue(), true)
  game.lootItem(SWORD)
  expectEqual("switched on in the middle", game.second(), "9900, some missed")
  expectEqual("switched on in the middle, values", game.values(), "-- | 00:00:00 | 0c | 1g 1s | 1g 1s")

  -- "Switched off in the middle", and on again
  game.switchTSM(false)
  expectEqual("switched off in the middle, whether there is a second value", game.hasSecondValue(), false)
  expectEqual("switched off in the middle, values", game.values(), "-- | 00:00:00 | 0c | 1g 1s | 1g 1s")
  game.lootItem(SWORD, 3)
  game.lootCoins(1, 0)
  expectEqual("loot after switching off", game.second(), "9900, some missed")
  game.pass(60)
  game = newGame(game.leave(), 1000, "login", nil, newPrices()) -- without TSM, which changes no choice
  expectEqual("still off after a login", game.isTSMOn(), false)
  expectEqual("the second value after a login", game.second(), "9900, some missed")
  local saved = game.leave()
  saved.market = sellAll
  game = newGame(saved, 1000, "login", nil, newPrices())
  game.switchTSM(true)
  expectEqual("on again after a login, whether there is a second value", game.hasSecondValue(), true)
  game.press("Reset")
  expectEqual("on and off, history", game.history(), TUESDAY .. " Duskwood Anna 60 10500")
  expectEqual("on and off, the second value in the history", game.second(1), "9900, some missed")
  expectIncomes("on and off", game.lines(1), { 0, "10000 - 100 " .. CLOTH_PART }, { 0, "100 10000 1 " .. SWORD_PART },
    { 0, "300 - 3 " .. SWORD_PART }, { 0, "100" })
end

-- A price that arrives after the switch was clicked: what counts is the moment in which the item is counted.
for _, isOn in ipairs({ false, true }) do
  for _, isClosed in ipairs({ false, true }) do
    local at = (isOn and ", on" or ", off") .. (isClosed and ", window closed" or ", window open")
    local game = newMarket(nil, {})
    game.switchTSM(not isOn)
    game.lootItem(SWORD, 2)
    if isClosed then game.close() else game.press("Pause") end
    game.switchTSM(isOn)
    game.tsm.takeCounts()
    game.fire("GET_ITEM_INFO_RECEIVED", 1, true) -- of some other item
    game.nextFrame()
    expectEqual("what is asked while the price is missing" .. at, game.tsm.takeCounts(), "")
    expectEqual("nothing is counted yet" .. at, game.second(), "nil")
    game.arrive(SWORD, 100)
    game.nextFrame()
    expectEqual("a price after the switch, items" .. at, game.session().items, 200)
    expectEqual("a price after the switch" .. at, game.second(), isOn and "19800" or "nil, some missed")
  end
end

do -- The price comes with the next login or with Reset, which count without drawing.
  local saved = newMarket(nil, {})
  saved.lootItem(SWORD)
  saved = saved.leave()
  saved.market = sellAll
  local game = newGame(saved, 1000, "login", nil, newPrices())
  expectEqual("a price that comes with the login", game.second(), "9900")
  game.press("Resume")
  game.prices[HERB] = nil
  game.lootItem(HERB)
  game.pass(60)
  game.prices[HERB] = 100
  game.press("Reset")
  expectEqual("a price that comes with Reset, history", game.history(), TUESDAY .. " Duskwood Anna 60 200")
  expectEqual("a price that comes with Reset", game.second(1), "19800")
  expectIncomes("prices that come late", game.lines(1), { 0, "100 10000 1 " .. SWORD_PART },
    { 0, "100 10000 1 " .. HERB_PART })
end

-- "TSM keeps failing", with the window open and closed. A yes stays until the next login or click on the switch.
for _, isClosed in ipairs({ false, true }) do
  local at = isClosed and ", window closed" or ", window open"
  local game = newMarket()
  if isClosed then game.close() end
  game.lootItem(CLOTH)
  for index = 1, 5 do
    local link = SWORD:gsub("2488", index)
    game.prices[link], game.tsm.prices["i:" .. link] = 100, function() error("an error of TradeSkillMaster") end
    expectEqual("before error " .. index .. at, game.second(), "9900")
    game.lootItem(link)
  end
  expectEqual("errors" .. at, game.tsm.errors, 5)
  game.lootItem(HERB)
  game.lootItem(CLOTH) -- also one whose price TSM has told before
  expectEqual("after five errors" .. at, game.second(), "9900, some missed")
  expectEqual("after five errors, items" .. at, game.session().items, 800)
  expectEqual("after five errors, whether there is a second value" .. at, game.hasSecondValue(), true)
  expectEqual("after five errors, errors" .. at, game.tsm.errors, 5)
  if not isClosed then -- 8 items for 1 silver, of which the first cloth has 1 gold by TSM
    game.wait(60)
    expect("after five errors", game, "4g 80s | 00:01:00 | 0c | 8s | 8s", SECOND_MISSED .. " | Sell Price | Pause",
      "light")
    expectEqual("after five errors, line and row", game.shown(), "64g 20s | 1g 7s")
  end
  game.switchTSM(false)
  game.switchTSM(true)
  expectEqual("after five errors and a click" .. at, game.hasSecondValue(), false)
  if not isClosed then expectEqual("after five errors and a click, line and row", game.shown(), "none") end

  local saved = game.leave()
  saved.market = sellAll
  game = newGame(saved, 1000, "reload", nil, newPrices())
  game.lootItem(CLOTH)
  expectEqual("after /reload" .. at, game.second(), "19800, some missed")
end

do -- "Usual loot at the limit": the line and the row keep their sums, also after /reload and in the history
  local market = function(tsm)
    sellAll(tsm)
    tsm.prices["i:" .. CLOTH] = 99999999999 -- 9,999,999 gold 99 silver 99 copper
  end
  local game = newMarket({ market = market })
  game.lootItem(CLOTH, 10)
  expectEqual("just below the limit", game.shown(), "-- | 99,999,999g 99s 90c")
  game.lootCoins(5, 0)
  expectEqual("above the limit", game.shown(), "-- | 100,000,000g 4s 90c")
  game.pass(60)
  local saved = game.leave()
  saved.market = market
  game = newGame(saved, 1000, "reload", nil, newPrices())
  -- 1,000,000,000,490 copper in one minute, rounded down to full silver
  expectEqual("above the limit after /reload", game.shown(), "6,000,000,002g 94s | 100,000,000g 4s 90c")
  expect("above the limit after /reload", game, "9g | 00:01:00 | 5s | 10s | 15s", " | Sell Price | Pause", "light")
  game.lootItem(SWORD)
  expectEqual("an item above the limit", game.shown(), "6,000,000,003g 54s | 100,000,000g 5s 90c")
  game.press("Reset")
  expectEqual("above the limit, history", game.history(), TUESDAY .. " Duskwood Anna 60 1600")
  expectEqual("above the limit, the second value in the history", game.second(1), "999999998990")
end

do -- The fifth error in the middle of what one frame has brought: the item behind it counts as missed at once.
  local links, prices = {}, {}
  for index = 1, 6 do links[index] = SWORD:gsub("2488", index) end
  local game = newMarket({ market = function(tsm)
    tsm.run()
    for _, link in ipairs(links) do tsm.prices["i:" .. link] = function() error("an error of TradeSkillMaster") end end
  end }, prices)
  for _, link in ipairs(links) do game.lootItem(link) end
  for _, link in ipairs(links) do prices[link] = 100 end
  game.fire("GET_ITEM_INFO_RECEIVED", 1, true)
  game.nextFrame()
  expectEqual("six errors in one frame, items", game.session().items, 600)
  expectEqual("six errors in one frame, errors", game.tsm.errors, 5)
  expectEqual("six errors in one frame", game.second(), "nil, some missed")
end

do -- TSM gets its prices in the middle of a session. No is asked again each time.
  local game = newMarket({ market = function() end })
  expectEqual("not installed, whether there is a second value", game.hasSecondValue(), false)
  game.lootItem(CLOTH)
  sellAll(game.tsm)
  expectEqual("TSM has come, whether there is a second value", game.hasSecondValue(), true)
  game.lootItem(CLOTH)
  expectEqual("TSM has come", game.second(), "9900, some missed")
end

do -- The first question to TSM, which only asks whether it has prices, comes after the vendor amounts too.
  local game, seen
  game = newMarket({ market = function(tsm)
    sellAll(tsm)
    tsm.prices["i:2589"] = function()
      if not game then return nil end -- no price while the tracker opens
      seen = seen or game.session().items .. " " .. tostring(next(game.session().waiting))
      return 22
    end
  end })
  game.lootItem(SWORD, 3)
  expectEqual("what is counted when TSM is asked first", seen, "300 nil")
  expectEqual("the second value after the first question", game.second(), "29700")
end

-- What counts as on, and that neither switch is that of the other
for name, case in pairs({
  ["missing"] = { nil, true }, ["false"] = { false, false }, ["true"] = { true, true }, ["a text"] = { "off", true },
  ["a number"] = { 0, true }, ["a table"] = { {}, true },
}) do
  for _, isRowOn in ipairs({ false, true }) do
    local at = (" while the choice is %s and the price row is %s"):format(name, isRowOn and "on" or "off")
    local account = {}
    if not isRowOn then account.tsmPrices = false end
    local game = newMarket({ character = { trackerTSM = case[1] }, account = account })
    game.lootItem(CLOTH)
    expectEqual("the second value" .. at, game.second(), case[2] and "9900" or "nil, some missed")
    expectEqual("whether there is one" .. at, game.hasSecondValue(), case[2])
    expectEqual("whether it is shown" .. at, game.shown(), case[2] and "-- | 1g" or "none")
    local isOn, isOnInRow = game.isTSMOn()
    expectEqual("on in the tracker" .. at, isOn, case[2])
    expectEqual("on in the price row" .. at, isOnInRow, isRowOn)
    game.switchTSM(false)
    game.switchTSM(true)
    expectEqual("the price row after both clicks" .. at, select(2, game.isTSMOn()), isRowOn)
  end
end

do -- Two characters with different switches. The history belongs to both.
  local function play(saved, name)
    saved.market = sellAll
    local game = newGame(saved, 1000, "login", nil, newPrices())
    game.player = name
    if not game.isOpen() then game.type("tracker") end
    return game
  end
  local function farm(game)
    game.press("Start")
    game.lootItem(CLOTH)
    game.lootCoins(1, 0)
    game.pass(60)
    game.press("Reset")
  end
  local anna = play({}, "Anna")
  anna.switchTSM(false)
  farm(anna)
  local annaSaved = anna.leave()
  local berta = play({ account = annaSaved.account }, "Berta")
  expectEqual("the other character has its own switch", berta.isTSMOn(), true)
  farm(berta)
  expectEqual("both, history", berta.history(),
    TUESDAY .. " Duskwood Berta 60 200, " .. TUESDAY .. " Duskwood Anna 60 200")
  expectEqual("saved with the switch on", berta.second(1), "9900")
  expectEqual("saved with the switch off", berta.second(2), "nil")
  anna = play({ account = berta.leave().account, character = annaSaved.character }, "Anna")
  expectEqual("the first character still has it off", anna.isTSMOn(), false)
  expectEqual("the first character has no second value", anna.hasSecondValue(), false)
  expectEqual("what was saved with it is still there", anna.second(1), "9900")
end

-- A session with only coins has a second value too, if TSM is on at Reset.
for _, isOn in ipairs({ false, true }) do
  local game = newMarket()
  game.switchTSM(isOn)
  game.lootCoins(5, 0)
  game.pass(60)
  expectEqual("only coins", game.second(), "nil")
  game.press("Reset")
  expectEqual("only coins, saved while TSM is " .. (isOn and "on" or "off"), game.second(1), isOn and "0" or "nil")
end

do -- v0.0.14-alpha takes a session with everything new in it for a good one. This is its isUsable, of commit 673938f.
  local function isUsable(saved)
    if type(saved) ~= "table" or type(saved.waiting) ~= "table" then return false end
    for link, count in pairs(saved.waiting) do
      if type(link) ~= "string" or type(count) ~= "number" then return false end
    end
    return type(saved.activeSeconds) == "number" and type(saved.coins) == "number" and type(saved.items) == "number"
  end
  local game = newMarket()
  game.lootCoins(1, 0)
  game.lootItem(CLOTH)
  game.switchTSM(false)
  game.lootItem(SWORD)
  game.prices[HERB] = nil
  game.lootItem(HERB)
  game.session().isCut, game.session().isUnlisted = true, true
  local session = game.leave().character.session
  for _, field in ipairs({ "lines", "isCut", "isUnlisted", "listed", "secondMore", "secondMissed" }) do
    assert(session[field] ~= nil, "the session has no " .. field)
  end
  expectEqual("v0.0.14-alpha takes the session", isUsable(session), true)

  -- That version loots 1 gold and counts the herb, and then this one goes on.
  session.coins, session.items, session.waiting = session.coins + 10000, session.items + 100, {}
  game = newGame({ character = { session = session }, market = sellAll }, 1000, "login", nil, newPrices())
  expectEqual("after v0.0.14-alpha, values", game.values(), "-- | 00:00:00 | 1g 1s | 3s | 1g 4s")
  expectEqual("after v0.0.14-alpha, the second value", game.second(), "9900, some missed")
end

-- "The same session three times", and with odd answers and the switch off: the vendor amounts, everything else that the
-- window shows and the saved entry are the same, apart from the second value.
do
  local MARKETS = {
    ["without TSM"] = function() end,
    ["with TSM"] = sellAll,
    ["with a TSM that fails at every question"] = function(tsm)
      sellAll(tsm)
      tsm.isBroken = true
    end,
    ["with a TSM that fails for one item"] = function(tsm)
      sellAll(tsm)
      tsm.prices["i:" .. SWORD] = function() error("an error of TradeSkillMaster") end
    end,
    ["with odd answers"] = function(tsm)
      sellAll(tsm)
      tsm.prices["i:" .. CLOTH], tsm.prices["i:" .. SWORD], tsm.prices["i:" .. HERB] = 1e300, "text", -5
    end,
    ["with one odd price"] = function(tsm) -- 900,000 gold
      sellAll(tsm)
      tsm.prices["i:" .. CLOTH] = 9000000000
    end,
  }
  -- How much more the entry has by the second value: 9,900 for each of 8 cloth, 3 swords and 2 herbs
  local SECOND = {
    ["without TSM"] = "nil", ["with TSM"] = "128700", ["with a TSM that fails at every question"] = "nil",
    ["with a TSM that fails for one item"] = "99000", ["with odd answers"] = "0",
    ["with one odd price"] = "72000048700", -- 8 times 8,999,999,900, and 5 times 9,900
  }
  -- What the window shows of it before Reset, after 101 seconds: 3s 8c + 2s in coins, 13 items for 1 silver each, and
  -- that much more. That is 18s 8c, and 6g 44s in an hour.
  local SHOWN = {
    ["with TSM"] = "465g 17s | 13g 5s 8c", ["with a TSM that fails for one item"] = "359g 31s | 10g 8s 8c",
    ["with odd answers"] = "6g 44s | 18s 8c", ["with one odd price"] = "256,633,843g 39s | 7,200,005g 5s 8c",
  }
  for _, form in ipairs({ "large", "small", "closed" }) do
    local expected
    for _, name in ipairs({ "without TSM", "with TSM", "with a TSM that fails at every question",
      "with a TSM that fails for one item", "with odd answers", "with one odd price" }) do
      for _, isOn in ipairs({ true, false }) do
        local at = ("%s, the switch %s, window %s"):format(name, isOn and "on" or "off", form)
        local seen = {}
        local game = newMarket({ market = MARKETS[name] }, { [CLOTH] = 100, [HERB] = 100 })
        if not isOn then game.switchTSM(false) end
        if form == "small" then game.clickArrow("Minimize") end
        if form == "closed" then game.close() end
        local function look()
          local session = game.session()
          table.insert(seen, ("%s %s"):format(session.coins, session.items))
          if form == "closed" then return end
          expectEqual("whether there is a second value " .. at, game.shown() ~= "none", isOn and SHOWN[name] ~= nil)
          expectEqual("the width " .. at, game.BaggregateTracker.width, 252)
          -- Its note takes the place of the one about the share.
          table.insert(seen, form == "small" and game.small():gsub(" | Auction | [^|]+ |", " |")
            or game.values() .. game.words():gsub(SECOND_MISSED, GROUP_SHARE) .. game.signs() .. game.bar())
        end
        game.lootCoins(3, 8)
        game.lootItem(CLOTH, 5)
        look()
        game.lootItem(SWORD, 2)
        game.shareCoins(2)
        game.wait(1)
        look()
        local saved = game.leave()
        saved.market = MARKETS[name]
        game = newGame(saved, 1000, "reload", nil, { [CLOTH] = 100, [HERB] = 100 })
        look()
        game.arrive(SWORD, 100)
        game.nextFrame()
        game.lootItem(SWORD)
        game.lootItem(HERB, 2)
        game.lootItem(CLOTH, 3)
        game.wait(100)
        look()
        saved = game.leave()
        saved.market = MARKETS[name]
        game = newGame(saved, 1000, "login", nil, newPrices())
        look()
        if form == "closed" then game.type("tracker") end
        if form == "small" then game.clickArrow("Maximize") end
        expectEqual("what is shown of it " .. at, game.shown(), isOn and SHOWN[name] or "none")
        game.press("Reset")
        table.insert(seen, game.history() .. " " .. game.values() .. " " .. game.words())
        local entry = game.entry(1)
        table.insert(seen, #entry.lines .. " " .. game.savedZones())

        local text = table.concat(seen, "\n")
        expected = expected or text
        expectEqual("the same session " .. at, text, expected)
        expectEqual("the second value " .. at, tostring(entry.secondMore), isOn and SECOND[name] or "nil")
        entry.lines, entry.secondMore, entry.secondMissed = nil, nil, nil
        expectEqual("the entry " .. at, (standIns.listFields(entry):gsub("table: [^,]+", "{}")),
          "character Anna, copper 1808, isIncomplete false, seconds 101, startedAt " .. TUESDAY
            .. ", zone Duskwood, zones {}")
      end
    end
  end
end

-- The second value in the window: the line "Auction" below the number, and in the large form the row "Auction" below
-- Total. The heights are from the build sheet. The widths are those without TSM until its note needs more: that has 38
-- letters, the longest other one 31. At 200% they are 38 x 10 = 380 wide here.

local SIZE_WITH_TSM, SMALL_SIZE_WITH_TSM = "252 294", "252 100"
local SIZE_WITH_TSM_AT_200, SMALL_SIZE_WITH_TSM_AT_200 = 32 + 380 .. " 418", 32 + 380 .. " 152"

-- A session of half an hour that runs, with TSM, and with the window dragged to 500 600. fields: of the session.
-- saved, texts, prices: more for newGame
local function newHalfHour(fields, saved, texts, prices)
  local character = savedSession({ activeSeconds = 1800, runningSince = 7, lines = {} }).character
  for key, value in pairs(fields or {}) do character.session[key] = value end
  character.session.listed = character.session.coins + character.session.items
  saved = saved or {}
  saved.character, saved.market = character, saved.market or sellAll
  local game = newGame(saved, 1000, "reload", texts, prices or newPrices())
  game.drag(500, 600)
  return game
end

do -- "Half an hour"
  local game = newHalfHour({ coins = 5000 })
  game.tsm.prices["i:" .. CLOTH] = 1000
  game.lootItem(CLOTH)
  expect("half an hour", game, "1g 2s | 00:30:00 | 50s | 1s | 51s", " | Sell Price | Pause", "light")
  expectEqual("half an hour, the second value", game.shown(), "1g 20s | 60s")
  game.clickArrow("Minimize")
  expectEqual("half an hour, small", game.small(), "1g 2s | 00:30:00 | Auction | 1g 20s | pause | light")
end

do -- "First minute", and pale while a price is missing. game.shown compares line and row with the number.
  local game = newGame({ market = sellAll }, 1000, "login", nil, newPrices())
  game.type("tracker")
  expectEqual("no session", game.shown(), "-- | --")
  game.press("Start")
  expectEqual("start", game.shown(), "-- | 0c")
  game.wait(40)
  game.lootCoins(3, 0)
  game.lootItem(CLOTH)
  expectEqual("first minute, values", game.values(), "-- | 00:00:40 | 3s | 1s | 4s")
  expectEqual("first minute", game.shown(), "-- | 1g 3s")
  game.wait(20)
  expectEqual("the minute is full, values", game.values(), "2g 40s | 00:01:00 | 3s | 1s | 4s")
  expectEqual("the minute is full", game.shown(), "61g 80s | 1g 3s")
  game.wait(9)
  expectEqual("between two tens", game.shown(), "61g 80s | 1g 3s")
  game.wait(1)
  expectEqual("70 seconds", game.shown(), "52g 97s | 1g 3s")

  game.prices[SWORD] = nil
  game.lootItem(SWORD)
  expectEqual("a price is missing, before the next second", game.signs(), "light")
  game.wait(1)
  expectEqual("a price is missing", game.signs(), "light, dimmed")
  expectEqual("a price is missing, the second value", game.shown(), "52g 22s | 1g 3s")
  game.clickArrow("Minimize")
  expectEqual("a price is missing, small", game.BaggregateTracker.number.alpha, 0.65)
  expectEqual("a price is missing, the second value, small", game.shown(), "52g 22s")
  game.arrive(SWORD, 100)
  game.nextFrame()
  expectEqual("the price is there", game.BaggregateTracker.number.alpha, 1)
  expectEqual("the price is there, small", game.shown(), "102g 92s") -- 2g 3s in 71 seconds
  game.clickArrow("Maximize")
  game.press("Reset")
  expectEqual("after Reset", game.shown(), "-- | --")
end

-- Sizes and places in every state. lines: upper edge and height of the line, of Total and of the row below it. places:
-- as in the test of the small form, with the time 16 or 30 lower, and the play button half of that.
for _, case in ipairs({
  { scale = 1, large = SIZE_WITH_TSM, small = SMALL_SIZE_WITH_TSM, corner = "16 597", lines = "54 16, 198 24, 222 24",
    places = "58 1 142 0, 196 -3 28 28, 224 -3 28 28, 100 70 56 16, 164 72 36 12, 12 41 32 32" },
  { scale = 2, large = SIZE_WITH_TSM_AT_200, small = SMALL_SIZE_WITH_TSM_AT_200, corner = "16 659",
    lines = "78 30, 288 36, 324 36",
    places = "58 1 302 0, 356 -3 28 28, 384 -3 28 28, 152 108 112 30, 272 114 54 18, 12 67 32 32" },
}) do
  local game = newGame({ scale = case.scale, market = sellAll }, 1000, "login", nil, newPrices())
  game.type("tracker")
  local buttons
  local function expectPlaces(name)
    local at = (", %s, Text Size %d"):format(name, case.scale)
    for _, form in ipairs({ "large", "small" }) do
      expectEqual("size with TSM, " .. form .. at, game.size(), case[form])
      expectEqual("corner with TSM, " .. form .. at, game.corner(), case.corner)
      expectEqual("places with TSM, " .. form .. at, game.smallLayout(), case.places)
      if form == "large" then
        expectEqual("line, Total and row" .. at, game.secondPlaces(), case.lines)
        buttons = buttons or game.layout()
        expectEqual("buttons with TSM" .. at, game.layout(), buttons)
      end
      game.clickArrow(form == "large" and "Minimize" or "Maximize")
    end
  end
  expectPlaces("no session")
  game.press("Start")
  expectPlaces("start")
  game.wait(60)
  game.lootItem(CLOTH, 99)
  expectPlaces("loot")
  game.switchTSM(false)
  game.lootItem(CLOTH)
  game.shareCoins(2)
  game.switchTSM(true)
  expectEqual("the note", game.words(), SECOND_MISSED .. " | Sell Price | Pause")
  expectPlaces("the note")
  game.fire("CHAT_MSG_LOOT", HIDDEN)
  game.lootItem("another item")
  game.wait(1)
  expectPlaces("incomplete and loading")
  game.press("Pause")
  expectPlaces("paused")
  game.press("Reset")
  expectPlaces("after Reset")
end

-- Word and sum stand in the middle of the window together, as the player sees them, with 6 times the Text Size between
-- them and at most 2 more, because widths are rounded up. The last coins of the row end where those of Total end.
for _, scale in ipairs({ 1, 2 }) do
  for _, isColorblind in ipairs({ false, true }) do
    local at = (", Text Size %d, %s"):format(scale, isColorblind and "letters" or "coins")
    local game = newHalfHour({ coins = 5001 }, { scale = scale, hasCoins = true })
    game.set("isColorblind", isColorblind)
    local function look(name)
      local width = game.BaggregateTracker.width
      local wordLeft, wordRight = game.see("word")
      local left, right = game.see("sum")
      expectNear("middle of the line" .. name .. at, (wordLeft + right) / 2, (18 + width - 14) / 2)
      local gap = left - wordRight
      assert(gap > 6 * scale - 1e-6 and gap < 6 * scale + 2, "between word and sum" .. name .. at .. ": " .. gap)
      local _, rowRight = game.see("Auction copper")
      expectNear("end of the row" .. name .. at, rowRight, width - 14)
    end
    look(", one coin")
    game.lootItem(CLOTH, 3)
    look(", two coins")
    game.press("Reset")
    look(", no session")
  end
end

do -- "More than 88,888 gold", by the second value alone. The sizes are those of the same amount in Total, see above,
  -- and 24 more, because "Auction" is two letters longer than "Coins".
  local game = newHalfHour({ coins = 2, activeSeconds = 7200 }, { scale = 2, hasCoins = true })
  game.tsm.prices["i:" .. CLOTH] = 12345670000 / 5
  expectEqual("before a large second value, size", game.size(), SIZE_WITH_TSM_AT_200)
  game.lootItem(CLOTH, 5)
  expectEqual("a large second value, values", standIns.dropCoins(game.values()), "2s 51c | 02:00:00 | 2c | 5s | 5s 2c")
  expectEqual("a large second value", standIns.dropCoins(game.shown()), "617,283g 50s | 1,234,567g 2c")
  expectEqual("a large second value, size", game.size(), 32 + 381 .. " 418")
  expectEqual("a large second value, corner", game.corner(), "500 600")
  assert(game.see("Auction gold") >= 18 + 24 + 8 + 84 + 16, "a name lies on the gold of the second value")
  local _, right = game.see("Auction copper")
  expectNear("end of a large second value", right, 32 + 381 - 14)
  game.clickArrow("Minimize")
  expectEqual("a large second value, size when small", game.size(), 32 + 381 .. " 152")
  game.switchTSM(false)
  expectEqual("without the large second value, size", game.size(), SMALL_SIZE_AT_200)
end

-- 100,000,000 gold is the most that a price of TSM may bring it to. Coins that come afterwards lift the sum above it.
for _, form in ipairs({ "large", "small" }) do
  local game = newHalfHour()
  if form == "small" then game.clickArrow("Minimize") end
  game.tsm.prices["i:" .. CLOTH] = 1e12 - 200
  game.lootItem(CLOTH)
  expectEqual("just below the highest, " .. form, game.shown(),
    form == "small" and "199,999,999g 96s" or "199,999,999g 96s | 99,999,999g 98s")
  game.lootCoins(3, 8)
  expectEqual("above the highest, " .. form, game.shown(),
    form == "small" and "200,000,000g 2s" or "200,000,000g 2s | 100,000,000g 1s 8c")
  game.wait(10)
  if form == "small" then game.clickArrow("Maximize") end
  expect("above the highest, " .. form, game, "8s 11c | 00:30:10 | 3s 8c | 1s | 4s 8c", " | Sell Price | Pause",
    "light")
  game.press("Reset")
  expectEqual("above the highest, saved, " .. form, game.entry(1).copper, 408)
end

do -- An item that no vendor buys changes the second value at once, and nothing lights up for it in Items.
  local game = newHalfHour({ coins = 100 })
  game.prices[SWORD], game.tsm.prices["i:" .. SWORD] = 0, 3000
  game.lootItem(SWORD)
  expectEqual("only a TSM price, values", game.values(), "2s | 00:30:00 | 1s | 0c | 1s")
  expectEqual("only a TSM price", game.shown(), "62s | 31s")
  expectEqual("only a TSM price, motion", game.motion(), "")
  game.prices[HERB], game.tsm.prices["i:" .. HERB] = 800, 500
  game.lootItem(HERB)
  expectEqual("below the vendor price, values", game.values(), "18s | 00:30:00 | 1s | 8s | 9s")
  expectEqual("below the vendor price", game.shown(), "72s | 36s")
  game.prices[CLOTH], game.tsm.prices["i:" .. CLOTH] = 0, nil
  game.lootItem(CLOTH)
  expectEqual("no price at all", game.shown(), "72s | 36s")
end

do -- Where only coins count, the row has them alone too, as Total. The line follows the number, which counts all.
  local game = newHalfHour({ coins = 5000, items = 300, secondMore = 9700 }, nil, KOREAN)
  expectEqual("only coins count, values", game.values(), "1g 6s | 00:30:00 | 50s | -- | 50s")
  expectEqual("only coins count", game.shown(), "3g | 50s")
end

do -- "Switched on in the middle" and "Switched off in the middle", as the window shows them
  local game = newHalfHour()
  game.switchTSM(false)
  expectEqual("switched off, size", game.size(), SIZE)
  game.lootItem(CLOTH, 100)
  expect("counted while it was off", game, "2g | 00:30:00 | 0c | 1g | 1g", " | Sell Price | Pause", "light")
  game.switchTSM(true)
  expectEqual("switched on, at once", game.shown(), "2g | 1g")
  expectEqual("switched on, note", game.words(), SECOND_MISSED .. " | Sell Price | Pause")
  expectEqual("switched on, size", game.size(), SIZE_WITH_TSM)
  expectEqual("switched on, corner", game.corner(), "500 600")
  game.lootItem(SWORD)
  expectEqual("loot after switching on, values", game.values(), "2g 2s | 00:30:00 | 0c | 1g 1s | 1g 1s")
  expectEqual("loot after switching on", game.shown(), "4g | 2g")
  game.switchTSM(false)
  expectEqual("switched off again", game.shown(), "none")
  expectEqual("switched off again, size", game.size(), SIZE)
  expectEqual("switched off again, corner", game.corner(), "500 600")
  expect("switched off again", game, "2g 2s | 00:30:00 | 0c | 1g 1s | 1g 1s", " | Sell Price | Pause", "light")
  game.switchTSM(true)
  expectEqual("switched on again", game.shown(), "4g | 2g")

  -- The same while the window is closed or the interface hidden: the next look at it is right.
  for name, act in pairs({
    ["the window was closed"] = function(isOn)
      game.close()
      local texts = game.texts
      game.switchTSM(isOn)
      expectEqual("texts written while closed", game.texts, texts)
      game.type("tracker")
    end,
    ["the interface was hidden"] = function(isOn)
      game.showInterface(false)
      game.switchTSM(isOn)
      game.showInterface(true)
    end,
  }) do
    act(false)
    expectEqual("switched off while " .. name, game.shown() .. ", " .. game.size(), "none, " .. SIZE)
    act(true)
    expectEqual("switched on while " .. name, game.shown() .. ", " .. game.size(), "4g | 2g, " .. SIZE_WITH_TSM)
    expectEqual("corner after " .. name, game.corner(), "500 600")
  end
end

do -- "Only coins without TSM"
  local game = newHalfHour({ coins = 5000 })
  game.switchTSM(false)
  game.lootCoins(3, 0)
  game.switchTSM(true)
  expectEqual("only coins, switched on in the middle", game.shown(), "1g 6s | 53s")
  expectEqual("only coins, no note", game.words(), " | Sell Price | Pause")
end

-- TSM gets its prices while the window is open. No is asked again whenever amounts are drawn, and at each measuring.
-- Then the yes stays, and nothing is asked any more.
for name, act in pairs({
  ["ten seconds"] = function(game) game.wait(10) end,
  ["coins"] = function(game) game.lootCoins(1, 0) end,
  ["an item"] = function(game) game.lootItem(SWORD) end,
  ["Pause"] = function(game, form)
    if form == "small" then game.clickPlay() else game.press("Pause") end
  end,
  ["the next opening"] = function(game)
    game.close()
    game.type("tracker")
  end,
  ["another form"] = function(game)
    local isSmall = game.BaggregateTracker.smallBody:IsVisible()
    game.clickArrow(isSmall and "Maximize" or "Minimize")
    game.clickArrow(isSmall and "Minimize" or "Maximize")
  end,
}) do
  for _, form in ipairs({ "large", "small" }) do
    local at = (" with %s, %s"):format(name, form)
    local game = newHalfHour(nil, { market = function() end })
    if form == "small" then game.clickArrow("Minimize") end
    game.lootItem(CLOTH)
    expectEqual("before TSM comes" .. at, game.shown(), "none")
    expectEqual("size before TSM comes" .. at, game.size(), form == "small" and SMALL_SIZE or SIZE)
    sellAll(game.tsm)
    expectEqual("nobody has asked yet" .. at, game.shown(), "none")
    act(game, form)
    assert(game.shown() ~= "none", "TSM has not come" .. at)
    expectEqual("size when TSM has come" .. at, game.size(), form == "small" and SMALL_SIZE_WITH_TSM or SIZE_WITH_TSM)
    expectEqual("corner when TSM has come" .. at, game.corner(), "500 600")
    if form == "large" then
      expectEqual("note when TSM has come" .. at, game.words(),
        ("%s | Sell Price | %s"):format(SECOND_MISSED, name == "Pause" and "Resume" or "Pause"))
    end
    game.tsm.takeCounts()
    game.wait(20)
    game.lootCoins(1, 0)
    expectEqual("what is asked after a yes" .. at, game.tsm.takeCounts(), "")
  end
end

do -- In the middle of a drag it waits for the next drawing.
  local game = newHalfHour(nil, { market = function() end })
  sellAll(game.tsm)
  game.startDrag(500, 600)
  game.lootCoins(1, 0)
  expectEqual("TSM comes while the window is dragged", game.shown() .. ", " .. game.size(), "none, " .. SIZE)
  game.BaggregateTracker.scripts.OnDragStop(game.BaggregateTracker)
  game.wait(10)
  expectEqual("TSM has come while the window was dragged", game.shown() .. ", " .. game.size(),
    "1s 98c | 1s, " .. SIZE_WITH_TSM) -- 100 in 1,810 seconds are 198 in an hour
end

-- "Small with TSM", at the lower edge of the screen, and the large form there. The window goes up as far as it must,
-- and comes back when there is room again.
for name, come in pairs({
  ["with a click"] = function(game) game.switchTSM(true) end,
  ["by itself"] = function(game)
    sellAll(game.tsm)
    game.lootCoins(1, 0)
  end,
}) do
  local function start()
    local game = newHalfHour(nil, { market = name == "by itself" and function() end or nil })
    if name == "with a click" then game.switchTSM(false) end
    return game
  end
  local game
  local function expectPlace(what, size, corner, saved)
    expectEqual(("%s, %s, size"):format(what, name), game.size(), size)
    expectEqual(("%s, %s, corner"):format(what, name), game.corner(), corner)
    expectEqual(("%s, %s, saved"):format(what, name), game.savedWindow(), "isOpen true" .. saved)
  end

  game = start()
  game.clickArrow("Minimize")
  game.drag(300, 500)
  come(game)
  expectPlace("small with room", SMALL_SIZE_WITH_TSM, "300 500", ", isSmall true")

  game = start()
  game.clickArrow("Minimize")
  game.drag(300, 84)
  come(game)
  expectPlace("small at the edge", SMALL_SIZE_WITH_TSM, "300 100", ", isSmall true, top 84")
  game.clickArrow("Maximize")
  expectPlace("small at the edge, Maximize", SIZE_WITH_TSM, "300 294", ", isSmall false, top 84")
  game.clickArrow("Minimize")
  expectPlace("small at the edge, Minimize", SMALL_SIZE_WITH_TSM, "300 100", ", isSmall true, top 84")
  game.switchTSM(false)
  expectPlace("small at the edge, switched off", SMALL_SIZE, "300 84", ", isSmall true")

  game = start()
  game.drag(300, 254)
  come(game)
  expectPlace("large at the edge", SIZE_WITH_TSM, "300 294", ", top 254")
  game.clickArrow("Minimize")
  expectPlace("large at the edge, Minimize", SMALL_SIZE_WITH_TSM, "300 254", ", isSmall true")
  game.clickArrow("Maximize")
  expectPlace("large at the edge, Maximize", SIZE_WITH_TSM, "300 294", ", isSmall false, top 254")
  game.switchTSM(false)
  expectPlace("large at the edge, switched off", SIZE, "300 254", ", isSmall false")
end

-- The first look after a login has the second value, without anything else happening.
for _, arrival in ipairs({ "login", "reload" }) do
  for _, form in ipairs({ "large", "small" }) do
    local game = newHalfHour({ coins = 5000 })
    if form == "small" then game.clickArrow("Minimize") end
    local saved = game.leave()
    saved.market = sellAll
    game = newGame(saved, 1000, arrival)
    expectEqual(("first look after a %s, %s"):format(arrival, form), game.shown() .. ", " .. game.size(),
      form == "small" and "1g, " .. SMALL_SIZE_WITH_TSM or "1g | 50s, " .. SIZE_WITH_TSM)
  end
end

-- "Without TSM": for whatever reason there is no second value, the tracker looks as it did before there was one.
for name, market in pairs({
  ["not installed"] = function() end,
  ["switched off in the list"] = function(tsm) tsm.isInstalled = true end,
  ["not loaded"] = function(tsm) tsm.isInstalled, tsm.isSwitchedOn = true, true end,
  ["without its desktop app"] = function(tsm)
    sellAll(tsm)
    tsm.prices["i:2589"] = nil
  end,
  ["fails at every question"] = function(tsm)
    sellAll(tsm)
    tsm.isBroken = true
  end,
  ["the switch is off"] = sellAll,
}) do
  local saved = { scale = 1, market = market, character = { trackerWindow = { isOpen = true } } }
  if name == "the switch is off" then saved.character.trackerTSM = false end
  expectEqual("no session, " .. name, measureForms(newGame(saved, 1000, "login")), AT_100)
  saved.scale = 2
  expectEqual("no session at 200%, " .. name, measureForms(newGame(saved, 1000, "login")), AT_200)

  local game = newHalfHour({ coins = 5000 }, { market = market })
  if name == "the switch is off" then game.switchTSM(false) end
  game.lootItem(CLOTH)
  game.wait(10)
  expect("a session, " .. name, game, "1g 1s | 00:30:10 | 50s | 1s | 51s", " | Sell Price | Pause", "light")
  expectEqual("a session, size, " .. name, game.size(), SIZE)
  expectEqual("a session, a word about auction prices, " .. name, game.saysAuction(game.BaggregateTracker), false)
  -- "Without auction prices": pointing says nothing about them either, in both forms and with every note.
  for _, place in ipairs({ "clock", "Total" }) do
    game.moveTo(place)
    expectEqual(("pointing at the %s, %s"):format(place, name), game.strips() .. game.tooltip(), "")
  end
  game.clickArrow("Minimize")
  expectEqual("a session, small, " .. name, game.small(), "1g 1s | 00:30:10 | pause | light")
  expectEqual("a session, small, size, " .. name, game.size(), SMALL_SIZE)
  game.shareCoins(2)
  game.fire("CHAT_MSG_LOOT", HIDDEN)
  game.pointAt("window")
  expectEqual("pointing at the small one, " .. name, game.tooltip(), "TOPLEFT at BOTTOMLEFT 4 -4 "
    .. "Total: 53s\nCoins: 52s (gold)\nItems: 1s (gold)\n\n" .. INCOMPLETE .. " (white)\n" .. GROUP_SHARE .. " (white)")
end

-- "Where TSM does not appear": the entry at the minimap, the line in the chat after a login and the XP tracker say the
-- same with TSM as without it.
for _, isClosed in ipairs({ false, true }) do
  local seen = {}
  for index, market in ipairs({ function() end, sellAll }) do
    local saved = farmed({ isIncomplete = true, waiting = { [SWORD] = 1 } })
    saved.character.trackerWindow, saved.market = { isOpen = not isClosed }, market
    local game = newGame(saved, 1000, "login")
    game.wait(5)
    game.pointAtEntry()
    seen[index] = table.concat(game.chat, "\n") .. "\n" .. game.tooltip()
    assert(seen[index]:find("Gold per Hour: 4g 82s", 1, true), "the entry has no gold per hour")
    expectEqual("lines in the chat", #game.chat, isClosed and 1 or 0)
    assert(not seen[index]:find("TSM") and not seen[index]:find("Auction"), "TSM in the chat or at the minimap")

    if isClosed then game.type("tracker") end
    game.type("xp")
    expectEqual("TSM in the gold tracker", game.saysAuction(game.BaggregateTracker), index == 2)
    expectEqual("TSM in the XP tracker", game.saysAuction(game.BaggregateXP), false)
    expectEqual("a second line in the XP tracker", rawget(game.BaggregateXP, "secondLine"), nil)
  end
  expectEqual("chat and minimap with TSM", seen[2], seen[1])
end

-- Switched off and on

local OFF_LINE = "Baggregate: The gold tracker is turned off. Turn it back on with /baggregate options."

-- While the tracker is off, there is no window, no tick and nothing that listens to loot. waits: whether an item still
-- waits for its price.
local function expectOff(name, game, waits)
  expectEqual(name .. ", window", game.BaggregateTracker:IsShown(), false)
  expectEqual(name .. ", tickers", game.countTickers(), 0)
  expectEqual(name .. ", listens to", game.listens(), waits and "ITEM" or "")
end

for _, isClosed in ipairs({ false, true }) do
  for _, form in ipairs({ "large", "small" }) do
    local at = (", %s, window %s"):format(form, isClosed and "closed" or "open")
    local game = newGame(nil, 1000, "login", nil, { [CLOTH] = 13 })
    game.type("tracker")
    game.press("Start")
    if form == "small" then game.clickArrow("Minimize") end
    if isClosed then game.close() end
    game.lootCoins(5, 0)
    game.pass(70.5)
    game.switch(false)
    expectOff("switched off" .. at, game)
    expectEqual("the session" .. at, (standIns.listFields(game.session()):gsub("table: [^,]+", "{}")),
      "activeSeconds 70.5, coins 500, inZone 1, isIncomplete false, items 0, lines {}, listed 500, startedAt "
        .. TUESDAY .. ", waiting {}, zone Duskwood, zonedSeconds 70.5, zones {}")

    game.lootCoins(3, 0)
    game.lootItem(CLOTH)
    game.fire("CHAT_MSG_LOOT", HIDDEN)
    game.pass(300)
    game.tick()
    game.nextFrame()
    expectOff("loot while off" .. at, game)
    game.switch(true)
    expectEqual("open after switching on" .. at, game.isOpen(), not isClosed)
    expectEqual("tickers after switching on" .. at, game.countTickers(), 0)
    expectEqual("listens to after switching on" .. at, game.listens(), "")
    if isClosed then game.type("tracker") end
    if form == "small" then
      expectEqual("small after switching on" .. at, game.small(), "2g 55s | 00:01:10 | Paused | play")
      game.clickArrow("Maximize")
    end
    expect("switched on again" .. at, game, "2g 55s | 00:01:10 | 5s | 0c | 5s", " | Sell Price | Resume",
      "Paused, dark bars")
    game.pass(50)
    game.press("Resume")
    game.lootCoins(1, 0)
    game.wait(10)
    expect("resumed" .. at, game, "2g 68s | 00:01:20 | 6s | 0c | 6s", " | Sell Price | Pause", "light")
    game.press("Reset")
    expectEqual("in the history" .. at, game.history(), TUESDAY .. " Duskwood Anna 80.5 600")
  end
end

-- An item was looted before, and its price comes at some time. It counts once.
for name, act in pairs({
  ["while off"] = function(game)
    game.switch(false)
    expectOff("a price is missing", game, true)
    game.arrive(SWORD, 200)
    game.nextFrame()
    expectOff("a price while off", game)
    expectEqual("counted while off", game.session().items, 400)
    game.switch(true)
  end,
  ["after switching on"] = function(game)
    game.switch(false)
    game.switch(true)
    expect("a price is missing after switching on", game, "-- | 00:00:00 | 0c | 0c | 0c",
      FIRST_MINUTE .. " | " .. LOADING .. " | Resume", "Paused, dark bars, dimmed")
    game.arrive(SWORD, 200)
    game.nextFrame()
  end,
  ["in the same frame"] = function(game)
    game.arrive(SWORD, 200)
    game.switch(false)
    expectEqual("counts that are still to come", game.nextFrame(), 1)
    game.switch(true)
  end,
  ["in the same frame, off and on"] = function(game)
    game.arrive(SWORD, 200)
    game.switch(false)
    game.switch(true)
    game.nextFrame()
  end,
  ["after Resume"] = function(game)
    game.switch(false)
    game.switch(true)
    game.press("Resume")
    game.arrive(SWORD, 200)
    game.nextFrame()
    game.press("Pause")
  end,
}) do
  local game = newWaiting()
  act(game)
  game.fire("GET_ITEM_INFO_RECEIVED", 2488, true)
  game.nextFrame()
  expect("a price " .. name, game, "-- | 00:00:00 | 0c | 4s | 4s", FIRST_MINUTE .. " | Sell Price | Resume",
    "Paused, dark bars")
  expectEqual("listens to after a price " .. name, game.listens(), "")
end

-- The same over a login or a reload while the tracker is off
for _, arrival in ipairs({ "login", "reload" }) do
  for _, isKnown in ipairs({ false, true }) do
    local at = (", %s, price %s"):format(arrival, isKnown and "known at once" or "missing")
    local game = newWaiting()
    game.lootCoins(3, 0)
    game.switch(false)
    game = newGame(game.leave(), 1000, arrival, nil, { [SWORD] = isKnown and 200 or nil })
    expectOff("arrived while off" .. at, game, not isKnown)
    if not isKnown then
      game.arrive(SWORD, 200)
      game.nextFrame()
    end
    game = newGame(game.leave(), 1000, arrival, nil, { [SWORD] = 200 })
    expectOff("arrived again while off" .. at, game)
    game.switch(true)
    expect("counted once" .. at, game, "-- | 00:00:00 | 3s | 4s | 7s", FIRST_MINUTE .. " | Sell Price | Resume",
      "Paused, dark bars")
  end
end

-- The window comes back as it was, and no other window moves.
for _, isSmall in ipairs({ false, true }) do
  for _, corner in ipairs({ "dragged", "never dragged" }) do
    local at = (isSmall and ", small, " or ", large, ") .. corner
    local game = newGame(farmed(), 1000, "login")
    local plain = game.openPlain(252, 333)
    if corner == "dragged" then game.drag(500, 600) end
    if isSmall then game.clickArrow("Minimize") end
    game.type("")
    local before, saved = game.size() .. ", " .. game.corner(), game.savedWindow()
    local plainCorner = game.corner(plain)
    game.switch(false)
    expectEqual("the entry while off" .. at, game.goldEntry(), "gone")
    expectEqual("saved while off" .. at, game.savedWindow(), (saved:gsub("isOpen", "isOff true, isOpen", 1)))
    game.switch(true)
    expectEqual("size and place" .. at, game.size() .. ", " .. game.corner(), before)
    expectEqual("the other window" .. at, game.corner(plain), plainCorner)
    expectEqual("the entry after switching on" .. at, game.goldEntry(), "checked")
    expectEqual("saved after switching on" .. at, game.savedWindow(), saved)
    expectEqual("counts as dragged" .. at, game.BaggregateTracker:IsUserPlaced(), corner == "dragged")
    if isSmall then game.clickArrow("Maximize") else game.clickArrow("Minimize") end
  end
end

do -- pushed up from the lower edge
  local game = openSmall(farmed(), 1000, "login")
  game.drag(300, 84)
  game.clickArrow("Maximize")
  game.switch(false)
  expectEqual("pushed up, saved while off", game.savedWindow(), "isOff true, isOpen true, isSmall false, top 84")
  game.switch(true)
  expectEqual("pushed up, place", game.corner(), "300 254")
  game.clickArrow("Minimize")
  expectEqual("pushed up, small again", game.corner(), "300 84")
end

for name, arrive in pairs({
  ["at once"] = function(game) return game end,
  ["after a login"] = function(game) return newGame(game.leave(), 1000, "login") end,
}) do -- a closed window
  local game = newGame(farmed(), 1000, "login")
  game.close()
  game.switch(false)
  game = arrive(game)
  game.type("")
  expectEqual("closed, the entry while off, " .. name, game.goldEntry(), "gone")
  game.raised = nil
  game.switch(true)
  expectEqual("closed, open after switching on " .. name, game.isOpen(), false)
  expectEqual("closed, raised after switching on " .. name, game.raised, nil)
  expectEqual("closed, the entry after switching on " .. name, game.goldEntry(), "unchecked")
  expectEqual("closed, saved after switching on " .. name, game.savedWindow(), "isOpen false")
  game.clickGoldEntry()
  expectEqual("closed, opened with the entry " .. name, game.values(), "4g 82s | 00:42:17 | " .. FARMED)
end

-- Logging in while it is off
for _, arrival in ipairs({ "login", "reload" }) do
  for _, isSmall in ipairs({ false, true }) do
    local at = (", %s, after a %s"):format(isSmall and "small" or "large", arrival)
    local game = newGame(farmed({ runningSince = 7 }), 1000, "reload")
    game.wait(20)
    if isSmall then game.clickArrow("Minimize") end
    game.switch(false)
    for round = 1, 2 do
      game = newGame(game.leave(), 1000, arrival)
      local name = "round " .. round .. at
      expectOff(name, game)
      expectEqual("raised, " .. name, game.raised, nil)
      expectEqual("sounds, " .. name, #game.sounds, 0)
      expectEqual("time, " .. name, game.session().activeSeconds, 2557)
      game.lootCoins(3, 0)
      game.wait(30)
      game.fire("PLAYER_ENTERING_WORLD", false, false)
      expectOff("a loading screen, " .. name, game)
    end
    game.type("")
    expectEqual("the entry" .. at, game.goldEntry(), "gone")
    game.switch(true)
    expectEqual("the entry after switching on" .. at, game.goldEntry(), "checked")
    if isSmall then
      expectEqual("switched on" .. at, game.small(), "4g 78s | 00:42:37 | Paused | play")
      game.clickArrow("Maximize")
    end
    expect("switched on, large" .. at, game, "4g 78s | 00:42:37 | " .. FARMED, " | Sell Price | Resume",
      "Paused, dark bars")
    expectEqual("open after the next login" .. at, newGame(game.leave(), 1000, "login").isOpen(), true)
  end
end

-- v0.0.5-alpha does not know the switch, counts, and saves the session as running. Then this version comes back.
for _, arrival in ipairs({ "login", "reload" }) do
  local at = ", after a " .. arrival
  local game = newGame(farmed({ runningSince = 7 }), 1000, "reload")
  game.lootCoins(3, 0)
  game.wait(20)
  local saved = game.leave()
  assert(saved.character.session.runningSince, "the session is not saved as running")
  saved.character.trackerWindow.isOff = true
  for round = 1, 2 do
    game = newGame(saved, 5000, arrival)
    expectOff("running while off, round " .. round .. at, game)
    game.pass(400)
    game.lootCoins(3, 0)
    saved = game.leave()
    expectEqual("running while off, saved clock, round " .. round .. at, saved.character.session.runningSince, nil)
    expectEqual("running while off, saved time, round " .. round .. at, saved.character.session.activeSeconds, 2557)
  end
  game.switch(true)
  expect("running while off, switched on" .. at, game, "4g 83s | 00:42:37 | 1g 25s 35c | 2g 17s 80c | 3g 43s 15c",
    " | Sell Price | Resume", "Paused, dark bars")
end

do -- the command
  local game = newGame(farmed(), 1000, "login")
  game.type("")
  game.switch(false)
  for count, word in ipairs({ "tracker", "Tracker" }) do
    game.type(word)
    expectOff("the command while off", game)
    expectEqual("lines in the chat", #game.chat, count)
    expectEqual("the line in the chat", game.chat[count], OFF_LINE)
  end
  expectEqual("sounds of the command while off", #game.sounds, 0)
  expectEqual("the price row after the command", game.BaggregatePriceRow:IsVisible(), true)
  expectEqual("saved after the command", game.savedWindow(), "isOff true, isOpen true")
  game.switch(true)
  game.type("tracker")
  expectEqual("the command after switching on", game.isOpen(), false)
  expectEqual("the chat after switching on", #game.chat, 2)
end

-- Switched to what it is already
do
  local game = newGame(farmed({ runningSince = 7 }), 1000, "reload")
  game.type("tracker")
  local plain = game.openPlain(252, 333)
  game.type("tracker") -- beside the other window, which then closes
  plain:Hide()
  game.raised = nil
  local corner, texts, events = game.corner(), game.texts, game.listens()
  assert(corner ~= FIRST_CORNER, "it stands where it would open now")
  game.switch(true)
  expectEqual("on already, corner", game.corner(), corner)
  expectEqual("on already, raised", game.raised, nil)
  expectEqual("on already, texts written", game.texts, texts)
  expectEqual("on already, listens to", game.listens(), events)
  expectEqual("on already, tickers", game.countTickers(), 1)
  expectEqual("on already, saved", game.savedWindow(), "isOpen true")
  game.wait(1)
  expectEqual("on already, the clock goes on", game.values(), "4g 82s | 00:42:18 | " .. FARMED)

  game.close()
  game.switch(true)
  expectEqual("on already and closed: open", game.isOpen(), false)
  game.switch(false)
  game.pass(100)
  local before = game.savedWindow() .. ", " .. standIns.listFields(game.session())
  game.switch(false)
  expectOff("off already", game)
  expectEqual("off already, saved", game.savedWindow() .. ", " .. standIns.listFields(game.session()), before)
end

-- What is no true counts as on, and stays until the player switches.
for _, value in ipairs({ "true", 1, {}, false }) do
  local saved = farmed({ runningSince = 7 })
  saved.character.trackerWindow = { isOpen = true, isOff = value }
  local game = newGame(saved, 1000, "reload")
  local name = "isOff " .. tostring(value)
  expect(name, game, "4g 82s | 00:42:17 | " .. FARMED, " | Sell Price | Pause", "light")
  expectEqual(name .. ", saved", type(game.leave().character.trackerWindow.isOff), type(value))
  game.type("tracker")
  game.type("tracker")
  game.type("")
  expectEqual(name .. ", the entry", game.goldEntry(), "checked")
  expectEqual(name .. ", the chat", #game.chat, 0)
  game.switch(false)
  expectOff(name .. ", switched off", game)
  expectEqual(name .. ", saved after switching off", game.savedWindow(), "isOff true, isOpen true")
end

do -- without a session, and with the interface hidden
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  game.switch(false)
  expectOff("without a session", game)
  game.switch(true)
  expect("without a session, switched on", game, NOTHING, " | Sell Price | Start", "no Reset")
  game.press("Start")
  game.showInterface(false)
  game.switch(false)
  game.showInterface(true)
  expectOff("switched off while the interface was hidden", game)
  game.showInterface(false)
  game.switch(true)
  game.showInterface(true)
  expectEqual("switched on while the interface was hidden", game.values(), "-- | 00:00:00 | 0c | 0c | 0c")
end

do -- another character
  local game = newGame(farmed(), 1000, "login")
  game.switch(false)
  local first = game.leave()
  expectEqual("saved for the whole account", first.account.isOff, nil)
  game = newGame({ account = first.account, character = farmed().character }, 1000, "login")
  expectEqual("on for another character", game.isOpen(), true)
end

-- A language in which loot reads like a purchase

do
  local game = newGame(nil, 1000, "login", KOREAN, { [CLOTH] = 13 })
  game.type("tracker")
  expect("only coins, no session", game, NOTHING, " | " .. ONLY_COINS .. " | Start", "no Reset")
  local layout = game.layout()
  game.press("Start")
  expectEqual("only coins, listens to", game.listens(), "MONEY")
  game.lootItem(CLOTH)
  game.fire("CHAT_MSG_LOOT", HIDDEN)
  expect("only coins, an item", game, "-- | 00:00:00 | 0c | -- | 0c", FIRST_MINUTE .. " | " .. ONLY_COINS .. " | Pause",
    "light")
  game.lootCoins(3, 8)
  expect("only coins, coins", game, "-- | 00:00:00 | 3s 8c | -- | 3s 8c",
    FIRST_MINUTE .. " | " .. ONLY_COINS .. " | Pause", "light")
  expectEqual("only coins, bar", game.bar(), "1.00 1.00 no line")
  expectEqual("only coins, size and places", game.layout(), layout)

  -- The items were counted while the game ran in another language.
  game = newGame(farmed(), 1000, "login", KOREAN)
  expectEqual("only coins, items from another language", game.values(),
    "4g 82s | 00:42:17 | 1g 22s 35c | -- | 1g 22s 35c")
end

-- Motion

do
  local game = newGame(farmed({ runningSince = 7 }), 1000, "reload", nil, { [CLOTH] = 13 })
  expectEqual("motion when the window opens by itself", game.motion(), "")
  game.lootCoins(0, 65)
  expectEqual("motion after coins", game.motion(), "bar 3g 40s 80c, Coins 1g 23s")
  game.tick()
  expectEqual("a tick does not end the motion", game.motion(), "bar 3g 40s 80c, Coins 1g 23s")
  game.pass(1)
  game.lootItem(CLOTH)
  expectEqual("motion after an item", game.motion(), "bar 3g 40s 93c, Items 2g 17s 93c")
  game.close()
  game.type("tracker")
  expectEqual("motion after closing and opening", game.motion(), "")
  game.close()
  game.lootCoins(3, 8)
  game.lootItem(CLOTH)
  game.type("tracker")
  expectEqual("motion after loot while closed", game.motion(), "")
  game.fire("CHAT_MSG_MONEY", HIDDEN)
  expectEqual("motion after a hidden message", game.motion(), "")
  game.lootItem(SWORD)
  expectEqual("motion while an item waits", game.motion(), "")
  game.arrive(SWORD, 0)
  game.nextFrame()
  expectEqual("motion after an item without a vendor price", game.motion(), "")
  game.press("Reset")
  expectEqual("motion after Reset", game.motion(), "")
end

-- Reset saves the session

for _, isPaused in ipairs({ false, true }) do
  local at = isPaused and " while paused" or " while running"
  local game = newGame(nil, 1000, "login", nil, { [CLOTH] = 13 })
  game.type("tracker")
  game.press("Start")
  game.lootCoins(3, 8)
  game.lootItem(CLOTH, 5)
  game.pass(90)
  if isPaused then
    game.press("Pause")
    game.pass(2 * 3600)
  end
  game.press("Reset")
  local expected = TUESDAY .. " Duskwood Anna 90 373"
  expectEqual("history after Reset" .. at, game.history(), expected)
  expect("tracker after Reset" .. at, game, NOTHING, SAVED .. " | Sell Price | Start", "no Reset")
  local saved = game.leave()
  expectEqual("saved session after Reset" .. at, saved.character.session, nil)
  expectEqual("history after the next login" .. at, newGame(saved, 1000, "login").history(), expected)
end

do
  local game = newGame(farmed({ startedAt = MONDAY, zone = "Westfall" }), 1000, "login")
  game.press("Reset")
  local before = MONDAY .. " Westfall Anna 2537 34015"
  expectEqual("history before a session that is not saved", game.history(), before)
  game.press("Start")
  game.lootCoins(5, 0)
  game.pass(59)
  game.press("Reset")
  expectEqual("history after a session that is too short", game.history(), before)
  expectEqual("tracker after a session that is too short", game.values(), NOTHING)
  game.press("Start")
  game.pass(20 * 60)
  game.press("Reset")
  expectEqual("history after a session without loot", game.history(), before)
  expectEqual("tracker after a session without loot", game.values(), NOTHING)
end

-- Started in Westfall on Monday. Everything after that happens in Duskwood, from the reload on also on Tuesday.
do
  local game = newGame(nil, 1000, "login")
  game.zone, game.serverTime = "Westfall", MONDAY
  game.type("tracker")
  game.press("Start")
  game.lootCoins(10, 0)
  game.zone, game.serverTime = "Duskwood", MONDAY + 60
  game.pass(60)
  game.press("Pause")
  game.press("Resume")
  for _, arrival in ipairs({ "reload", "login" }) do
    game = newGame(game.leave(), 1000, arrival)
    expectEqual("history after a " .. arrival .. " without Reset", game.history(), "")
    expectEqual("tracker after a " .. arrival .. " without Reset", game.values(), "6g | 00:01:00 | 10s | 0c | 10s")
  end
  game.press("Resume")
  game.press("Reset")
  expectEqual("the day of Start, and its zone, which is also the longest one", game.history(),
    MONDAY .. " Westfall Anna 60 1000")
end

do
  local game = newGame(nil, 1000, "login")
  game.zone = ""
  game.type("tracker")
  game.press("Start")
  game.lootCoins(10, 0)
  game.pass(60)
  game.press("Reset")
  expectEqual("the game does not know the zone", game.history(), TUESDAY .. " nil Anna 60 1000")
end

-- Through several zones. Start is on Monday, everything after it on Tuesday.
for name, journey in pairs(standIns.newJourneys(HIDDEN)) do
  for _, form in ipairs(journey.needsButtons and { "large" } or { "large", "small", "closed" }) do
    local at = ("%s, window %s"):format(name, form)
    local copper = 0
    local function earn(game)
      game.lootCoins(50, 0)
      copper = copper + 5000
    end
    local function relog(game, arrival, place, change)
      local saved = game.leave()
      saved.zone, saved.instance = place[1], place[2] and { place[2], place[3] }
      if change then change(saved.character.session) end
      return newGame(saved, 5, arrival)
    end

    local zone, instanceName, kind = unpack(journey.start or { "The Barrens" })
    local game = newGame({ zone = zone, instance = instanceName and { instanceName, kind } }, 1000, "login")
    game.type("tracker")
    game.serverTime = MONDAY
    game.press("Start")
    game.serverTime = TUESDAY
    if form == "small" then game.clickArrow("Minimize") end
    if form == "closed" then game.close() end
    game = journey.play(game, earn, relog)
    if form == "small" then game.clickArrow("Maximize") end
    if form == "closed" then game.type("tracker") end
    game.press("Reset")
    expectEqual(at .. ", history", game.history(),
      ("%d %s Anna %d %d"):format(MONDAY, journey.zone, journey.seconds, copper))
    expectEqual(at .. ", zones", game.savedZones(), journey.zones)
  end
end

-- "Running during the update": v0.0.7-alpha has started the session in The Barrens, and now it is a dungeon. The next
-- session notes its zones.
for _, arrival in ipairs({ "login", "reload" }) do
  local at = ", after a " .. arrival
  local saved = farmed({ startedAt = MONDAY, zone = "The Barrens", runningSince = arrival == "reload" and 7 or nil })
  saved.zone, saved.instance = "The Barrens", { "Wailing Caverns", "party" }
  local game = newGame(saved, 1000, arrival)
  expectEqual("updated during a session" .. at, game.values(), "4g 82s | 00:42:17 | " .. FARMED)
  if arrival == "login" then game.press("Resume") end
  game.pass(1800)
  game.travel(10, "The Barrens")
  game.travel(10, "The Barrens", "Wailing Caverns", "party")
  game.pass(1780)
  game.press("Reset")
  local updated = MONDAY .. " The Barrens Anna 6137 34015"
  expectEqual("updated during a session, history" .. at, game.history(), updated)
  expectEqual("updated during a session, zones" .. at, game.savedZones(), "none")

  game.press("Start")
  game.lootCoins(50, 0)
  game.pass(100)
  game.press("Reset")
  expectEqual("the session after the update, history" .. at, game.history(),
    TUESDAY .. " Wailing Caverns Anna 100 5000, " .. updated)
  expectEqual("the session after the update, zones" .. at, game.savedZones(), "Wailing Caverns party 100")
end

do -- when it listens to changes of the zone
  local BOTH = "PLAYER_LEAVING_WORLD ZONE_CHANGED_NEW_AREA"
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  expectEqual("zone events without a session", game.zoneEvents(), "")
  game.press("Start")
  expectEqual("zone events while running", game.zoneEvents(), BOTH)
  game.close()
  expectEqual("zone events while running, window closed", game.zoneEvents(), BOTH)
  game.type("tracker")
  game.press("Pause")
  expectEqual("zone events while paused", game.zoneEvents(), "")
  game.travel(5, "Orgrimmar")
  expectEqual("zones after a loading screen while paused", standIns.listZones(game.session().zones), "Duskwood 0")
  game.press("Resume")
  expectEqual("zone events after Resume", game.zoneEvents(), BOTH)

  -- They never get to the reader of loot messages. With a text of one, it would count.
  for _, event in ipairs({ "PLAYER_LEAVING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
    game.fire(event, "You loot 5 Silver")
    game.fire(event, HIDDEN)
  end
  expectEqual("coins after zone events", game.session().coins, 0)
  expectEqual("incomplete after zone events", game.session().isIncomplete, false)

  local saved = game.leave()
  expectEqual("zone events after a reload", newGame(saved, 1000, "reload").zoneEvents(), BOTH)
  expectEqual("zone events after a login", newGame(saved, 1000, "login").zoneEvents(), "")
  game.switch(false)
  expectEqual("zone events while switched off", game.zoneEvents(), "")
  game.switch(true)
  game.press("Resume")
  game.press("Reset")
  expectEqual("zone events after Reset", game.zoneEvents(), "")
end

-- Another dungeon ends the session, saves it as Reset does, and begins a new one. The scenarios are those of the spec
-- dungeon-sessions, and which place ends a session is tested in tests/earnings_test.lua.

local FORMS = { "large", "small", "closed" }

-- Presses Start at a place on MONDAY. form: of the window from then on. saved: more for newGame
local function startAt(place, form, saved, ...)
  saved = saved or {}
  saved.zone, saved.instance = place[1], place[2] and { place[2], place[3] }
  local game = newGame(saved, 1000, "login", ...)
  if not game.isOpen() then game.type("tracker") end
  game.serverTime = MONDAY
  game.press("Start")
  if form == "small" then game.clickArrow("Minimize") end
  if form == "closed" then game.close() end
  return game
end
local function relogAt(place, game, arrival, ...)
  local saved = game.leave()
  saved.zone, saved.instance = place[1], place[2] and { place[2], place[3] }
  return newGame(saved, 5, arrival, ...)
end
-- The two events of a door, at a place that the game tells by now
local function arriveAt(place, game)
  game.zone, game.instance = place[1], place[2] and { place[2], place[3] }
  game.fire("PLAYER_ENTERING_WORLD", false, false)
  game.fire("ZONE_CHANGED_NEW_AREA")
end
-- As many seconds one by one, in which the trackers ask for the place again
local function passSlowly(game, seconds)
  for _ = 1, seconds do
    game.pass(1)
    game.nextFrame()
  end
end

for name, door in pairs(standIns.newDoors(HIDDEN)) do
  for _, form in ipairs(FORMS) do
    for _, late in ipairs({ false, "second event", 1, 3 }) do
      local at = ("%s, window %s, place told late: %s"):format(name, form, tostring(late))
      local game = startAt(door.stays[1][1], form)
      local sounds = #game.sounds
      standIns.playDoors(game, door.stays, late, function(amount) game.lootCoins(0, amount) end)
      game.nextFrame()

      local expected, chat = "", {}
      for index, session in ipairs(door.sessions) do
        local isRunning = index == #door.sessions
        expected = expected .. (isRunning and " | " or index > 1 and ", " or "") .. "0 " .. session
        if index > 1 then table.insert(chat, SAVED_LINE:format(session:match("^(.-) %d"))) end
      end
      local actual = game.sessions()
      if late == 1 or late == 3 then -- only the length of the sessions may be another one
        actual, expected = actual:gsub("%d+ (%d+)", "%1"), expected:gsub("%d+ (%d+)", "%1")
      end
      expectEqual(at, actual, expected)
      expectEqual(at .. ", chat", table.concat(game.chat, "\n"), table.concat(chat, "\n"))
      expectEqual(at .. ", sounds", #game.sounds, sounds)
      expectEqual(at .. ", whether it is open", game.isOpen(), form ~= "closed")
      expectEqual(at .. ", what it listens to", game.zoneEvents(), "PLAYER_LEAVING_WORLD ZONE_CHANGED_NEW_AREA")
    end
  end
end

for _, form in ipairs(FORMS) do -- "Two dungeons without Reset", as all windows show it, and what each session has
  local at = ", window " .. form
  local game = startAt(STRATHOLME, form)
  game.lootCoins(50, 0)
  game.pass(2400)
  game.goTo(PLAGUELANDS)
  game.pass(297)
  game.serverTime = MONDAY + 2710
  game.goTo(SCHOLOMANCE)
  game.tick()
  if form == "small" then
    expectEqual("the new session" .. at, game.small(), "-- | 00:00:03 | pause | light")
    game.clickArrow("Maximize")
  elseif form == "closed" then
    game.type("tracker")
  end
  expect("the new session" .. at, game, "-- | 00:00:03 | 0c | 0c | 0c", LAST_SAVED .. " | Sell Price | Pause", "light")
  expectEqual("the new session, bar" .. at, game.bar(), "0.00 0.00 no line")
  expectEqual("the new session, motion" .. at, game.motion(), "")
  expectEqual("both sessions" .. at, game.sessions(), "0 Stratholme 2710 5000 | 2710 Scholomance 3 0")
  expectEqual("zones of the old one" .. at, game.savedZones(), "Stratholme party 2400, Eastern Plaguelands 300")
  expectEqual("zones of the new one" .. at, standIns.listZones(game.session().zones), "Scholomance party 3")
  expectEqual("lines of the old one" .. at, game.lines(1), MONDAY .. " 5000")
  expectEqual("lines of the new one" .. at, game.lines(), "")
  expectEqual("ticks" .. at, game.countTickers(), 1)
  game.press("Reset")
  expect("Reset under a minute" .. at, game, NOTHING, TOO_SHORT .. " | Sell Price | Start", "no Reset")
  expectEqual("the history after it" .. at, game.sessions(), "0 Stratholme 2710 5000")
end

-- What happens between the events of a door and the second and third look at the place. isLate: whether the game tells
-- Scholomance only afterwards. Until then a session of 10 minutes with 5 silver in Stratholme goes on.
for name, case in pairs({
  ["Reset"] = { function(game) game.press("Reset") end, "0 Stratholme 605 500", "0 Stratholme 605 500" },
  ["Reset and Start"] = { function(game)
    game.press("Reset")
    game.press("Start")
  end, "0 Stratholme 605 500 | 0 Scholomance 3 0", "0 Stratholme 605 500 | 0 Eastern Plaguelands 3 0" },
  ["Pause"] = { function(game) game.press("Pause") end, "0 Stratholme 605 500 | 0 Scholomance 0 0 paused",
    " | 0 Stratholme 605 500 paused" },
  ["Pause and Resume"] = { function(game)
    game.press("Pause")
    game.press("Resume")
  end, "0 Stratholme 605 500 | 0 Scholomance 3 0", "0 Stratholme 606 500 | 0 Scholomance 2 0" },
  ["switched off"] = { function(game) game.switch(false) end, "0 Stratholme 605 500 | 0 Scholomance 0 0 paused",
    " | 0 Stratholme 605 500 paused" },
  ["a reload"] = { function(game) return relogAt(SCHOLOMANCE, game, "reload") end,
    "0 Stratholme 605 500 | 0 Scholomance 3 0", "0 Stratholme 605 500 | 86400 Scholomance 3 0" }, -- on TUESDAY
  ["a login"] = { function(game) return relogAt(SCHOLOMANCE, game, "login") end,
    "0 Stratholme 605 500 | 0 Scholomance 0 0 paused", " | 0 Stratholme 605 500 paused" },
  ["out of the door again"] = { function(game)
    game.fire("PLAYER_LEAVING_WORLD")
    arriveAt(PLAGUELANDS, game)
    return game, true
  end, "0 Stratholme 605 500 | 0 Scholomance 3 0", " | 0 Stratholme 608 500" },
  ["back into Stratholme"] = { function(game)
    game.fire("PLAYER_LEAVING_WORLD")
    arriveAt(STRATHOLME, game)
    return game, true
  end, "0 Stratholme 605 500 | 0 Scholomance 3 0", " | 0 Stratholme 608 500" },
}) do
  for index, isLate in ipairs({ false, true }) do
    local at = ("between event and timer, %s, place told late: %s"):format(name, tostring(isLate))
    local game = startAt(STRATHOLME, "large")
    game.lootCoins(5, 0)
    game.pass(600)
    game.fire("PLAYER_LEAVING_WORLD")
    game.pass(5)
    arriveAt(isLate and { "Eastern Plaguelands", "Stratholme", "party" } or SCHOLOMANCE, game)
    if isLate and name == "Reset and Start" then game.zone, game.instance = "Eastern Plaguelands", nil end
    local next, isElsewhere = case[1](game)
    game = next or game
    if isLate and not isElsewhere then
      game.zone, game.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
    end
    passSlowly(game, 3)
    expectEqual(at, game.sessions(), case[index + 1])
    passSlowly(game, 10)
    expectEqual(at .. ", the last dungeon", game.session() and game.session().dungeon.name,
      game.session() and (isLate and (isElsewhere or not game.session().runningSince) and "Stratholme"
        or name == "back into Stratholme" and "Stratholme" or "Scholomance") or nil)
  end
end

do -- The game tells the new place, then the old one, then the new one again.
  local game = startAt(STRATHOLME, "large")
  game.lootCoins(5, 0)
  game.pass(600)
  arriveAt(SCHOLOMANCE, game)
  game.zone, game.instance = STRATHOLME[1], { STRATHOLME[2], STRATHOLME[3] }
  passSlowly(game, 1)
  game.zone, game.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
  passSlowly(game, 60)
  expectEqual("the old place in between", game.sessions(), "0 Stratholme 600 500 | 0 Scholomance 61 0")
end

-- "Login in the open world", and a login or a reload in another dungeon
for arrival, expected in pairs({
  login = " | 0 Stratholme 600 500 paused", reload = "0 Stratholme 600 500 | 0 Scholomance 3 0",
}) do
  local game = startAt(STRATHOLME, "large")
  game.lootCoins(5, 0)
  game.pass(600)
  local saved = game.leave()
  saved.zone = "Orgrimmar"
  local later = newGame(saved, 5, arrival)
  if arrival == "login" then later.press("Resume") end
  passSlowly(later, 10)
  later.goTo(SCHOLOMANCE)
  later.serverTime = MONDAY
  expectEqual("a " .. arrival .. " outside, then the next door", later.sessions():gsub("| %d+", "| 0"),
    "0 Stratholme 615 500 | 0 Scholomance 3 0")

  saved.zone, saved.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
  later = newGame(saved, 5, arrival)
  passSlowly(later, 3)
  expectEqual("a " .. arrival .. " in the next dungeon", later.sessions():gsub("| %d+", "| 0"), expected)
  later = newGame(later.leave(), 5, "reload")
  passSlowly(later, 3)
  expectEqual("a " .. arrival .. " in the next dungeon, entries after another reload", later.entry(2), nil)
end

-- "An item waits for its price", "Loot after the loading screen", and "The mark belongs to its session"
for _, isKnownAtDoor in ipairs({ false, true }) do
  local at = isKnownAtDoor and ", the price comes at the door" or ", the price comes later"
  local game = startAt(STRATHOLME, "large", nil, nil, { [CLOTH] = 13 })
  game.lootItem(CLOTH)
  game.lootItem(SWORD, 2)
  game.fire("CHAT_MSG_LOOT", HIDDEN)
  game.pass(600)
  if isKnownAtDoor then game.arrive(SWORD, 200) end -- counted on the next frame, and the door comes first
  arriveAt(SCHOLOMANCE, game)
  game.arrive(SWORD, 200)
  passSlowly(game, 3)
  game.lootItem(CLOTH, 2) -- won in Stratholme
  local cloth = TUESDAY .. " %d - %d " .. CLOTH_PART
  expectEqual("an item that waits, sessions" .. at, game.sessions(),
    ("0 Stratholme 600 %d incomplete | 0 Scholomance 3 26"):format(isKnownAtDoor and 413 or 13))
  expectEqual("an item that waits, lines" .. at, game.lines(1), (cloth:format(13, 1) .. "\n" .. TUESDAY
    .. (isKnownAtDoor and " 400" or " ?") .. " - 2 " .. SWORD_PART):gsub(TUESDAY, MONDAY))
  expectEqual("an item that waits, new lines" .. at, game.lines(), (cloth:format(26, 2):gsub(TUESDAY, MONDAY)))
  expectEqual("an item that waits, listens to" .. at, game.listens(), "LOOT MONEY")
  expectEqual("an item that waits, the new session" .. at, game.session().isIncomplete, false)
  expectEqual("an item that waits, words" .. at, game.words(), LAST_SAVED .. " | Sell Price | Pause")
end

-- Sessions of older versions, which run while the player types /reload in another dungeon or where they were. fields:
-- what differs. Each: the zones of the session, the place of the reload, and all sessions afterwards
for name, case in pairs({
  ["v0.0.17-alpha, updated inside"] = { "Stratholme", STRATHOLME, " | 0 Stratholme 2537 34015" },
  ["v0.0.17-alpha, updated in another dungeon"] = { "Stratholme", SCHOLOMANCE,
    "0 Stratholme 2537 34015 | %d Scholomance 0 0" },
  ["v0.0.17-alpha, already mixed"] = { "Stratholme Scholomance", SCHOLOMANCE, " | 0 Stratholme 2537 34015" },
  ["v0.0.7-alpha"] = { nil, SCHOLOMANCE, " | 0 Stratholme 2537 34015" },
}) do
  local zones = case[1] and {}
  for zone in (case[1] or ""):gmatch("%S+") do
    table.insert(zones, { name = zone, kind = "party", seconds = zones[1] and 0 or 2537 })
  end
  local saved = farmed({ runningSince = 7, startedAt = MONDAY, zone = "Stratholme", zones = zones,
    inZone = zones and 1, zonedSeconds = zones and 2537 })
  saved.zone, saved.instance = case[2][1], { case[2][2], case[2][3] }
  local game = newGame(saved, 1000, "reload")
  expectEqual(name, game.sessions(), case[3]:format(TUESDAY - MONDAY))
  if game.entry(1) then
    expectEqual(name .. ", loot without a line", game.entry(1).isUnlisted, true)
  else
    game.goTo(case[2]) -- and out of the door and in again
    expectEqual(name .. ", entries after the same dungeon", game.history(), "")
    game.goTo(standIns.places.CORE)
    expectEqual(name .. ", after a third dungeon", game.sessions():gsub("| %d+", "| 0"),
      "0 Stratholme 2550 34015 | 0 Molten Core 3 0")
  end
end

-- "A session of v0.0.14-alpha that is reloaded in another dungeon": what waits is counted first, and the entry has the
-- lines, those of this version too. An error while the lines are read costs only a second.
for _, broken in ipairs({ false, "reopenLines" }) do
  local game = startAt(STRATHOLME, "large", nil, nil, { [CLOTH] = 13 })
  game.lootCoins(3, 8)
  game.lootItem(SWORD, 2)
  game.pass(600)
  local saved = game.leave()
  saved.zone, saved.instance, saved.broken = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }, broken or nil
  game = newGame(saved, 5, "reload", nil, { [SWORD] = 200 })
  if broken then
    expectEqual("reload in another dungeon with an error", game.sessions(), " | 0 Stratholme 600 308")
    expectEqual("reload in another dungeon with an error, errors", game.errors, 1)
    passSlowly(game, 1)
  end
  expectEqual("reload in another dungeon", game.sessions():gsub("| %d+", "| 0"),
    ("0 Stratholme %d 708 | 0 Scholomance 0 0"):format(broken and 601 or 600))
  expectEqual("reload in another dungeon, lines", game.lines(1),
    ("%d 308\n%d 400 - 2 %s"):format(MONDAY, MONDAY, SWORD_PART))
  expectEqual("reload in another dungeon, words", game.words(), LAST_SAVED .. " | Sell Price | Pause")
end

-- "Added up": a long random way through dungeons, zones and battlegrounds with loot, late prices, pauses and reloads,
-- once as it is and once without a session ever ending at a door. Whatever was looted is in one of the sessions, but
-- nothing from a pause.
do
  local seed = 1
  local function random(limit) -- from 1 to limit, and the same on every computer
    seed = seed * 16807 % 2147483647
    return seed % limit + 1
  end
  local places, lates = {}, { false, "second event", 1, 3 }
  for _, name in ipairs({ "PLAGUELANDS", "STRATHOLME", "SCHOLOMANCE", "MONASTERY", "CORE", "VALLEY" }) do
    table.insert(places, standIns.places[name])
  end
  local PRICES = { [CLOTH] = 13, [SWORD] = 200, [HERB] = 0 }
  local steps = {}
  for index = 1, 1500 do
    local act = ({ "time", "time", "coins", "share", "known item", "late item", "price", "door", "pause", "reload",
      "door in a pause" })[random(11)]
    steps[index] = { act = act, count = random(90), place = places[random(#places)], late = lates[random(#lates)],
      link = ({ CLOTH, SWORD, HERB })[random(3)] }
  end

  -- Returns what was looted, and what all sessions have together, by both prices, and how many were saved.
  local function play(neverSplits)
    local saved = { market = function(tsm)
      sellAll(tsm)
      tsm.prices["i:" .. HERB] = 5
    end, neverSplits = neverSplits }
    local game, place, looted = startAt(STRATHOLME, "large", saved), STRATHOLME, 0
    game.kinds = { [CLOTH] = { 2, 0 }, [SWORD] = { 2, 0 }, [HERB] = { 2, 0 } }
    local function arriveAll()
      for link, price in pairs(PRICES) do game.arrive(link, price) end
      game.nextFrame()
    end
    for index, step in ipairs(steps) do
      if step.act == "time" then
        game.wait(step.count % 40)
      elseif step.act == "coins" or step.act == "share" then
        if step.act == "coins" then game.lootCoins(step.count, 7) else game.shareCoins(step.count) end
        looted = looted + step.count * 100 + (step.act == "coins" and 7 or 0)
      elseif step.act:find("item") then
        game.prices[step.link] = step.act == "known item" and PRICES[step.link] or nil
        game.lootItem(step.link, step.count)
        looted = looted + PRICES[step.link] * step.count
      elseif step.act == "price" then
        game.arrive(step.link, PRICES[step.link])
        game.nextFrame()
      elseif step.act:find("door") then
        arriveAll() -- an item that waits at a door is missing in the old session, as at Reset
        local before = #game.sessions():gsub("[^,]", "")
        place = step.place
        if step.act == "door in a pause" then
          game.press("Pause")
          local paused = game.sessions()
          game.goTo(place, step.late)
          game.lootCoins(step.count, 7)
          game.pass(step.count)
          expectEqual(("added up, step %d: the pause"):format(index), game.sessions(), paused)
          game.press(game.mainWord()) -- "Start" or "Resume"
        else
          game.goTo(place, step.late)
        end
        local added = #game.sessions():gsub("[^,]", "") - before
        assert(added <= 1, ("added up, step %d: %d sessions at one door"):format(index, added))
      elseif step.act == "pause" then
        game.press("Pause")
        game.pass(step.count)
        game.press("Resume")
      else
        local left = game.leave()
        left.zone, left.instance = place[1], place[2] and { place[2], place[3] }
        left.market, left.neverSplits = saved.market, neverSplits
        game = newGame(left, 5, "reload")
        game.kinds = { [CLOTH] = { 2, 0 }, [SWORD] = { 2, 0 }, [HERB] = { 2, 0 } }
      end
    end
    arriveAll()
    local session, count = game.session(), 0
    local copper, more = session.coins + session.items, session.secondMore or 0
    while game.entry(count + 1) do
      count = count + 1
      copper, more = copper + game.entry(count).copper, more + game.entry(count).secondMore
    end
    return looted, copper, more, count
  end

  local looted, copper, more, count = play(false)
  local _, copperInOne, moreInOne, countInOne = play(true)
  expectEqual("added up, by the vendor price", copper, looted)
  expectEqual("added up in one session, by the vendor price", copperInOne, looted)
  expectEqual("added up, by the second price", more, moreInOne)
  expectEqual("added up in one session, how many were saved", countInOne, 0)
  assert(count > 40 and looted > 1e6 and more ~= 0, "too little happens: " .. count .. " sessions, " .. looted)
end

-- What v0.0.1-alpha has saved
do
  local game = newGame(farmed(), 1000, "login")
  expectEqual("session after the update", game.values(), "4g 82s | 00:42:17 | " .. FARMED)
  game.press("Reset")
  expectEqual("history after the update", game.history(), TUESDAY .. " nil Anna 2537 34015")
end

do
  local game = newWaiting()
  game.pass(60)
  game.arrive(SWORD, 200)
  game.press("Reset")
  expectEqual("a price in the same frame as Reset", game.history(), TUESDAY .. " Duskwood Anna 60 400")

  game = newWaiting()
  game.lootCoins(10, 0)
  game.pass(5 * 60)
  game.press("Reset")
  expectEqual("a price is missing at Reset", game.history(), TUESDAY .. " Duskwood Anna 300 1000 incomplete")
end

do
  local game = newGame(nil, 1000, "login", KOREAN)
  game.type("tracker")
  game.press("Start")
  game.lootCoins(10, 0)
  game.wait(5 * 60)
  expectEqual("only coins, no note about it", game.words(), " | " .. ONLY_COINS .. " | Pause")
  game.press("Reset")
  expectEqual("only coins, history", game.history(), TUESDAY .. " Duskwood Anna 300 1000 incomplete")
end

do
  local game = newGame(farmed({ startedAt = MONDAY, zone = "Westfall" }), 1000, "login")
  game.press("Reset")
  game = newGame({ account = game.leave().account }, 1000, "login")
  game.player = "Berta"
  game.type("tracker")
  game.press("Start")
  game.lootCoins(10, 0)
  game.pass(60)
  game.press("Reset")
  local expected = TUESDAY .. " Duskwood Berta 60 1000, " .. MONDAY .. " Westfall Anna 2537 34015"
  expectEqual("two characters, the second one", game.history(), expected)
  expectEqual("two characters, the first one again", newGame(game.leave(), 1000, "login").history(), expected)
end

-- What Reset tells

for name, case in pairs({
  ["saved"] = { 30 * 60, SAVED, function(game) game.lootCoins(100, 0) end },
  ["too short"] = { 59, TOO_SHORT, function(game) game.lootCoins(5, 0) end },
  ["just long enough"] = { 60, SAVED, function(game) game.lootCoins(5, 0) end },
  ["too short and nothing counted"] = { 10, TOO_SHORT, function() end },
  ["no loot"] = { 20 * 60, NOTHING_COUNTED, function() end },
  ["only loot without its price"] = { 5 * 60, SAVED, function(game) game.lootItem(SWORD) end },
  ["only hidden loot"] = { 5 * 60, NOTHING_COUNTED, function(game) game.fire("CHAT_MSG_LOOT", HIDDEN) end },
  ["less than 1 copper per hour"] = { 8 * 3600, SAVED, function(game) game.lootCoins(0, 4) end },
}) do
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  local layout = game.layout()
  game.press("Start")
  case[3](game)
  game.pass(case[1])
  game.press("Reset")
  expect("Reset tells: " .. name, game, NOTHING, case[2] .. " | Sell Price | Start", "no Reset")
  expectEqual("Reset tells: " .. name .. ", whether it is in the history", game.history() ~= "", case[2] == SAVED)
  expectEqual("Reset tells: " .. name .. ", size and places", game.layout(), layout)
end

-- "The same loot with and without auction prices": Reset tells the same and saves the same row each time.
for name, case in pairs({
  -- how many seconds, what is looted, and what Reset tells. For a session that is saved also the row from the length
  -- on, a line without auction prices and one with them, how many of it, and how much more all are by these prices
  ["only loot that no vendor buys"] = { 20 * 60, function(game)
    for _ = 1, 3 do game.lootItem(CLOTH) end
  end, SAVED, "1200 0", { "0 - 1 " .. CLOTH_PART, "0 10000 1 " .. CLOTH_PART, 3 }, "30000" },
  ["only loot that no vendor buys, just long enough"] = { 60, function(game) game.lootItem(CLOTH) end, SAVED, "60 0",
    { "0 - 1 " .. CLOTH_PART, "0 10000 1 " .. CLOTH_PART, 1 }, "10000" },
  ["only loot without its price"] = { 5 * 60, function(game) game.lootItem(SWORD) end, SAVED, "300 0 incomplete",
    { "? - 1 " .. SWORD_PART, "? - 1 " .. SWORD_PART, 1 }, "0" },
  ["less than 1 copper per hour"] = { 8 * 3600, function(game) game.lootCoins(0, 4) end, SAVED, "28800 4",
    { "4", "4", 1 }, "0" },
  ["too short with loot that no vendor buys"] = { 59, function(game) game.lootItem(CLOTH) end, TOO_SHORT },
  ["no loot"] = { 20 * 60, function() end, NOTHING_COUNTED },
}) do
  local seconds, loot, told, row, lines, more = unpack(case, 1, 6)
  for prices, market in pairs({
    ["without auction prices"] = function() end, ["with auction prices"] = sellAll,
    ["while they keep failing"] = function(tsm)
      sellAll(tsm)
      tsm.isBroken = true
    end,
  }) do
    local at = (", %s, %s"):format(name, prices)
    local isOn = market == sellAll
    local game = newMarket({ market = market }, { [CLOTH] = 0 })
    loot(game)
    game.pass(seconds)
    game.press("Reset")
    expectEqual("what Reset tells" .. at, game.words(), told .. " | Sell Price | Start")
    expectEqual("the history" .. at, game.history(), row and TUESDAY .. " Duskwood Anna " .. row or "")
    expectEqual("the session" .. at, game.session(), nil)
    if row then
      local expected = {}
      for index = 1, lines[3] do expected[index] = { 0, lines[isOn and 2 or 1] } end
      expectIncomes("the entry" .. at, game.lines(1), unpack(expected))
      expectEqual("more by the auction prices" .. at, game.second(1), isOn and more or "nil")
    end
  end
end

do -- "Damaged list and only loot that no vendor buys"
  local game = newMarket(nil, { [CLOTH] = 0 })
  game.lootItem(CLOTH)
  game.pass(20 * 60)
  local saved = game.leave()
  saved.character.session.lines = { 5, "text" }
  game = newGame(saved, 1000, "login")
  game.press("Reset")
  expectEqual("a damaged list, what Reset tells", game.words(), NOTHING_COUNTED .. " | Sell Price | Start")
  expectEqual("a damaged list, the history", game.history(), "")
end

do -- "An older version left an item waiting", and no vendor buys it: this version counts it at the login.
  local game = newGame(savedSession({ activeSeconds = 1200, waiting = { [CLOTH] = 1 }, startedAt = TUESDAY,
    zone = "Westfall" }), 1000, "login", nil, { [CLOTH] = 0 })
  expectEqual("left waiting, what waits after the login", next(game.session().waiting), nil)
  game.press("Reset")
  expectEqual("left waiting, what Reset tells", game.words(), SAVED .. " | Sell Price | Start")
  expectEqual("left waiting, the history", game.history(), TUESDAY .. " Westfall Anna 1200 0")
  expectEqual("left waiting, its lines", game.lines(1), "none")
  expectEqual("left waiting, loot without a line", game.entry(1).isUnlisted, true)
end

do
  local game = newGroup(20)
  game.shareCoins(2)
  game.wait(20)
  game.press("Reset")
  expect("a share in a session that is too short", game, NOTHING, TOO_SHORT .. " | Sell Price | Start", "no Reset")
end

for name, makeNote in pairs({
  [INCOMPLETE] = function(game) game.fire("CHAT_MSG_LOOT", HIDDEN) end,
  [GROUP_SHARE] = function(game) game.shareCoins(2) end,
}) do
  local game = newGroup(5 * 60)
  game.lootCoins(10, 0)
  makeNote(game)
  expectEqual("the session's own note", game.words(), name .. " | Sell Price | Pause")
  game.press("Reset")
  expectEqual("Reset after: " .. name, game.words(), SAVED .. " | Sell Price | Start")
  game.press("Start")
  expect("Start after: " .. name, game, "-- | 00:00:00 | 0c | 0c | 0c", FIRST_MINUTE .. " | Sell Price | Pause",
    "light")
  game.lootCoins(10, 0)
  game.wait(60)
  expect("the next session after: " .. name, game, "6g | 00:01:00 | 10s | 0c | 10s", " | Sell Price | Pause", "light")
end

do
  local game = newGroup(5 * 60)
  game.lootCoins(10, 0)
  game.press("Reset")
  for name, change in pairs({
    ["closing and opening"] = function() game.close() game.type("tracker") end,
    ["a new Text Size"] = function() game.set("scale", 2) end,
    ["colorblind mode"] = function() game.set("isColorblind", true) end,
    ["loot"] = function() game.lootCoins(1, 0) end,
    ["a loading screen"] = function() game.fire("PLAYER_ENTERING_WORLD", false, false) end,
  }) do
    change()
    expectEqual("what Reset told, after " .. name, game.words(), SAVED .. " | Sell Price | Start")
  end

  local saved = game.leave()
  for _, arrival in ipairs({ "reload", "login" }) do
    local later = newGame(saved, 1000, arrival)
    expect("what Reset told, after a " .. arrival, later, NOTHING, " | Sell Price | Start", "no Reset")
  end
  game.press("Start")
  expectEqual("what Reset told, after Start", game.words(), FIRST_MINUTE .. " | Sell Price | Pause")
end

-- Pointing at Reset

do
  local EXPLANATION = "ANCHOR_BOTTOMRIGHT Ends the session and saves it to the history.\n"
    .. "Sessions under a minute or with nothing counted aren't saved. (gold)"
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  game.pointAtReset()
  expectEqual("pointing at Reset without a session", game.tooltip(), "")
  game.press("Start")
  game.pointAtReset()
  expectEqual("pointing at Reset while running", game.tooltip(), EXPLANATION)
  game.pointAway()
  expectEqual("pointing away from Reset", game.tooltip(), "")
  game.press("Pause")
  game.pointAtReset()
  expectEqual("pointing at Reset while paused", game.tooltip(), EXPLANATION)
  game.press("Reset")
  expectEqual("the tooltip after the click", game.tooltip(), "")
  expectEqual("what Reset told under the mouse", game.words(), TOO_SHORT .. " | Sell Price | Start")

  game.press("Start")
  game.pointAtReset()
  game.type("tracker")
  expectEqual("the tooltip after the window was closed", game.tooltip(), "")

  -- The tooltip has been taken by someone else. The stand-in stops the test if it is hidden.
  for name, act in pairs({
    Reset = function() game.press("Reset") end, leaving = game.pointAway, closing = game.close,
  }) do
    if not game.isOpen() then game.type("tracker") end
    if game.mainWord() == "Start" then game.press("Start") end
    game.pointAtReset()
    game.takeTooltip()
    act()
    expectEqual("the tooltip of someone else after " .. name, game.tooltip(), "Hearthstone")
  end
end

-- Pointing at X, arrow and play button. At both X in both forms: tests/xp_test.lua

local BELOW, ABOVE = "TOPLEFT at BOTTOMLEFT 4 -4 ", "BOTTOMLEFT at TOPLEFT 4 6 " -- where the tooltip hangs

do
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  for _, word in ipairs({ "Minimize", "Maximize", "Minimize" }) do
    game.pointAt(word)
    expectEqual("pointing at the arrow", game.tooltip(), "ANCHOR_LEFT " .. word)
    game.updateTooltip()
    expectEqual("pointing at the arrow for longer", game.tooltip(), "ANCHOR_LEFT " .. word)
    game.clickArrow(word)
    expectEqual("the hint of an arrow that is gone", game.tooltip(), "")
  end

  game.pointAt("play")
  expectEqual("pointing at the play button", game.tooltip(), BELOW .. "Start")
  for _, word in ipairs({ "Pause", "Resume", "Pause" }) do
    game.clickPlay()
    game.updateTooltip()
    expectEqual("clicked under the mouse", game.tooltip(), BELOW .. word)
  end
end

-- The tooltip of the small window

local function pointAtSmall(...)
  local game = openSmall(...)
  game.pointAt("window")
  return game
end
local function expectTooltip(name, game, expected)
  game.updateTooltip()
  expectEqual(name, game.tooltip(), expected)
end
local function white(...) return "\n" .. table.concat({ ... }, " (white)\n") .. " (white)" end

local FARMED_LINES = "Total: 3g 40s 15c\nCoins: 1g 22s 35c (gold)\nItems: 2g 17s 80c (gold)"
local FARMED_COINS = "Total: 1g 22s 35c\nCoins: 1g 22s 35c (gold)\nItems: -- (gold)" -- where only coins count

-- Every mix of notes, in this order. The large form shows the first one, but writes the last two under Items.
for mix = 0, 15 do
  local function has(bit) return math.floor(mix / bit) % 2 == 1 end
  for _, itemsNote in ipairs({ "", LOADING, ONLY_COINS }) do
    local notes = {}
    if has(1) then table.insert(notes, INCOMPLETE) end
    if has(2) then table.insert(notes, FIRST_MINUTE) end
    if has(4) then table.insert(notes, GROUP_SHARE) end
    local first = notes[1] or ""
    if itemsNote ~= "" then table.insert(notes, itemsNote) end
    local name = "notes: " .. table.concat(notes, " ") .. (has(8) and ", running" or "")

    local saved = farmed({
      isIncomplete = has(1), activeSeconds = has(2) and 59 or 60, hasShare = has(4) or nil,
      waiting = itemsNote ~= "" and { [SWORD] = 1 } or {},
    })
    saved.character.session.runningSince = has(8) and 7 or nil
    local game = pointAtSmall(saved, 1000, "reload", itemsNote == ONLY_COINS and KOREAN or nil)
    local lines = itemsNote == ONLY_COINS and FARMED_COINS or FARMED_LINES
    expectEqual(name, game.tooltip(), BELOW .. lines .. (#notes > 0 and "\n" .. white(unpack(notes)) or ""))
    game.clickArrow("Maximize")
    expectEqual(name .. ", large", game.words(), ("%s | %s | %s"):format(first,
      itemsNote == "" and "Sell Price" or itemsNote, has(8) and "Pause" or "Resume"))
  end
end

-- With TSM its row stands below Total, and its note between the first two and the share. "Share and TSM" is one mix.
for mix = 0, 31 do
  local function has(bit) return math.floor(mix / bit) % 2 == 1 end
  local notes = {}
  if has(1) then table.insert(notes, INCOMPLETE) end
  if has(2) then table.insert(notes, FIRST_MINUTE) end
  if has(4) then table.insert(notes, SECOND_MISSED) end
  if has(8) then table.insert(notes, GROUP_SHARE) end
  local first = notes[1] or ""
  if has(16) then table.insert(notes, LOADING) end
  local name = "notes with TSM: " .. table.concat(notes, " ")

  local saved = farmed({
    isIncomplete = has(1), activeSeconds = has(2) and 59 or 60, secondMissed = has(4) or nil, hasShare = has(8) or nil,
    waiting = has(16) and { [SWORD] = 1 } or {}, lines = {}, listed = 34015, secondMore = 10000,
  })
  saved.market = sellAll
  local game = pointAtSmall(saved, 1000, "login")
  expectEqual(name, game.tooltip(), BELOW .. "Total: 3g 40s 15c\nAuction: 4g 40s 15c (gold)\nCoins: 1g 22s 35c (gold)\n"
    .. "Items: 2g 17s 80c (gold)" .. (#notes > 0 and "\n" .. white(unpack(notes)) or "") .. AUCTION_NOTE)
  game.clickArrow("Maximize")
  expectEqual(name .. ", large", game.words(), ("%s | %s | Resume"):format(first, has(16) and LOADING or "Sell Price"))
end

do -- "Comes under the mouse": the second value comes and goes while the player points at the window, and stays above
  -- 100,000,000 gold.
  local game = newHalfHour({ coins = 5000 })
  game.clickArrow("Minimize")
  game.pointAt("window")
  local plain = BELOW .. "Total: 50s\nCoins: 50s (gold)\nItems: 0c (gold)"
  local both = BELOW .. "Total: 50s\nAuction: 50s (gold)\nCoins: 50s (gold)\nItems: 0c (gold)" .. AUCTION_NOTE
  expectTooltip("with TSM", game, both)
  game.switchTSM(false)
  expectTooltip("switched off while pointing", game, plain)
  game.switchTSM(true)
  expectTooltip("switched on while pointing", game, both)
  game.tsm.prices["i:" .. CLOTH] = 1e12 - 5000
  game.lootItem(CLOTH)
  game.lootCoins(1, 0)
  expectTooltip("a second value above the limit", game,
    BELOW .. "Total: 52s\nAuction: 100,000,000g 1s (gold)\nCoins: 51s (gold)\nItems: 1s (gold)" .. AUCTION_NOTE)
end

do -- "Small tracker": the mouse moves across its line "Auction", and the tooltip of the small form stays.
  local game = newHalfHour({ coins = 5000 })
  game.clickArrow("Minimize")
  game.moveTo("clock")
  local text, tooltips = game.tooltip(), game.countTooltips()
  assert(text:find("^TOPLEFT at BOTTOMLEFT 4 %-4 Total: 50s\nAuction: 50s"), "the small form says nothing")
  for _, place in ipairs({ "word", "line", "sum" }) do
    game.moveTo(place)
    expectEqual("the small form at its " .. place, game.strips() .. game.tooltip(), text)
    expectEqual("a drag in the small form at its " .. place, game.reachesWindow(), true)
  end
  expectEqual("the tooltip was not made anew", game.countTooltips(), tooltips)

  -- "Small without a session"
  game.clickArrow("Maximize")
  game.press("Reset")
  game.clickArrow("Minimize")
  game.pointAt("window")
  expectEqual("small without a session", game.tooltip(), BELOW .. "No session" .. white(SAVED))
  game = pointAtSmall({ market = sellAll }, 1000, "login")
  expectEqual("small, no session was started", game.tooltip(), BELOW .. "No session")
end

-- What happens while the player points at it
do
  local game = pointAtSmall(nil, 1000, "login", nil, { [CLOTH] = 13 })
  expectEqual("no session", game.tooltip(), BELOW .. "No session")
  game.clickPlay()
  local function expectLines(name, total, coins, items, ...)
    expectTooltip(name, game, ("%sTotal: %s\nCoins: %s (gold)\nItems: %s (gold)"):format(BELOW, total, coins, items)
      .. (... and "\n" .. white(...) or ""))
  end
  expectLines("start", "0c", "0c", "0c", FIRST_MINUTE)
  game.lootCoins(3, 0)
  game.lootItem(CLOTH, 100)
  expectLines("loot", "16s", "3s", "13s", FIRST_MINUTE)
  game.lootItem(SWORD, 2)
  game.wait(1)
  expectLines("a price is missing", "16s", "3s", "13s", FIRST_MINUTE, LOADING)
  game.fire("CHAT_MSG_LOOT", HIDDEN)
  expectLines("hidden loot", "16s", "3s", "13s", INCOMPLETE, FIRST_MINUTE, LOADING)
  game.wait(59)
  expectLines("the minute is full", "16s", "3s", "13s", INCOMPLETE, LOADING)
  game.shareCoins(2)
  expectLines("a share", "18s", "5s", "13s", INCOMPLETE, GROUP_SHARE, LOADING)
  game.arrive(SWORD, 200)
  game.nextFrame()
  expectLines("the price arrives", "22s", "5s", "17s", INCOMPLETE, GROUP_SHARE)
  game.set("isColorblind", true)
  expectLines("colorblind mode", "22 silver", "5 silver", "17 silver", INCOMPLETE, GROUP_SHARE)
  game.clickPlay()
  expectLines("paused", "22 silver", "5 silver", "17 silver", INCOMPLETE, GROUP_SHARE)
end

-- What Reset did, until the next Start or login
for sentence, act in pairs({
  [SAVED] = function(game) game.lootCoins(100, 0) game.pass(60) end,
  [TOO_SHORT] = function(game) game.pass(59) end,
  [NOTHING_COUNTED] = function(game) game.pass(60) end,
}) do
  local game = newGame(nil, 1000, "login")
  game.type("tracker")
  game.press("Start")
  act(game)
  game.press("Reset")
  game.clickArrow("Minimize")
  game.pointAt("window")
  expectEqual("after Reset", game.tooltip(), BELOW .. "No session" .. white(sentence))
  game.clickPlay()
  expectTooltip("after Reset and Start", game,
    BELOW .. "Total: 0c\nCoins: 0c (gold)\nItems: 0c (gold)\n" .. white(FIRST_MINUTE))
end
do
  local game = pointAtSmall(nil, 1000, "login", KOREAN)
  expectEqual("no session where only coins count", game.tooltip(), BELOW .. "No session" .. white(ONLY_COINS))
  game.clickPlay()
  game.clickArrow("Maximize")
  game.press("Reset")
  game.clickArrow("Minimize")
  game.pointAt("window")
  expectEqual("after Reset where only coins count", game.tooltip(),
    BELOW .. "No session" .. white(TOO_SHORT, ONLY_COINS))
end

-- Below the window, or above it if its middle is in the lower half of the screen, which is 900 high
do
  local game = openSmall(farmed(), 1000, "login")
  for top, place in pairs({ [900] = BELOW, [492] = BELOW, [491] = ABOVE, [84] = ABOVE }) do
    game.drag(300, top)
    for part, text in pairs({ window = FARMED_LINES, play = "Resume" }) do
      game.pointAt(part)
      expectEqual("side of the tooltip at " .. top, game.tooltip(), place .. text)
    end
  end
end

-- "Where a tooltip of a tracker hangs", on a screen of 1,600 by 900. Below the window with 4 between, above it with 6
-- and the 25 that the client keeps free, beside it with 4. Each case: the upper edge of the window, how high the
-- tooltip is, and its place, nil if it has room neither below nor above.
local BESIDE_RIGHT, BESIDE_LEFT = "TOPLEFT at TOPRIGHT 4 0 ", "TOPRIGHT at TOPLEFT -4 0 "
for parts, cases in pairs({
  -- 84 high, so with its upper edge at 492 it stands in the upper half, and at 491 in the lower one.
  ["window play"] = {
    { 600, 512, BELOW }, { 600, 513 }, -- 600 - 84 - 4. Above are 900 - 25 - 6 - 600 = 269
    { 492, 404, BELOW }, { 492, 405 }, -- 492 - 84 - 4
    { 491, 378, ABOVE }, { 491, 379, BELOW }, { 491, 403, BELOW }, { 491, 404 }, -- 869 - 491 and 491 - 88
    { 100, 769, ABOVE }, { 100, 770 },
  },
  -- 254 high: the upper half begins at 577.
  list = {
    { 600, 342, BELOW }, { 600, 343 }, -- 600 - 254 - 4
    { 576, 293, ABOVE }, { 576, 294, BELOW }, { 576, 318, BELOW }, { 576, 319 }, -- 869 - 576 and 576 - 258
  },
  -- 294 high with the second value: at 597
  ["line row"] = {
    { 600, 302, BELOW }, { 600, 303 }, -- 600 - 294 - 4
    { 596, 273, ABOVE }, { 596, 274, BELOW }, { 596, 298, BELOW }, { 596, 299 }, -- 869 - 596 and 596 - 298
  },
}) do
  for part in parts:gmatch("%a+") do
    local saved = farmed()
    if parts == "line row" then saved.market = sellAll end
    local game = newGame(saved, 1000, "login")
    if parts == "window play" then game.clickArrow("Minimize") end
    for _, case in ipairs(cases) do
      local top, height, place = unpack(case)
      -- Each: the left edge of the window, the width of the tooltip, and its place beside the window, nil for no room.
      -- The window is 252 wide. On its right are 1600 - 300 - 252 - 4 = 1044 free, or 144, and on its left 1200 - 4.
      for _, side in ipairs({
        { 300, 1044, BESIDE_RIGHT }, { 300, 1045 }, { 1200, 144, BESIDE_RIGHT }, { 1200, 145, BESIDE_LEFT },
        { 1200, 1196, BESIDE_LEFT }, { 1200, 1197 },
      }) do
        local left, width, sidePlace = unpack(side)
        local at = ("%s, tooltip %d by %d, window at %d %d"):format(part, width, height, left, top)
        game.pointAt()
        game.drag(left, top)
        game.sizeTooltip(width, height)
        game.pointAt(part)
        local expected = place or sidePlace
        local isLow = top < ({ ["window play"] = 492, list = 577, ["line row"] = 597 })[parts]
        -- Without room anywhere it hangs at the first place, and the client pushes it onto the screen.
        expectEqual("the place, " .. at, game.tooltip():match("^%u+ at %u+ %S+ %S+ "),
          expected or isLow and ABOVE or BELOW)
        local covers = game.lookAtTooltip()
        if expected then expectEqual("what it covers, " .. at, covers, "beside") end
        game.updateTooltip()
        expectEqual("the place a moment later, " .. at, game.tooltip():match("^%u+ at %u+ %S+ %S+ "),
          expected or isLow and ABOVE or BELOW)
        expectEqual("the window stays, " .. at, game.corner(), left .. " " .. top)
        game.pointAt()
        expectEqual("gone, " .. at, game.tooltip(), "")
      end
    end
  end
end

for _, top in ipairs({ 600, 491 }) do -- room nowhere, by far: all of it is on the screen and lies over the window
  local game = openSmall(farmed(), 1000, "login")
  game.drag(1200, top)
  game.sizeTooltip(1250, 700)
  game.pointAt("window")
  expectEqual("the place without room anywhere", game.tooltip(), (top == 600 and BELOW or ABOVE) .. FARMED_LINES)
  expectEqual("what it covers without room anywhere", game.lookAtTooltip(), "over")
  game.pointAt()
  expectEqual("without room anywhere, away from it", game.tooltip(), "")
end

do -- "Longer while pointing": three lines are 3 x 14 + 20 = 62 high here, and with a gap and a note 90. On this screen
  -- 172 - 84 - 4 = 84 are free below the window, and 260 - 25 - 6 - 172 = 57 above it.
  local game = openSmall(farmed({ runningSince = 7 }), 1000, "reload")
  game.setScreen(1600, 260)
  game.drag(300, 172)
  game.pointAt("window")
  expectEqual("before it gets longer", game.tooltip(), BELOW .. FARMED_LINES)
  game.fire("CHAT_MSG_LOOT", HIDDEN)
  expectTooltip("longer while pointing", game, BESIDE_RIGHT .. FARMED_LINES .. "\n" .. white(INCOMPLETE))
  expectEqual("what the longer one covers", game.lookAtTooltip(), "beside")
  expectEqual("the window stays", game.corner(), "300 172")
  game.pointAt("play")
  expectEqual("a short one there", game.tooltip(), BELOW .. "Pause")
end

do -- "Large text, window in the middle" of the lowest screen, 768 high: the window is 412 by 418, so 175 are free below
  -- and above it. The build sheet expects the tooltip to be 432 by 238 at this Text Size.
  local game = newHalfHour({ coins = 5000 }, { scale = 2 })
  game.setScreen(1365, 768)
  game.drag(476, 593)
  game.sizeTooltip(432, 238)
  for _, part in ipairs({ "row", "line", "list" }) do
    game.pointAt(part)
    expectEqual("large text, " .. part, game.tooltip():match("^%u+ at %u+ %S+ %S+ "), BESIDE_RIGHT)
    expectEqual("large text, what it covers, " .. part, game.lookAtTooltip(), "beside")
  end
end

do -- A frame with a scale of its own, here 2: 200 by 100 on the screen, from 400 to 600 and from 500 up to 600. The
  -- distances count in units of the tooltip, as the price row has them.
  local game = newGame(nil, 1000, "login")
  local frame = game.openPlain(100, 50)
  frame:SetScale(2)
  frame:ClearAllPoints()
  frame:SetPoint("BOTTOMLEFT", frame.parent, "BOTTOMLEFT", 200, 250)
  game.addHint(frame, { { "BOTTOM", "TOP", 0, 6 }, { "TOPRIGHT", "TOPLEFT", -6, 0 }, { "TOP", "BOTTOM", 0, -6 } })
  for _, case in ipairs({
    { 300, 269, "BOTTOM at TOP 0 6 " }, { 394, 270, "TOPRIGHT at TOPLEFT -6 0 " }, -- 900 - 25 - 6 - 600 and 400 - 6
    { 395, 270, "TOP at BOTTOM 0 -6 " }, { 395, 494, "TOP at BOTTOM 0 -6 " }, -- 500 - 6
    { 395, 495, "BOTTOM at TOP 0 6 ", "over" },
  }) do
    local width, height, place, covers = unpack(case)
    local at = (" of %d by %d on a frame with a scale"):format(width, height)
    game.sizeTooltip(width, height)
    game.moveMouse(frame)
    expectEqual("the tooltip" .. at, game.tooltip(), place .. "Hint")
    expectEqual("what the tooltip covers" .. at, game.lookAtTooltip(frame), covers or "beside")
    game.moveMouse()
  end
end

-- A tooltip that waits, for a place that the mouse crosses on its way. Each case: what the mouse does, and whether the
-- tooltip is there afterwards. No part of the trackers waits.
for name, case in pairs({
  ["stays"] = { true, function(_, frame, enter)
    enter(frame)
  end },
  ["goes too early"] = { false, function(game, frame, enter)
    enter(frame)
    game.pass(0.2)
    game.nextFrame()
    enter()
  end },
  ["crosses it five times"] = { false, function(game, frame, enter)
    for _ = 1, 5 do
      enter(frame)
      game.pass(0.1)
      game.nextFrame()
      enter()
      game.pass(0.1)
      game.nextFrame()
    end
  end },
  ["the frame hides"] = { false, function(game, frame, enter)
    enter(frame)
    game.pass(0.1)
    frame:Hide()
    game.nextFrame()
    frame:Show()
  end },
}) do
  local game = newGame(nil, 1000, "login")
  local frame = game.openPlain(100, 50)
  game.addHint(frame, nil, 0.3)
  case[2](game, frame, game.moveMouse)
  expectEqual("too early, the mouse " .. name, game.tooltip(), "")
  game.pass(0.31)
  game.nextFrame()
  expectEqual("the mouse " .. name, game.tooltip() ~= "", case[1])
  game.updateTooltip()
  expectEqual("a moment later, the mouse " .. name, game.tooltip() ~= "", case[1])
  expectEqual("no timer goes on, the mouse " .. name, game.nextFrame(), 0)
end
do -- Off and on again: the time begins anew.
  local game = newGame(nil, 1000, "login")
  local frame = game.openPlain(100, 50)
  game.addHint(frame, nil, 0.3)
  game.moveMouse(frame)
  game.pass(0.2)
  game.moveMouse()
  game.moveMouse(frame)
  game.pass(0.2)
  game.nextFrame()
  expectEqual("0.2 seconds after coming back", game.tooltip(), "")
  game.pass(0.11)
  game.nextFrame()
  assert(game.tooltip():find("Hint", 1, true), "no tooltip after the mouse has come back")
  game.moveMouse()
  expectEqual("away again", game.tooltip(), "")
end

-- "Pointing at Auction" in the large form. The strip is 6 wider than the content on both sides, so 220 + 12 at 100% and
-- 380 + 12 at 200%, and the places are those of line and row.
for _, scale in ipairs({ 1, 2 }) do
  local at = ", Text Size " .. scale
  local LINE, ROW, HALF = "12 54 232 16", "12 222 232 24", 116
  if scale == 2 then LINE, ROW, HALF = "12 78 392 30", "12 324 392 36", 196 end
  local game = newGame({ scale = scale, market = sellAll }, 1000, "login", nil, newPrices())
  game.type("tracker")

  -- "On the number": wherever the mouse is on line or row, in every state
  local function expectAnswers(state)
    for _, case in ipairs({
      { "word", 0, LINE }, { "sum", 0, LINE }, { "line", 0.1 - HALF, LINE }, { "line", HALF - 0.1, LINE },
      { "row name", 0, ROW }, { "row copper", 0, ROW }, { "row", 0.1 - HALF, ROW }, { "row", HALF - 0.1, ROW },
    }) do
      local place, right, strip = unpack(case)
      local name = ("%s, %g right of %s%s"):format(state, right, place, at)
      game.moveTo(place, right)
      expectEqual("the strip, " .. name, game.strips(), strip)
      expectEqual("the tooltip, " .. name, game.tooltip(), BELOW .. AUCTION_HINT)
      expectEqual("what it covers, " .. name, game.lookAtTooltip(), "beside")
      expectEqual("a click or a drag, " .. name, game.reachesWindow(), true)
    end
    for _, case in ipairs({ { "line", -HALF - 0.1 }, { "row", HALF + 0.1 }, { "clock", 0 }, { "Total", 0 } }) do
      game.moveTo(unpack(case))
      expectEqual(("beside it, %s, %s%s"):format(state, case[1], at), game.strips() .. game.tooltip(), "")
    end
  end
  expectAnswers("no session")
  game.press("Start")
  game.lootItem(CLOTH, 2)
  expectAnswers("first minute")
  game.wait(60)
  expectAnswers("running")
  game.prices[SWORD] = nil
  game.lootItem(SWORD)
  game.wait(1)
  expectEqual("a price is missing" .. at, game.signs(), "light, dimmed")
  expectAnswers("loading")
  game.press("Pause")
  expectAnswers("paused")
  game.press("Reset")
  expectAnswers("after Reset")
  expectEqual("sounds" .. at, table.concat(game.sounds, " "), "on on off off") -- none of them for pointing
end

for _, part in ipairs({ "line", "row" }) do
  local at = ", " .. part
  local STRIP = part == "line" and "12 54 232 16" or "12 222 232 24"
  local game = newHalfHour({ coins = 5000 })

  -- "Drag on the word": the tooltip is gone during the drag and comes with the next pointing. The strip stays as long
  -- as the mouse does, which moves with the window.
  game.pointAt(part)
  expectEqual("before the drag" .. at, game.tooltip(), BELOW .. AUCTION_HINT)
  expectEqual("the drag reaches the window" .. at, game.reachesWindow(), true)
  game.startDrag(300, 700)
  game.updateTooltip()
  expectEqual("during the drag" .. at, game.strips() .. game.tooltip(), STRIP)
  game.BaggregateTracker.scripts.OnDragStop(game.BaggregateTracker)
  expectEqual("the window has moved" .. at, game.corner(), "300 700")
  game.moveTo(part)
  expectEqual("after the drag" .. at, game.strips() .. game.tooltip(), STRIP)
  game.moveTo("clock")
  game.moveTo(part)
  expectEqual("the next pointing" .. at, game.strips() .. game.tooltip(), STRIP .. BELOW .. AUCTION_HINT)

  -- "Loot while pointing": only the numbers change. Neither strip nor tooltip is taken away or made anew.
  local tooltips = game.countTooltips()
  local function expectStays(name, strip)
    game.nextMouse()
    expectEqual(name .. at, game.strips() .. game.tooltip(), (strip or STRIP) .. BELOW .. AUCTION_HINT)
    expectEqual(name .. ", taken anew" .. at, game.countTooltips(), tooltips)
  end
  game.lootCoins(3, 0)
  expectStays("coins while pointing")
  game.lootItem(CLOTH, 5)
  expectEqual("the sum while pointing" .. at, game.shown(), "11g 6s | 5g 53s")
  expectStays("an item while pointing")
  game.prices[SWORD] = nil
  game.lootItem(SWORD)
  game.wait(1)
  expectStays("a price is missing while pointing")
  game.arrive(SWORD, 100)
  game.nextFrame()
  expectStays("the price comes while pointing")
  game.press("Pause")
  expectStays("paused while pointing")
  game.press("Resume")
  -- More than there is room for: "99,999,005g" has 11 letters of 7. With 24 + 8 + 16 for the icon and the gaps, 7 x 6
  -- for the names, and 8 + 21 each for silver and copper, the content is 225 wide.
  game.tsm.prices["i:" .. HERB] = 1e12 - 1e7
  game.lootItem(HERB)
  local width = game.BaggregateTracker.width
  expectEqual("the window gets wider while pointing" .. at, width, 32 + 24 + 8 + 42 + 16 + 11 * 7 + 2 * (8 + 21))
  expectStays("worth more than ever while pointing", (STRIP:gsub("232", width - 32 + 12)))
  game.updateTooltip()
  expectEqual("a moment later" .. at, game.tooltip(), BELOW .. AUCTION_HINT)

  -- "Switched off while pointing": the fifth error leaves the second value, and with it everything, as it is.
  tooltips = game.countTooltips()
  game.tsm.isBroken = true
  for index = 1, 6 do
    local link = ("|Hitem:%d::::|h[Thing]|h"):format(index)
    game.prices[link] = 100
    game.lootItem(link)
  end
  expectStays("TSM keeps failing while pointing", (STRIP:gsub("232", width - 32 + 12)))

  -- The second value goes and comes back under the mouse.
  game = newHalfHour({ coins = 5000 })
  game.pointAt(part)
  game.switchTSM(false)
  expectEqual("the second value goes" .. at, game.strips() .. game.tooltip(), "")
  game.nextMouse() -- in place of the row there is a button now, with a tooltip of its own
  game.updateTooltip()
  expectEqual("without the second value" .. at, game.strips(), "")
  assert(not game.tooltip():find("Auction", 1, true), "a word about auction prices without them" .. at)
  game.switchTSM(true)
  game.nextMouse()
  expectEqual("the second value comes back" .. at, game.strips() .. game.tooltip(), STRIP .. BELOW .. AUCTION_HINT)

  -- The window gets small under the mouse, which then is on the window itself or beside it, and large again.
  game.clickArrow("Minimize")
  expectEqual("made small while pointing" .. at, game.strips() .. game.tooltip(), "")
  game.nextMouse()
  expectEqual("the small form under the mouse" .. at, game.strips() .. game.tooltip(), part == "row" and ""
    or BELOW .. "Total: 50s\nAuction: 50s (gold)\nCoins: 50s (gold)\nItems: 0c (gold)" .. AUCTION_NOTE)
  game.clickArrow("Maximize")
  game.nextMouse()
  expectEqual("made large again" .. at, game.strips() .. game.tooltip(), STRIP .. BELOW .. AUCTION_HINT)

  -- Away from it with the tooltip of someone else, which stays whatever is looted meanwhile.
  game.moveTo("clock")
  game.takeTooltip()
  game.lootCoins(3, 0)
  game.lootItem(CLOTH)
  game.updateTooltip()
  expectEqual("the tooltip of someone else" .. at, game.strips() .. game.tooltip(), "Hearthstone")
end
do
  local game = openSmall(farmed({ runningSince = 7, waiting = { [SWORD] = 1 } }), 1000, "reload")
  game.wait(1)
  game.prices[SWORD] = 200
  local before, asked = game.leave().character, game.asked
  for _, part in ipairs({ "window", "play", "X", "Maximize" }) do
    game.pointAt(part)
    game.updateTooltip()
  end
  local after = game.leave().character
  expectEqual("price calls while pointing", game.asked, asked)
  expectEqual("the session after pointing", standIns.listFields(after.session):gsub("table: %S+", ""),
    standIns.listFields(before.session):gsub("table: %S+", ""))
  expectEqual("the waiting item after pointing", after.session.waiting[SWORD], 1)
  expectEqual("the window after pointing", standIns.listFields(after.trackerWindow),
    standIns.listFields(before.trackerWindow))
end

-- What takes a hint away, at each part that has one. Each part is told as "form part".
local ENDINGS = {
  leaving = function(game) game.pointAt() end,
  ["closing with the X"] = function(game) game.close() end,
  ["closing with the command"] = function(game) game.type("tracker") end,
  dragging = function(game) game.startDrag(300, 500) end,
  ["hiding the interface"] = function(game) game.showInterface(false) end,
}
for _, place in ipairs({
  "large X", "large Minimize", "small X", "small Maximize", "small play", "small window",
  "large line", "large row", -- what says "Auction"
}) do
  local form, part = place:match("(%a+) (%a+)")
  for ending, act in pairs(ENDINGS) do
    for _, isTaken in ipairs({ false, true }) do
      local name = ("%s at the %s%s"):format(ending, place, isTaken and ", taken by someone else" or "")
      local saved = farmed()
      if part == "line" or part == "row" then saved.market = sellAll end
      local game = newGame(saved, 1000, "login")
      if form == "small" then game.clickArrow("Minimize") end
      game.pointAt(part)
      assert(game.tooltip() ~= "", "no hint: " .. name)
      if isTaken then game.takeTooltip() end
      act(game)
      expectEqual("hint after " .. name, game.tooltip(), isTaken and "Hearthstone" or "")
      game.updateTooltip()
      expectEqual("hint a moment after " .. name, game.tooltip(), isTaken and "Hearthstone" or "")
    end
  end
end

do -- the interface comes back, and the mouse returns
  local game = pointAtSmall(farmed(), 1000, "login")
  game.showInterface(false)
  game.showInterface(true)
  expectEqual("small after the interface was hidden while pointing", game.small(),
    "4g 82s | 00:42:17 | Paused | play")
  game.pointAt("window")
  expectEqual("pointing again", game.tooltip(), BELOW .. FARMED_LINES)
end

do -- the large window says nothing and takes the tooltip from nobody
  local game = newGame(farmed(), 1000, "login")
  game.pointAt("window")
  expectEqual("pointing at the large window", game.tooltip(), "")
  game.takeTooltip()
  game.pointAt("window")
  expectEqual("the tooltip of someone else at the large window", game.tooltip(), "Hearthstone")
end

-- "What the tracker says about it", after a session with 5 silver was saved at the door of Scholomance

local function enterScholomance(form, silver)
  local game = startAt(STRATHOLME, form)
  if silver ~= 0 then game.lootCoins(silver or 5, 0) end
  game.pass(600)
  local size = game.size()
  arriveAt(SCHOLOMANCE, game)
  expectEqual("the size after a door, window " .. form, game.size(), size)
  return game
end

do -- "The first five minutes", with hidden loot and a share in them
  local game = enterScholomance("large")
  local function expectNote(name, perHour, time, copper, sentence)
    expect(name, game, ("%s | %s | %s | 0c | %s"):format(perHour, time, copper, copper),
      sentence .. " | Sell Price | Pause", "light")
  end
  expectNote("at the door", "--", "00:00:00", "0c", LAST_SAVED)
  game.wait(59)
  expectNote("the first minute", "--", "00:00:59", "0c", LAST_SAVED)
  game.wait(61)
  expectNote("after a minute", "0c", "00:02:00", "0c", LAST_SAVED)
  game.shareCoins(2)
  expectNote("a share", "60s", "00:02:00", "2s", LAST_SAVED)
  game.fire("CHAT_MSG_LOOT", HIDDEN)
  expectNote("hidden loot", "60s", "00:02:00", "2s", LAST_SAVED)
  expectEqual("the saved session after hidden loot", game.entry(1).isIncomplete, false)
  game.wait(179)
  expectEqual("just before five minutes", game.words(), LAST_SAVED .. " | Sell Price | Pause")
  game.wait(1)
  expectNote("five minutes", "24s", "00:05:00", "2s", INCOMPLETE)
end

do -- "Share right after another dungeon", without anything else to tell
  local game = enterScholomance("large")
  game.wait(120)
  game.shareCoins(2)
  expectEqual("a share alone", game.words(), LAST_SAVED .. " | Sell Price | Pause")
  game.clickArrow("Minimize")
  game.pointAt("window")
  local two = BELOW .. "Total: 2s\nCoins: 2s (gold)\nItems: 0c (gold)\n"
  expectTooltip("a share alone, small", game, two .. white(LAST_SAVED, GROUP_SHARE))
  game.pointAt()
  game.clickArrow("Maximize")
  game.wait(179)
  expectEqual("a share alone, just before five minutes", game.words(), LAST_SAVED .. " | Sell Price | Pause")
  game.wait(1)
  expectEqual("a share alone, five minutes", game.words(), GROUP_SHARE .. " | Sell Price | Pause")
end

for _, isOpened in ipairs({ false, true }) do -- "Small form", also opened only afterwards
  local game = enterScholomance(isOpened and "closed" or "small")
  if isOpened then
    game.type("tracker")
    game.clickArrow("Minimize")
  end
  game.pointAt("window")
  local at = isOpened and ", opened later" or ""
  local none = BELOW .. "Total: 0c\nCoins: 0c (gold)\nItems: 0c (gold)\n"
  local two = BELOW .. "Total: 2s\nCoins: 2s (gold)\nItems: 0c (gold)\n"
  expectTooltip("small at the door" .. at, game, none .. white(LAST_SAVED, FIRST_MINUTE))
  game.fire("CHAT_MSG_LOOT", HIDDEN)
  expectTooltip("small with hidden loot" .. at, game, none .. white(LAST_SAVED, INCOMPLETE, FIRST_MINUTE))
  game.wait(120)
  game.shareCoins(2)
  expectTooltip("small after two minutes" .. at, game, two .. white(LAST_SAVED, INCOMPLETE, GROUP_SHARE))
  game.wait(180)
  expectTooltip("small after five minutes" .. at, game, two .. white(INCOMPLETE, GROUP_SHARE))
end

do -- A pause keeps the sentence, whatever time passes in it. Reset and the next Start take it away.
  local game = enterScholomance("large")
  game.wait(180)
  game.lootCoins(3, 0)
  game.press("Pause")
  game.pass(3600)
  game.close()
  game.type("tracker")
  expectEqual("the sentence in a pause", game.words(), LAST_SAVED .. " | Sell Price | Resume")
  game.press("Resume")
  expectEqual("the sentence after a pause", game.words(), LAST_SAVED .. " | Sell Price | Pause")
  game.press("Reset")
  expectEqual("Reset within the five minutes", game.words(), SAVED .. " | Sell Price | Start")
  game.press("Start")
  expectEqual("the Start after it", game.words(), FIRST_MINUTE .. " | Sell Price | Pause")
end

do -- "Reload within the five minutes"
  local game = relogAt(SCHOLOMANCE, enterScholomance("large"), "reload")
  expectEqual("a reload within the five minutes", game.words(), FIRST_MINUTE .. " | Sell Price | Pause")
end

do -- "Nothing looted on the way", and then after a session that was saved
  local game = enterScholomance("large", 0)
  expectEqual("nothing to save", game.words(), NOTHING_COUNTED .. " | Sell Price | Pause")
  passSlowly(game, 5)
  expectEqual("nothing to save, chat", #game.chat, 0)
  expectEqual("nothing to save, sessions", game.sessions(), " | 0 Scholomance 5 0")
  game.shareCoins(2)
  game.wait(294)
  expectEqual("nothing to save, 299 seconds", game.words(), NOTHING_COUNTED .. " | Sell Price | Pause")
  game.wait(1)
  expectEqual("nothing to save, five minutes", game.words(), GROUP_SHARE .. " | Sell Price | Pause")

  game = enterScholomance("large")
  game.pass(120)
  game.goTo(STRATHOLME)
  expectEqual("nothing to save after a session that was", game.words(), NOTHING_COUNTED .. " | Sell Price | Pause")
  expectEqual("nothing to save after a session that was, chat", #game.chat, 1)
  game.press("Reset")
  game.press("Start")
  expectEqual("nothing to save, then Reset and Start", game.words(), FIRST_MINUTE .. " | Sell Price | Pause")

  game = relogAt(SCHOLOMANCE, enterScholomance("large", 0), "reload")
  expectEqual("nothing to save, then a reload", game.words(), FIRST_MINUTE .. " | Sell Price | Pause")

  game = enterScholomance("small", 0)
  game.pointAt("window")
  expectTooltip("nothing to save, small", game, BELOW .. "Total: 0c\nCoins: 0c (gold)\nItems: 0c (gold)\n"
    .. white(NOTHING_COUNTED, FIRST_MINUTE))

  game = startAt(STRATHOLME, "large")
  game.set("scale", 2)
  game.pass(600)
  local size = game.size()
  arriveAt(SCHOLOMANCE, game)
  expectEqual("nothing to save, the size at the largest Text Size", game.size() .. " " .. game.words(),
    size .. " " .. NOTHING_COUNTED .. " | Sell Price | Pause")
end

-- "Paused in another dungeon", in both forms. The click is that on the button of the form.

local START_SAVES = "Start saves this session first."

local function clickMain(game, form, word)
  expectEqual("the word on the button", game.mainWord(), word)
  if form == "small" then game.clickPlay() else game.press(word) end
end
-- A session from Stratholme that is paused. silver: in coins
local function pauseInStratholme(form, silver, seconds)
  local game = startAt(STRATHOLME, form)
  if silver > 0 then game.lootCoins(silver, 0) end
  game.pass(seconds)
  game.nextFrame() -- the look at paused sessions after the login, which finds none
  clickMain(game, form, "Pause")
  return game
end
-- What the window says of a paused session. word: on the large button. ...: all notes, of which the large form shows
-- the first one
local function expectPaused(name, game, form, silver, word, ...)
  local first, isOpen = ... or "", game.isOpen()
  name = name .. ", window " .. form
  if not isOpen then game.type("tracker") end
  expectEqual(name .. ", first button", game.mainWord(), word)
  if form == "small" then
    local coins = silver > 0 and silver .. "s" or "0c"
    game.pointAt("play")
    expectEqual(name .. ", play button", game.tooltip(), BELOW .. (first == START_SAVES and first or word))
    game.pointAt("window")
    expectEqual(name .. ", tooltip", game.tooltip(), ("%sTotal: %s\nCoins: %s (gold)\nItems: 0c (gold)%s"):format(BELOW,
      coins, coins, first == "" and "" or "\n" .. white(...)))
    game.pointAt()
    assert(game.small():find("| Paused | play$"), name .. ": " .. game.small())
  else
    expectEqual(name .. ", words", game.words(), first .. " | Sell Price | " .. word)
    expectEqual(name .. ", signs", game.signs(), "Paused, dark bars")
  end
  if not isOpen then game.type("tracker") end
end

for _, form in ipairs({ "large", "small" }) do -- "Paused on the way to another dungeon" and "After a click"
  for _, late in ipairs({ false, "second event", 1, 3 }) do
    for _, isClosed in ipairs({ false, true }) do
      local at = (", place told late: %s, closed: %s"):format(tostring(late), tostring(isClosed))
      local game = pauseInStratholme(form, 5, 1800)
      expectPaused("paused in Stratholme" .. at, game, form, 5, "Resume")
      if isClosed then game.close() end
      local size, sounds, paused = game.size(), #game.sounds, " | 0 Stratholme 1800 500 paused"
      game.goTo(PLAGUELANDS)
      game.goTo(SCHOLOMANCE, late)
      game.lootCoins(9, 0)
      game.wait(600)
      expectEqual("a pause in another dungeon" .. at, game.sessions(), paused)
      expectEqual("a pause in another dungeon, last one" .. at, game.session().dungeon.name, "Stratholme")
      expectEqual("a pause in another dungeon, sounds" .. at, #game.sounds, sounds)
      expectEqual("a pause in another dungeon, whether it is open" .. at, game.isOpen(), not isClosed)
      if isClosed then game.type("tracker") end
      expectPaused("paused in Scholomance" .. at, game, form, 5, "Start", START_SAVES)
      expectEqual("a pause in another dungeon, size" .. at, game.size(), size)
      expectEqual("a pause in another dungeon, chat" .. at, #game.chat, 0)

      game.serverTime, sounds = MONDAY + 3000, #game.sounds
      clickMain(game, form, "Start")
      expectEqual("a click there" .. at, game.sessions(), "0 Stratholme 1800 500 | 3000 Scholomance 0 0")
      expectEqual("a click there, sounds" .. at, table.concat(game.sounds, " ", sounds + 1), "on")
      expectEqual("a click there, chat at once" .. at, table.concat(game.chat, "\n"), SAVED_LINE:format("Scholomance"))
      expectEqual("a click there, first button" .. at, game.mainWord(), "Pause")
      expectEqual("a click there, zones of the old session" .. at, game.savedZones(), "Stratholme party 1800")
      expectEqual("a click there, lines of the old session" .. at, game.lines(1), MONDAY .. " 500")
      expectEqual("a click there, size" .. at, game.size(), size)
      expectEqual("a click there, listens to" .. at, game.zoneEvents(), "PLAYER_LEAVING_WORLD ZONE_CHANGED_NEW_AREA")
      if form == "small" then
        expectEqual("a click there, small" .. at, game.small(), "-- | 00:00:00 | pause | light")
      else
        expect("a click there" .. at, game, "-- | 00:00:00 | 0c | 0c | 0c", LAST_SAVED .. " | Sell Price | Pause",
          "light")
      end
      passSlowly(game, 10)
      game.lootCoins(3, 0)
      expectEqual("after the click" .. at, game.sessions(), "0 Stratholme 1800 500 | 3000 Scholomance 10 300")
      expectEqual("after the click, chat" .. at, #game.chat, 1)
    end
  end
end

-- The word follows the place while the player points at the button, also if the game tells the new place just before
-- the second or the third look at it. "Out again without a click"
for _, late in ipairs({ 1, 3 }) do
  local game = pauseInStratholme("small", 5, 1800)
  game.pointAt("play")
  local function expectHint(name, hint)
    expectTooltip(("%s, told after %d seconds"):format(name, late), game, BELOW .. hint)
  end
  expectHint("pointing in Stratholme", "Resume")
  game.fire("PLAYER_LEAVING_WORLD")
  arriveAt(STRATHOLME, game) -- as the game still says
  passSlowly(game, late - 1)
  game.zone, game.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
  expectHint("before the next look", "Resume")
  passSlowly(game, 1)
  expectHint("pointing in Scholomance", START_SAVES)
  game.goTo(PLAGUELANDS)
  expectHint("pointing outside", "Resume")
  game.goTo(SCHOLOMANCE)
  expectHint("pointing in Scholomance again", START_SAVES)
  game.goTo(STRATHOLME)
  expectHint("pointing back in Stratholme", "Resume")
  game.clickPlay()
  expectHint("resumed under the mouse", "Pause")
  passSlowly(game, 5)
  expectEqual("resumed back in Stratholme", game.sessions(), " | 0 Stratholme 1805 500")
  expectEqual("resumed back in Stratholme, chat", #game.chat, 0)
  game.clickPlay()
  game.goTo(SCHOLOMANCE)
  expectHint("paused in Scholomance", START_SAVES)
  game.clickPlay()
  expectHint("started under the mouse", "Pause")
end

for _, form in ipairs({ "large", "small" }) do
  -- The click goes by the place at that moment and not by the word, which the last loading screen has left.
  local game = pauseInStratholme(form, 5, 1800)
  game.zone, game.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
  clickMain(game, form, "Resume")
  expectEqual("Resume where a new session begins", game.sessions(), "0 Stratholme 1800 500 | 0 Scholomance 0 0")
  for _, place in ipairs({ STRATHOLME, PLAGUELANDS }) do
    game = pauseInStratholme(form, 5, 1800)
    game.goTo(SCHOLOMANCE)
    game.zone, game.instance = place[1], place[2] and { place[2], place[3] }
    local sounds = #game.sounds
    clickMain(game, form, "Start")
    game.pass(10)
    expectEqual("Start where the session goes on", game.sessions(), " | 0 Stratholme 1810 500")
    expectEqual("Start where the session goes on, sounds", table.concat(game.sounds, " ", sounds + 1), "on")
    expectEqual("Start where the session goes on, button", game.mainWord(), "Pause")
    expectEqual("Start where the session goes on, chat", #game.chat, 0)
  end

  -- "Login in another dungeon"
  game = startAt(STRATHOLME, form)
  game.lootCoins(5, 0)
  game.pass(1800)
  game = relogAt(SCHOLOMANCE, game, "login")
  expectPaused("a login in another dungeon", game, form, 5, "Start", START_SAVES)
  passSlowly(game, 3)
  expectPaused("a login in another dungeon, later", game, form, 5, "Start", START_SAVES)
  expectEqual("a login in another dungeon, sessions", game.sessions(), " | 0 Stratholme 1800 500 paused")
  clickMain(game, form, "Start")
  expectEqual("a click after a login", game.sessions(), ("0 Stratholme 1800 500 | %d Scholomance 0 0"):format(
    TUESDAY - MONDAY))

  -- "Paused with less than a minute"
  game = pauseInStratholme(form, 5, 40)
  game.goTo(SCHOLOMANCE)
  expectPaused("under a minute", game, form, 5, "Resume", FIRST_MINUTE)
  clickMain(game, form, "Resume")
  game.pass(1200)
  expectEqual("under a minute, resumed", game.sessions(), " | 0 Stratholme 1240 500")
  expectEqual("under a minute, the last dungeon", game.session().dungeon.name, "Scholomance")
  game.goTo(STRATHOLME)
  expectEqual("under a minute, the next door", game.sessions(), "0 Scholomance 1245 500 | 0 Stratholme 3 0")

  -- "Paused with nothing to save"
  game = pauseInStratholme(form, 0, 600)
  game.goTo(SCHOLOMANCE)
  expectPaused("nothing to save", game, form, 0, "Start")
  local sounds = #game.sounds
  clickMain(game, form, "Start")
  passSlowly(game, 5)
  expectEqual("nothing to save, sessions", game.sessions(), " | 0 Scholomance 5 0")
  expectEqual("nothing to save, sounds", table.concat(game.sounds, " ", sounds + 1), "on")
  expectEqual("nothing to save, chat", #game.chat, 0)
  clickMain(game, form, "Pause")
  expectPaused("nothing to save, the new session", game, form, 0, "Resume", NOTHING_COUNTED, FIRST_MINUTE)
  clickMain(game, form, "Resume")
  game.lootCoins(5, 0)
  game.pass(60)
  clickMain(game, form, "Pause")
  expectPaused("nothing to save, after a minute", game, form, 5, "Resume", NOTHING_COUNTED)
  game.goTo(standIns.places.CORE)
  expectPaused("nothing to save, then a third dungeon", game, form, 5, "Start", START_SAVES)

  -- "Tracker switched off", with a session that runs until then
  game = startAt(STRATHOLME, form)
  game.lootCoins(5, 0)
  game.pass(1800)
  game.switch(false)
  game.goTo(SCHOLOMANCE)
  game.switch(true)
  expectEqual("switched off in between", game.sessions(), " | 0 Stratholme 1800 500 paused")
  expectPaused("switched off in between", game, form, 5, "Start", START_SAVES)

  -- "Paused in a third dungeon", also with nothing to save in the second one, and with every other note
  game = enterScholomance(form)
  game.wait(120)
  clickMain(game, form, "Pause")
  game.goTo(standIns.places.CORE)
  expectPaused("a third dungeon, nothing to save", game, form, 0, "Start", LAST_SAVED)
  game.goTo(SCHOLOMANCE)
  clickMain(game, form, "Resume")
  game.shareCoins(5)
  game.fire("CHAT_MSG_LOOT", HIDDEN)
  clickMain(game, form, "Pause")
  expectPaused("before a third dungeon", game, form, 5, "Resume", LAST_SAVED, INCOMPLETE, GROUP_SHARE)
  game.goTo(standIns.places.CORE)
  expectPaused("a third dungeon", game, form, 5, "Start", START_SAVES, INCOMPLETE, GROUP_SHARE)
  game.goTo(SCHOLOMANCE)
  expectPaused("back from a third dungeon", game, form, 5, "Resume", LAST_SAVED, INCOMPLETE, GROUP_SHARE)
end

do -- The size at the largest Text Size, and Reset where the button says "Start"
  local game = pauseInStratholme("large", 5, 1800)
  game.set("scale", 2)
  local size = game.size()
  game.goTo(SCHOLOMANCE)
  expectEqual("the size with the sentence", game.size() .. " " .. game.words(),
    size .. " " .. START_SAVES .. " | Sell Price | Start")
  game.press("Reset")
  expectEqual("Reset in another dungeon", game.words(), SAVED .. " | Sell Price | Start")
  expectEqual("Reset in another dungeon, sessions", game.sessions(), "0 Stratholme 1800 500")
  game.press("Start")
  expectEqual("Start after it", game.words(), FIRST_MINUTE .. " | Sell Price | Pause")
end

-- An item waits for its price while the session is paused. If that comes before the click, it counts for the old one.
for _, isKnown in ipairs({ false, true }) do
  local at = isKnown and ", its price comes before the click" or ", its price comes after the click"
  local game = startAt(STRATHOLME, "large")
  game.lootItem(SWORD, 2)
  game.pass(600)
  game.press("Pause")
  game.goTo(SCHOLOMANCE)
  expectEqual("an item waits in a pause" .. at, game.words(), START_SAVES .. " | " .. LOADING .. " | Start")
  if isKnown then game.arrive(SWORD, 200) end -- counted on the next frame, and the click comes first
  game.press("Start")
  game.arrive(SWORD, 200)
  passSlowly(game, 3)
  expectEqual("an item waits in a pause, sessions" .. at, game.sessions(),
    ("0 Stratholme 600 %s | 0 Scholomance 3 0"):format(isKnown and "400" or "0 incomplete"))
  expectEqual("an item waits in a pause, listens to" .. at, game.listens(), "LOOT MONEY")
end

-- A login draws a session of v0.0.14-alpha or older before it has got its lines, and any session before damaged ones
-- are gone. Each: the fields that differ, and the note
for name, case in pairs({
  ["no lines, nothing counted"] = { {}, "" }, ["no lines"] = { { coins = 500 }, START_SAVES },
  ["no lines, an item waits"] = { { waiting = { [HERB] = 1 } }, START_SAVES },
  ["a damaged list, nothing counted"] = { { lines = 5, listed = 0 }, "" },
  ["a damaged text, nothing counted"] = { { lines = "text", listed = 0 }, "" },
  ["damaged lines, nothing counted"] = { { lines = { 5, "text" }, listed = 0 }, "" },
}) do
  for _, form in ipairs({ "large", "small", "closed" }) do
    local at = (", %s, window %s"):format(name, form)
    local saved = savedSession({ activeSeconds = 1200, startedAt = MONDAY, zone = "Stratholme", inZone = 1,
      zones = { { name = "Stratholme", kind = "party", seconds = 1200 } }, zonedSeconds = 1200 })
    for key, value in pairs(case[1]) do saved.character.session[key] = value end
    saved.character.trackerWindow = { isOpen = form ~= "closed", isSmall = form == "small" }
    saved.zone, saved.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
    local game = newGame(saved, 1000, "login")
    if form == "closed" then game.type("tracker") end
    if form == "small" then game.clickArrow("Maximize") end
    expectEqual("an older session in another dungeon" .. at, game.words(), ("%s | %s | Start"):format(case[2],
      case[1].waiting and LOADING or "Sell Price"))
    expectEqual("an older session, its lines" .. at, game.lines(), "")
    game.press("Start")
    expectEqual("an older session, both after the click" .. at, game.sessions():gsub("| %d+", "| 0"),
      ((case[2] == "" and "" or ("0 Stratholme 1200 %d%s"):format(case[1].coins or 0,
        case[1].waiting and " incomplete" or "")) .. " | 0 Scholomance 0 0"))
  end
end

do -- If saving fails at the click, the session stays paused, and the next click tries again.
  local game = startAt(STRATHOLME, "large", { account = { history = {
    { zone = "Duskwood", character = "Anna", seconds = 60, copper = 100 }, -- the start is missing
  } } })
  game.lootCoins(5, 0)
  game.pass(600)
  game.press("Pause")
  game.goTo(SCHOLOMANCE)
  expectEqual("a click with a damaged history works", pcall(game.press, "Start"), false)
  expectEqual("words after a failed click", game.words(), START_SAVES .. " | Sell Price | Start")
  expectEqual("chat after a failed click", #game.chat, 0)
  game.lootCoins(1, 0)
  game.pass(100)
  expectEqual("the session after a failed click", ("%d %s"):format(game.session().coins,
    tostring(game.session().runningSince)), "500 nil")
  game.entry(1).startedAt = MONDAY - 5
  game.press("Start")
  expectEqual("the second click saves the session", game.sessions(),
    "-5 Duskwood 60 100, 0 Stratholme 600 500 | 0 Scholomance 0 0")
end

-- If saving fails at a door, the session goes on and counts, and the next look at the place tries again.
do
  local game = startAt(STRATHOLME, "large", { account = { history = {
    { zone = "Duskwood", character = "Anna", seconds = 60, copper = 100 }, -- the start is missing
  } } })
  game.lootCoins(5, 0)
  game.pass(600)
  game.zone, game.instance = SCHOLOMANCE[1], { SCHOLOMANCE[2], SCHOLOMANCE[3] }
  for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
    expectEqual("a door with a damaged history works", pcall(game.fire, event, false, false), false)
    game.lootCoins(1, 0)
  end
  expectEqual("the session after a failed door", game.session().coins, 700)
  expectEqual("words after a failed door", game.words(), " | Sell Price | Pause")
  game.pass(1)
  pcall(game.nextFrame)
  game.entry(1).startedAt = MONDAY - 5
  passSlowly(game, 2)
  expectEqual("the third look saves the session", game.sessions(),
    "-5 Duskwood 60 100, 0 Stratholme 603 700 | 0 Scholomance 0 0")
end

-- If saving fails, here because of a file changed by hand, the session is not lost, and its note stays.
do
  local saved = farmed({ hasShare = true })
  saved.account = { history = "text" }
  local game = newGame(saved, 1000, "login")
  expectEqual("Reset with a damaged history works", pcall(game.press, "Reset"), false)
  expectEqual("note after a failed Reset", game.words(), GROUP_SHARE .. " | Sell Price | Resume")
  game.close()
  game.type("tracker") -- draws it anew
  expectEqual("tracker after a failed Reset", game.values(), "4g 82s | 00:42:17 | " .. FARMED)
  expectEqual("note after a failed Reset, drawn anew", game.words(), GROUP_SHARE .. " | Sell Price | Resume")
  expectEqual("saved session after a failed Reset", game.leave().character.session.coins, 12235)
end

print("tracker_test: ok")
