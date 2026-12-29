-- Run from the repo root: luajit tests/radar_map_test.lua
-- Loads RadarMap.lua with the minimap of tests/world.lua, takes the map and gives it back in every way that can end the
-- radar, and compares everything with what was there before: the map, all that hangs on it, the settings and the
-- filter. The player cannot do without the minimap, so here nothing is close enough.
-- Sizes are written out from the build-sheet.md of mark-gathering-nodes, "Parts of the radar", row "Map".

local world = dofile("tests/world.lua")

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s:\nexpected %s\ngot %s"):format(name, tostring(expected), tostring(actual)))
end

local FILES = { "Gathering.lua", "RadarRules.lua", "UI.lua", "RadarMap.lua" }
local MOUSE = { "click", "motion", "wheel" }

-- What the player has: size and dots in percent, isTurning, zooms outside and inside, isEyeElsewhere, uiScale, and
-- parts of other addons. Each can be left out.
local function newDisk(own)
  own = own or {}
  local disk = world.newDisk({ minimapZoom = tostring(own.outside or 0), minimapInsideZoom = tostring(own.inside or 0),
    rotateMinimap = own.isTurning and "1" or "0" })
  disk.layout = { size = own.size or 100, dots = own.dots or 100, isTurning = own.isTurning or false }
  return disk
end
local function login(disk, own)
  own = own or {}
  local game = world.login(disk, { files = FILES, uiScale = own.uiScale })
  function game.ns.isRadarOn() return game.getSaved().radar == true end -- as in Radar.lua, which is not loaded here
  if own.isEyeElsewhere then
    game.stateOf(game.map.eye).points = { { "TOPLEFT", game.uiParent, "TOPLEFT", 300, -20 } }
  end
  if own.addParts then own.addParts(game) end
  game.pass(6)
  return game
end
-- The usual parts of other addons: a button, a hidden one, a sign without a mouse, one with a wheel, and one that
-- forbids addons to touch it
local function addParts(game)
  game.addPart("addon button", { mouse = { "click", "motion" } })
  game.addPart("hidden addon button", { mouse = { "click", "motion" }, isShown = false })
  game.addPart("addon sign", {})
  game.addPart("addon sign with a tooltip", { mouse = { "motion" } })
  game.addPart("addon wheel", { mouse = { "wheel" } }, game.map.backdrop)
  game.addPart("forbidden part", { mouse = { "click" }, isForbidden = true })
end
local function start(own) return login(newDisk(own), own or {}) end

-- Whether the map is home and everything as before. The other zoom may still wait: pending says for which kind.
local function expectBack(name, game, before, pending)
  game.checkMistakes()
  expectEqual(name, game.describeMap(), before)
  local saved = game.getSavedOfCharacter().ownMap
  expectEqual(name .. ", what is still saved", saved and ((saved.outside and "outside " or "")
    .. (saved.inside and "inside " or "")) or "", pending and pending .. " " or "")
  expectEqual(name .. ", the setting that is still saved", game.getSaved().ownRotation, nil)
end

-- What the radar needs, looked at from outside: in the middle of the screen, 560 of 768 high, invisible, no mouse
-- anywhere, zoomed out, turning, larger dots, no areas of quests, and nothing beside it
local function expectRadar(name, game)
  game.checkMistakes()
  local map = game.stateOf(game.map.map)
  local point = map.points[1]
  assert(#map.points == 1 and point[1] == "CENTER" and point[2] == game.uiParent and point[3] == "CENTER"
    and point[4] == 0 and point[5] == 0, name .. ": not in the middle")
  local scale = game.stateOf(game.map.container).scale * game.uiParent:GetEffectiveScale()
  for _, size in ipairs({ map.width, map.height }) do
    assert(math.abs(size * scale - 560 / 768 * world.SCREEN_HEIGHT) < 1e-6, name .. ": wrong size, " .. size * scale)
  end
  expectEqual(name .. ", alpha", map.alpha, 0)
  local function expectNoMouse(part)
    local state = game.stateOf(part)
    for _, key in ipairs(MOUSE) do
      assert(not state.mouse[key] or state.isForbidden, ("%s: %s takes the mouse"):format(name, state.label))
    end
    for _, child in ipairs(state.children) do expectNoMouse(child) end
  end
  expectNoMouse(game.map.map)
  expectNoMouse(game.map.coordinates)
  expectEqual(name .. ", coordinates", game.stateOf(game.map.coordinates).alpha, 0)
  local eye = game.stateOf(game.map.eye)
  local hangsOnMap = eye.points[1][2] == game.map.map
  expectEqual(name .. ", eye", eye.alpha, hangsOnMap and 0 or 1)
  if hangsOnMap then expectNoMouse(game.map.eye) end
  expectEqual(name .. ", mouse of the eye", eye.mouse.click or false, not hangsOnMap)
  local settings = game.describeMap():match("[^\n]*$")
  expectEqual(name .. ", turning", settings:match("turning (%d)"), "1")
  expectEqual(name .. ", quest areas", settings:match("quest areas (%a+)"), "false")
  expectEqual(name .. ", dots", game.getDots(), 1.5)
  expectEqual(name .. ", whose", game.ns.readMap(), "ours")
end
local function take(name, game)
  expectEqual(name .. ", taken", game.ns.takeMap(), true)
  expectRadar(name, game)
end

-- What the addon hears beyond the login, as a text
local function listHeard(game)
  local heard = {}
  for _, frame in ipairs(game.created) do
    for event in pairs(frame.events) do
      if event ~= "PLAYER_LOGIN" and event ~= "ADDON_LOADED" and event ~= "PLAYER_ENTERING_WORLD" then
        table.insert(heard, event)
      end
    end
  end
  table.sort(heard)
  return table.concat(heard, " ")
end

-- The stand-ins stop at everything that the addon may not do with what belongs to the game, or the rest here would
-- prove nothing.
for name, act in pairs({
  ["a field of the map"] = function(all) all.Minimap.isRadar = true end,
  ["a field of the cluster"] = function(all) all.MinimapCluster.isRadar = true end,
  ["a field of the eye"] = function(all) all.QueueStatusButton.isRadar = true end,
  ["an unknown field"] = function(all) return all.Minimap.isRadar end,
  ["a hook on a method"] = function(all) all.hooksecurefunc(all.Minimap, "SetPoint", function() end) end,
  ["a hook on a function"] = function(all) all.hooksecurefunc("ToggleMinimap", function() end) end,
  ["a hook on a script"] = function(all) all.Minimap:HookScript("OnEnter", function() end) end,
  ["a script"] = function(all) all.Minimap:SetScript("OnUpdate", function() end) end,
  ["an event"] = function(all) all.Minimap:RegisterEvent("PLAYER_LOGIN") end,
  ["hiding it"] = function(all) all.Minimap:Hide() end,
  ["another parent"] = function(all) all.Minimap:SetParent(all.UIParent) end,
  ["a scale"] = function(all) all.Minimap:SetScale(2) end,
  ["another mask"] = function(all) all.Minimap:SetMaskTexture("x") end,
  ["half an alpha"] = function(all) all.Minimap:SetAlpha(0.5) end,
  ["a zoom that does not exist"] = function(all) all.Minimap:SetZoom(6) end,
  ["the size of the cluster"] = function(all) all.MinimapCluster:SetSize(1, 1) end,
  ["the dots through the cluster"] = function(all) all.MinimapCluster:SetIconScale(1) end,
  ["the place of the container"] = function(all)
    all.MinimapCluster.MinimapContainer:SetPoint("TOP", all.UIParent, "TOP", 0, 0)
  end,
  ["the button with the zone"] = function(all) all.MinimapCluster.ZoneTextButton:SetAlpha(0) end,
  ["another setting of Edit Mode"] = function(all) all.MinimapCluster:GetSettingValue(2) end,
  ["what is tracked"] = function(all) all.C_Minimap.SetTracking(3, true) end,
}) do
  local game = start()
  local before = game.describeMap()
  expectEqual("the stand-ins, " .. name .. ", raises an error", pcall(act, game.globals), false)
  expectEqual("the stand-ins, " .. name .. ", stops the test", pcall(game.checkMistakes), false)
  expectEqual("the stand-ins, " .. name, game.describeMap(), before)
end
do -- In a fight a protected map refuses without an error, and the test hears of it all the same.
  local game = start()
  game.addPart("secure button", { isProtected = true })
  local before = game.describeMap()
  local map = game.globals.Minimap
  for name, act in pairs({
    SetPoint = function() map:SetPoint("CENTER", game.uiParent, "CENTER", 0, 0) end,
    ClearAllPoints = function() map:ClearAllPoints() end, SetSize = function() map:SetSize(5, 5) end,
    EnableMouse = function() map:EnableMouse(false) end, EnableMouseWheel = function() map:EnableMouseWheel(false) end,
    SetMouseClickEnabled = function() map:SetMouseClickEnabled(false) end,
    SetMouseMotionEnabled = function() map:SetMouseMotionEnabled(false) end,
  }) do
    game.isInFight = true
    act()
    expectEqual(name .. " on a protected map in a fight", game.describeMap(), before)
    expectEqual(name .. " on a protected map in a fight, stops the test", pcall(game.checkMistakes), false)
    game.mistakes = {}
  end
  map:SetAlpha(0) -- is always allowed
  map:SetAlpha(1)
  game.checkMistakes()
  game.isInFight = false
  map:SetSize(5, 5)
  expectEqual("outside a fight", game.stateOf(map).width, 5)
end

-- Whoever never turns the radar on: the file hears of the login and asks for nothing at all.
do
  local game = start({ outside = 3, addParts = addParts })
  local before = game.describeMap()
  game.startFight()
  game.endFight()
  game.goInside(true)
  game.goInside(false)
  game.openEditMode()
  game.pass(60)
  expectEqual("heard without the radar", listHeard(game), "")
  game.logout()
  expectEqual("calls without the radar", game.calls, 0)
  expectBack("without the radar", game, before)
end

-- Every way that ends it, each with everything that the player can have
local ENDS = {
  ["the switch"] = function(game) game.ns.giveMapBack() end,
  ["a fight"] = function(game) game.startFight() end,
  ["a loading screen"] = function(game) game.loadScreen() end,
  ["a logout"] = function(game) game.logout() end,
  ["Edit Mode"] = function(game) game.openEditMode() end,
}
for _, size in ipairs({ 50, 100, 200 }) do
  for _, zoom in ipairs({ 0, 3 }) do
    for _, dots in ipairs({ 50, 200 }) do
      for _, isTurning in ipairs({ false, true }) do
        for _, isEyeElsewhere in ipairs({ false, true }) do
          for _, uiScale in ipairs({ 0.64, 1 }) do
            for _, tellsAtOnce in ipairs({ false, true }) do
              for endName, finish in pairs(ENDS) do
                local name = ("size %d, zoom %d, dots %d, turning %s, eye elsewhere %s, UI scale %g, %s"):format(size,
                  zoom, dots, tostring(isTurning), tostring(isEyeElsewhere), uiScale, endName)
                local game = start({ size = size, outside = zoom, inside = 2, dots = dots, isTurning = isTurning,
                  isEyeElsewhere = isEyeElsewhere, uiScale = uiScale, addParts = addParts })
                game.tellsZoomAtOnce = tellsAtOnce
                local before = game.describeMap()
                take(name, game)
                assert(game.getDraws() >= 1, name .. ": the map has not drawn itself anew")
                game.pass(3)
                expectRadar(name .. ", later", game)
                expectEqual(name .. ", taken twice", game.ns.takeMap(), true)
                finish(game)
                expectBack(name, game, before)
                expectEqual(name .. ", whose afterwards", game.ns.readMap(), "home")
                expectEqual(name .. ", heard afterwards", listHeard(game), "")
                game.pass(3)
                expectBack(name .. ", later", game, before)
                expectEqual(name .. ", once more", game.ns.giveMapBack(), true)
                if endName ~= "a fight" then take(name .. ", again", game) end
              end
            end
          end
        end
      end
    end
  end
end

do -- A frame of another addon that comes while the radar has the map, also on the backdrop, and one that goes
  local game = start({ addParts = addParts })
  take("children", game)
  local own = game.addPart("late button", { mouse = { "click", "motion" } })
  game.addPart("late sign", { mouse = { "motion" } }, game.map.backdrop)
  game.pass(1.1)
  expectRadar("a second after new children", game)
  game.ns.giveMapBack()
  for _, key in ipairs({ "click", "motion" }) do
    expectEqual("late button, " .. key, game.stateOf(own).mouse[key], true)
  end
  local before = game.describeMap()
  take("children, again", game)
  game.ns.giveMapBack()
  expectBack("children, again", game, before)
end

-- Another addon that keeps its pins as hidden children of the map and gives each the mouse anew when it shows it, so
-- that their number stays the same, and one with a button inside its pin. What is under them has to be clickable again
-- a second later, and everything goes back.
do
  local pins, game = {}, nil
  local function countMouse()
    local count = 0
    for _, pin in ipairs(pins) do
      for _, key in ipairs(MOUSE) do if game.stateOf(pin).mouse[key] then count = count + 1 end end
    end
    return count
  end
  local function addPins(all)
    pins = {}
    for index = 1, 12 do
      pins[index] = all.addPart("pin " .. index, { mouse = { "click", "motion" }, isShown = index % 2 == 0 })
    end
    pins[13] = all.addPart("pin with a button", { mouse = { "motion" } })
    pins[14] = all.addPart("button in a pin", { mouse = { "click", "motion" } }, pins[13])
    pins[15] = all.addPart("sign in a button in a pin", { mouse = { "wheel" } }, pins[14])
    all.addPart("forbidden button in a pin", { mouse = { "click" }, isForbidden = true }, pins[13])
  end
  game = start({ outside = 3, addParts = addPins })
  local before = game.describeMap()
  take("pins", game)
  expectEqual("pins, mouse", countMouse(), 0)
  for time = 1, 5 do
    for index = time, 12, 3 do
      local state = game.stateOf(pins[index])
      state.isShown, state.mouse.click, state.mouse.motion = not state.isShown, true, true
    end
    game.stateOf(pins[14]).mouse.click = true
    game.pass(1.1)
    expectRadar("pins, time " .. time, game)
    expectEqual("pins, mouse, time " .. time, countMouse(), 0)
  end
  local late = game.addPart("late button in a pin", { mouse = { "click" } }, pins[13])
  game.pass(1.1)
  expectRadar("a late button in a pin", game)
  for index = 1, 12 do game.stateOf(pins[index]).isShown = index % 2 == 0 end
  game.startFight()
  expectEqual("a late button in a pin, afterwards", game.stateOf(late).mouse.click, true)
  expectEqual("pins, mouse afterwards", countMouse(), 12 * 2 + 1 + 2 + 1)
  expectEqual("pins, afterwards", (game.describeMap():gsub("late button in a pin[^\n]*\n", "")), before)
end

do -- Another addon takes a pin off the map while the radar has it, and uses it on the world map: a second later it has
  -- its mouse again, also what hangs on it, and then nobody touches it any more. Back on the map it loses the mouse.
  local pin, button
  local game = start({ addParts = function(all)
    pin = all.addPart("moving pin", { mouse = { "motion" } })
    button = all.addPart("button in it", { mouse = { "click", "motion" } }, pin)
    all.addPart("pin that stays", { mouse = { "click" } })
  end })
  local before = game.describeMap()
  local mouse, inner = game.stateOf(pin).mouse, game.stateOf(button).mouse
  take("moving pin", game)
  for time = 1, 2 do
    game.movePart(pin, game.uiParent)
    game.pass(1.1)
    expectRadar("moving pin, away, time " .. time, game)
    expectEqual("moving pin, motion, time " .. time, mouse.motion, true)
    expectEqual("moving pin, no clicks, time " .. time, mouse.click or false, false)
    expectEqual("button in it, clicks and motion, time " .. time, inner.click and inner.motion, true)
    inner.click = false -- by its own addon
    game.pass(3)
    expectEqual("button in it, later, time " .. time, inner.click, false)
    inner.click = true
    game.movePart(pin, game.map.map)
    game.pass(1.1)
    expectRadar("moving pin, back again, time " .. time, game)
  end
  game.movePart(pin, game.uiParent)
  game.pass(1.1)
  inner.click = false
  game.ns.giveMapBack()
  expectEqual("button in it, after the radar", inner.click, false)
  inner.click = true
  game.movePart(pin, game.map.map)
  expectBack("moving pin", game, before)
end

do -- It takes the pin off the map right before a fight, in which the game refuses its mouse: it comes after the fight.
  local pin
  local game = start({ addParts = function(all) pin = all.addPart("moving pin", { mouse = { "click" } }) end })
  take("moving pin, fight", game)
  game.movePart(pin, game.map.zoneText)
  game.stateOf(pin).isProtected = true
  game.isInFight = true -- and the event comes later than the next look
  game.pass(1.1)
  game.checkMistakes()
  expectEqual("moving pin, in the fight", game.stateOf(pin).mouse.click, false)
  game.startFight()
  game.pass(3)
  game.endFight()
  game.checkMistakes()
  expectEqual("moving pin, after the fight", game.stateOf(pin).mouse.click, true)
end

do -- What a look at 1,400 pins costs: four questions for each, and nothing that the game writes.
  local game = start({ addParts = function(all)
    for index = 1, 1400 do all.addPart("pin " .. index, { mouse = { "click" }, isShown = index % 3 == 0 }) end
  end })
  take("many pins", game)
  local writes, set = 0, game.hooks
  for _, name in ipairs({ "SetMouseClickEnabled", "SetMouseMotionEnabled", "EnableMouseWheel" }) do
    set[name] = function() writes = writes + 1 end
  end
  local calls = game.calls
  game.pass(10)
  local each = (game.calls - calls) / 10
  assert(each > 1400 * 3 and each < 1400 * 4 + 100, "calls for each look: " .. each)
  expectEqual("many pins, writes", writes, 0)
end

do -- A frame that forbids addons to touch it is asked twice and then never again.
  local counts = {}
  for index, isForbidden in ipairs({ false, true }) do
    local game = start({ addParts = function(all)
      if isForbidden then all.addPart("forbidden part", { mouse = { "click" }, isForbidden = true }) end
    end })
    take("a forbidden part", game)
    game.pass(3)
    local calls = game.calls
    game.pass(5)
    counts[index] = game.calls - calls
  end
  expectEqual("calls with a forbidden part", counts[2], counts[1])
end

-- The player's own look of parts that the radar hides stays, also if it is not the usual one.
do
  local game = start()
  for _, part in ipairs({ "map", "coordinates", "eye" }) do
    local state = game.stateOf(game.map[part])
    state.alpha, state.ownAlpha = 0.6, 0.6
  end
  game.stateOf(game.map.coordinates).mouse = { motion = true }
  local before = game.describeMap()
  take("own look", game)
  game.ns.giveMapBack()
  expectBack("own look", game, before)
  -- An addon has hidden the coordinates for good.
  local state = game.stateOf(game.map.coordinates)
  state.alpha, state.ownAlpha = 0, 0
  before = game.describeMap()
  take("hidden coordinates", game)
  game.ns.giveMapBack()
  expectBack("hidden coordinates", game, before)
end

-- Inside and outside

-- steps: "in" and "out", with "gap" where the event comes a moment after IsIndoors. The radar is open during the first
-- list and closed during the second one.
for _, hasGap in ipairs({ false, true }) do
  for _, tellsAtOnce in ipairs({ false, true }) do
    for _, isLogout in ipairs({ false, true }) do
      for name, case in pairs({
        ["into a cave"] = { { true }, { false, true } },
        ["into a cave and out"] = { { true, false }, { true, false } },
        ["in, out and in"] = { { true, false, true }, { false } },
        ["out of a cave"] = { { false }, { true }, true },
        ["out of a cave and in"] = { { false, true }, { false, true }, true },
        ["no change"] = { {}, { true, false } },
        ["no change, inside"] = { {}, { false, true }, true },
      }) do
        for _, zooms in ipairs({ { 3, 2 }, { 0, 4 }, { 5, 0 }, { 0, 0 } }) do
          name = ("%s, zooms %d and %d, gap %s, logout %s"):format(name, zooms[1], zooms[2], tostring(hasGap),
            tostring(isLogout))
          local own = { outside = zooms[1], inside = zooms[2] }
          local disk = newDisk(own)
          local game = login(disk, own)
          game.tellsZoomAtOnce = tellsAtOnce
          if case[3] then game.goInside(true) end
          local before = game.describeMap()
          take(name, game)
          for _, isInside in ipairs(case[1]) do
            game.goInside(isInside, hasGap)
            game.pass(1.2)
            expectRadar(name .. ", open", game)
            expectEqual(name .. ", zoomed out", game.globals.Minimap:GetZoom(), 0)
          end
          local isInside = case[1][#case[1]]
          if isInside == nil then isInside = case[3] or false end
          if isLogout then
            game.logout()
            game = login(disk, own)
            if isInside then game.goInside(true) end
            game.pass(1)
          else
            game.ns.giveMapBack()
          end
          game.checkMistakes()
          expectEqual(name .. ", zoom of the present kind", game.globals.Minimap:GetZoom(), zooms[isInside and 2 or 1])
          game.pass(3)
          for _, goesIn in ipairs(case[2]) do
            game.goInside(goesIn, hasGap)
            game.pass(1.2)
            expectEqual(name .. ", zoom after " .. (goesIn and "in" or "out"), game.globals.Minimap:GetZoom(),
              zooms[goesIn and 2 or 1])
          end
          -- Once both have been seen, nothing waits any more, and what the player zooms from then on stays.
          game.goInside(not game.globals.IsIndoors())
          game.goInside(not game.globals.IsIndoors())
          expectBack(name .. ", everything", game, before)
          game.zoom(1)
          game.goInside(not game.globals.IsIndoors())
          game.goInside(not game.globals.IsIndoors())
          game.pass(2)
          expectEqual(name .. ", the player's next zoom", game.globals.Minimap:GetZoom(), 1)
        end
      end
    end
  end
end

do -- The radar opens again while the zoom of the other kind still waits, and over another login.
  local own = { outside = 3, inside = 2 }
  local disk = newDisk(own)
  local game = login(disk, own)
  local before = game.describeMap()
  take("waiting zoom", game)
  game.goInside(true)
  game.logout()
  expectEqual("waiting zoom, saved", disk.savedCharacter.ownMap.outside, 3)
  game = login(disk, own)
  game.goInside(true)
  take("waiting zoom, inside", game)
  game.goInside(false)
  game.pass(1)
  expectRadar("waiting zoom, outside", game)
  game.ns.giveMapBack()
  game.goInside(true)
  game.goInside(false)
  expectBack("waiting zoom, everything", game, before)
end

do -- The zoom of the other kind waits over two logins with the switch off.
  local own = { outside = 3, inside = 2 }
  local disk = newDisk(own)
  local game = login(disk, own)
  local before = game.describeMap()
  take("waiting for long", game)
  game.goInside(true)
  game.goInside(false)
  game.pass(1)
  for time = 1, 2 do
    game.logout()
    game = login(disk, own)
    expectEqual("waiting for long, the mark, login " .. time, game.getSavedOfCharacter().hadRadar, true)
  end
  expectEqual("waiting for long, saved", game.getSavedOfCharacter().ownMap.inside, 2)
  game.goInside(true)
  expectEqual("waiting for long, the zoom inside", game.globals.Minimap:GetZoom(), 2)
  expectBack("waiting for long", game, before)
end

do -- The player's zoom inside is that of the radar, so nothing has to wait for the next visit.
  local game = start({ outside = 3, inside = 0 })
  local before = game.describeMap()
  take("zoomed out inside", game)
  game.goInside(true)
  game.goInside(false)
  game.pass(1)
  game.ns.giveMapBack()
  expectBack("zoomed out inside", game, before)
  expectEqual("zoomed out inside, heard", listHeard(game), "")
  -- The same with the one outside.
  game = start({ outside = 0, inside = 3 })
  game.goInside(true)
  before = game.describeMap()
  take("zoomed out outside", game)
  game.goInside(false)
  game.goInside(true)
  game.pass(1)
  game.ns.giveMapBack()
  expectBack("zoomed out outside", game, before)
  -- And with another one it waits, and only the event for that is heard.
  game = start({ outside = 3, inside = 2 })
  take("zoomed in inside", game)
  game.goInside(true)
  game.goInside(false)
  game.pass(1)
  game.ns.giveMapBack()
  expectEqual("zoomed in inside, heard", listHeard(game), "MINIMAP_UPDATE_ZOOM")
end

do -- A key zooms the map while the radar has it. It goes back to 0, and the player's zoom is that from before.
  local game = start({ outside = 3 })
  local before = game.describeMap()
  take("zoomed by a key", game)
  game.zoom(4)
  game.pass(0.2)
  expectRadar("zoomed by a key", game)
  expectEqual("zoomed by a key, zoom", game.globals.Minimap:GetZoom(), 0)
  game.ns.giveMapBack()
  expectBack("zoomed by a key", game, before)
end

-- Not taken

for name, spoil in pairs({
  ["in another place"] = function(game) game.stateOf(game.map.map).points[1][4] = 5 end,
  ["with a second anchor"] = function(game)
    table.insert(game.stateOf(game.map.map).points, { "TOP", game.map.container, "TOP", 0, 0 })
  end,
  ["without an anchor"] = function(game) game.stateOf(game.map.map).points = {} end,
  ["at another point"] = function(game) game.stateOf(game.map.map).points[1][1] = "TOP" end,
  ["on something else"] = function(game) game.stateOf(game.map.map).points[1][2] = game.map.zoneText end,
  ["in the middle of the screen, by another addon"] = function(game)
    game.stateOf(game.map.map).points[1] = { "CENTER", game.uiParent, "CENTER", 0, 0 }
  end,
  ["in another parent"] = function(game) game.stateOf(game.map.map).parent = game.uiParent end,
  ["hidden by the player"] = function(game) game.stateOf(game.map.map).isShown = false end,
  ["with a hidden anchor"] = function(game) game.hidesAnchor = true end,
  ["protected itself"] = function(game) game.stateOf(game.map.map).isProtected = true end,
  ["with something protected on it"] = function(game) game.addPart("secure button", { isProtected = true }) end,
  ["with the hybrid map"] = function(game) game.usesHybridMap = true end,
  ["while the interface is hidden"] = function(game) game.isInterfaceHidden = true end,
  ["in a fight"] = function(game) game.startFight() end,
}) do
  local game = start({ outside = 3 })
  spoil(game)
  local before = game.describeMap()
  expectEqual(name .. ", taken", game.ns.takeMap(), false)
  expectBack(name, game, before)
  local isFree = name:find("^protected") or name:find("^with something") or name:find("^with the hybrid")
    or name:find("^while") or name:find("^in a fight")
  expectEqual(name .. ", whose", game.ns.readMap(), isFree and "home" or "foreign")
  expectEqual(name .. ", heard", game.ns.giveMapBack(), true)
  game.pass(5)
  expectBack(name .. ", later", game, before)
end

-- The start of a fight

-- The event comes before the game refuses anything, or after it.
local function startFight(game, isLate)
  if isLate then game.isInFight = true end
  game.startFight()
end
for _, isLate in ipairs({ false, true }) do
  local name = isLate and "a fight, after the lockdown" or "a fight, before the lockdown"
  local game = start({ outside = 3, inside = 2, dots = 150, addParts = addParts })
  local before = game.describeMap()
  take(name, game)
  startFight(game, isLate)
  expectBack(name, game, before)
  game.pass(20)
  game.endFight()
  expectBack(name .. ", after it", game, before)
  take(name .. ", again", game)

  -- Something protected was hung on the map right before.
  local function addSecure(all) all.addPart("secure button", { isProtected = true, mouse = { "click" } }) end
  game = start({ outside = 3, inside = 2, dots = 150, addParts = function(all)
    addParts(all)
    addSecure(all)
  end })
  before = game.describeMap() -- with the button that comes later
  game = start({ outside = 3, inside = 2, dots = 150, addParts = addParts })
  take(name, game)
  addSecure(game)
  startFight(game, isLate)
  game.checkMistakes()
  if isLate then
    game.pass(5)
    local map = game.stateOf(game.map.map)
    expectEqual(name .. ", protected, alpha", map.alpha, 0)
    expectEqual(name .. ", protected, dots", game.getDots(), 0.01)
    for _, part in ipairs({ "map", "eye", "coordinates" }) do
      for _, key in ipairs(MOUSE) do
        assert(not game.stateOf(game.map[part]).mouse[key], name .. ": takes the mouse in the middle, " .. part)
      end
      expectEqual(name .. ", protected, alpha of " .. part, game.stateOf(game.map[part]).alpha, 0)
    end
    for _, child in ipairs(map.children) do
      local state = game.stateOf(child)
      assert(not state.mouse.click or state.isForbidden or state.isProtected,
        name .. ": takes clicks in the middle, " .. state.label)
    end
    expectEqual(name .. ", protected, taken in the fight", game.ns.takeMap(), false)
    game.endFight()
  end
  expectBack(name .. ", protected", game, before)
  expectEqual(name .. ", protected, whose", game.ns.readMap(), "home")
end

do -- In the last second before a fight another addon has pulled the map home, and something protected hangs on it: it
  -- waits there with our size, invisible, and nothing is refused.
  local function addSecure(all) all.addPart("secure button", { isProtected = true }) end
  local before = start({ outside = 3, addParts = addSecure }).describeMap()
  local game = start({ outside = 3 })
  take("pulled home before a fight", game)
  addSecure(game)
  game.placeMap({ points = { { "CENTER", game.map.container, "CENTER", 0, 0 } } })
  startFight(game, true)
  game.pass(5)
  expectEqual("pulled home before a fight, alpha", game.stateOf(game.map.map).alpha, 0)
  game.endFight()
  expectBack("pulled home before a fight", game, before)
end

do -- Outside a fight the radar gives a map back that has become protected, so that the case above needs bad luck.
  local game = start({ addParts = addParts })
  take("protected meanwhile", game)
  game.addPart("secure button", { isProtected = true })
  game.pass(1.1)
  game.checkMistakes()
  expectEqual("protected meanwhile", game.ns.readMap(), "home")
  expectEqual("protected meanwhile, taken again", game.ns.takeMap(), false)
end

-- In a late fight the game may refuse its own change of the button with the name of the zone inside our call. Then the
-- map goes on turning until the fight is over. The same for the eye, which then stays without a mouse.
for part, check in pairs({
  zoneText = function(game) return game.getSetting("rotateMinimap") end,
  eye = function(game) return game.stateOf(game.map.eye).mouse.click and "0" or "1" end,
}) do
  local game = start({ outside = 3 })
  local before = game.describeMap()
  take("protected: " .. part, game)
  game.stateOf(game.map[part]).isProtected = true
  if part == "eye" then -- it hangs on the map, so the map is protected too
    game.isInFight = true
    game.startFight()
    game.checkMistakes()
    expectEqual("protected eye, map", game.stateOf(game.map.map).alpha, 0)
  else
    game.isInFight = true
    game.startFight()
    game.checkMistakes()
    expectEqual("protected name of the zone, map", game.stateOf(game.map.map).alpha, 1)
  end
  expectEqual("protected: " .. part .. ", in the fight", check(game), "1")
  game.pass(3)
  game.endFight()
  expectEqual("protected: " .. part .. ", after it", check(game), "0")
  expectBack("protected: " .. part, game, before)
end

do -- The game lays its other map over this one while the radar has it: it closes within a second and stays closed.
  local game = start({ outside = 3 })
  local before = game.describeMap()
  take("another map of the game", game)
  game.usesHybridMap = true
  game.pass(1.1)
  expectBack("another map of the game", game, before)
  expectEqual("another map of the game, taken again", game.ns.takeMap(), false)
  game.usesHybridMap = nil
  take("without it again", game)
end

do -- A button that another addon has taken off the map meanwhile and made secure: it gets its mouse after the fight.
  local game = start({ outside = 3, addParts = addParts })
  local own = game.addPart("wandering button", { mouse = { "click", "motion" } })
  take("wandering button", game)
  local state = game.stateOf(own)
  state.parent, state.isProtected = game.map.zoneText, true
  local before = game.describeMap():match("wandering button[^\n]*") -- without a mouse
  startFight(game, true)
  game.checkMistakes()
  expectEqual("wandering button, map", game.stateOf(game.map.map).alpha, 1)
  expectEqual("wandering button, in the fight", game.describeMap():match("wandering button[^\n]*"), before)
  game.endFight()
  game.checkMistakes()
  expectEqual("wandering button, after it", state.mouse.click and state.mouse.motion, true)
  expectEqual("wandering button, saved", game.getSavedOfCharacter().ownMap, nil)
end

-- The player hides the map with the game's key while the radar has it.
do
  local game = start({ outside = 3, addParts = addParts })
  local before = game.describeMap()
  take("hidden meanwhile", game)
  local state = game.stateOf(game.map.map)
  state.isShown = false
  expectEqual("hidden meanwhile, whose", game.ns.readMap(), "foreign")
  game.pass(1.1)
  state.isShown = true
  expectBack("hidden meanwhile, shown again", game, before)
end

-- Other addons

-- What such an addon does with the map: its own place, or the same one as ours, with another size
local OTHERS = {
  ["a corner"] = { points = function(game) return { { "TOPLEFT", game.uiParent, "TOPLEFT", 10, -10 } } end, width = 300,
    height = 300, alpha = 1, mouse = { click = true, motion = true } },
  ["the middle"] = { points = function(game) return { { "CENTER", game.uiParent, "CENTER", 0, 0 } } end, width = 400,
    height = 400, alpha = 1, mouse = {} },
}
for otherName, other in pairs(OTHERS) do
  for _, takesSettings in ipairs({ false, true }) do
    for _, length in ipairs({ "a minute", "a minute, and the radar is switched off", "half a second" }) do
      local isLong = length ~= "half a second"
      local name = ("another addon in %s, settings %s, %s"):format(otherName, tostring(takesSettings), length)
      local game = start({ outside = 3, dots = 150, addParts = addParts })
      local before = game.describeMap()
      take(name, game)
      local found = game.copyMap()
      local hitArea = game.stateOf(game.map.map).keys.ZoomHitArea
      game.placeMap({ points = other.points(game), width = other.width, height = other.height, alpha = other.alpha,
        mouse = other.mouse })
      if isLong then
        game.pass(1.1)
        game.checkMistakes()
        expectEqual(name .. ", whose", game.ns.readMap(), "foreign")
        expectEqual(name .. ", taken from it", game.ns.takeMap(), false)
        local held = game.copyMap()
        -- Everything else is as before, and the map stays with the other one, whatever happens.
        assert(game.describeMap():find("dots 1.5, turning 0, quest areas true", 1, true), name .. ": the settings")
        expectEqual(name .. ", coordinates", game.stateOf(game.map.coordinates).alpha, 1)
        if takesSettings then -- it has a switch for turning, and a mouse of its own for this part
          game.set("rotateMinimap", "1")
          game.stateOf(hitArea).mouse = {}
        end
        if length:find("switched off") then
          expectEqual(name .. ", is everything back", game.ns.giveMapBack(), false)
        end
        game.pass(60)
        startFight(game, true)
        game.pass(5)
        game.endFight()
        game.loadScreen()
        game.pass(5)
        game.checkMistakes()
        for _, key in ipairs({ "width", "height", "alpha" }) do
          expectEqual(name .. ", left alone, " .. key, game.copyMap()[key], held[key])
        end
        expectEqual(name .. ", left alone, place", game.copyMap().points[1][1], held.points[1][1])
        expectEqual(name .. ", left alone, turning", game.getSetting("rotateMinimap"), takesSettings and "1" or "0")
      end
      -- It puts back what it has found: our place, our size, invisible, without a mouse, turning and zoomed out.
      game.placeMap(found)
      if takesSettings then
        game.set("rotateMinimap", "1")
        game.zoom(0)
      end
      game.pass(1.1)
      if isLong then
        expectBack(name .. ", put back", game, before)
      else
        expectRadar(name .. ", put back", game)
        game.ns.giveMapBack()
        expectBack(name .. ", put back and closed", game, before)
      end
    end
  end
end

do -- It uses our place, invisible as ours, with another size. Nobody can tell it from a map that got lost, so it goes
  -- home. When that addon then puts back what it had found, it goes home once more.
  local game = start({ outside = 3, addParts = addParts })
  local before = game.describeMap()
  take("an invisible map in the middle", game)
  local found = game.copyMap()
  game.placeMap({ width = 400, height = 400 })
  game.pass(1.1)
  expectBack("an invisible map in the middle", game, before)
  game.placeMap(found)
  game.pass(1.1)
  expectBack("an invisible map in the middle, put back", game, before)
end

do -- The same, and the size cannot be set for a while: the map is home, but not seen with a wrong size.
  local game = start({ outside = 3, addParts = addParts })
  local before = game.describeMap()
  take("a size that fails", game)
  game.placeMap({ width = 400, height = 400 })
  game.fails.SetSize = true
  game.pass(3)
  expectEqual("a size that fails, alpha", game.stateOf(game.map.map).alpha, 0)
  game.fails = {}
  game.pass(1.1)
  expectBack("a size that fails", game, before)
end

do -- It puts the map home by itself with a size and a look of its own: that is its business.
  local game = start({ outside = 3, addParts = addParts })
  take("home with another size", game)
  game.placeMap({ points = { { "TOP", game.uiParent, "TOP", 0, 0 } }, width = 300, height = 300, alpha = 1,
    mouse = { click = true } })
  game.pass(2)
  game.placeMap({ points = { { "CENTER", game.map.container, "CENTER", 0, 0 } } })
  game.pass(1.1)
  game.checkMistakes()
  expectEqual("home with another size", game.stateOf(game.map.map).width, 300)
  expectEqual("home with another size, alpha", game.stateOf(game.map.map).alpha, 1)
  expectEqual("home with another size, saved", game.getSavedOfCharacter().ownMap, nil)
end

do -- It puts the map home by itself, but with what it has found otherwise.
  local game = start({ outside = 3, addParts = addParts })
  local before = game.describeMap()
  local home = game.copyMap()
  take("home by the other one", game)
  local found = game.copyMap()
  game.placeMap({ points = { { "TOP", game.uiParent, "TOP", 0, 0 } }, width = 100, height = 100, alpha = 1 })
  game.pass(2)
  found.points = home.points
  game.placeMap(found)
  game.pass(1.1)
  expectBack("home by the other one", game, before)
end

do -- Long after everything was given back it puts the map where it had found it once.
  local game = start({ outside = 3, addParts = addParts })
  local before = game.describeMap()
  take("late", game)
  local found = game.copyMap()
  game.ns.giveMapBack()
  game.pass(120)
  game.placeMap(found)
  game.set("rotateMinimap", "1")
  game.zoom(0)
  game.pass(1.1)
  expectBack("late", game, before)
  -- And another big map in the middle of the screen is left alone from now on.
  game.placeMap({ points = { { "CENTER", game.uiParent, "CENTER", 0, 0 } }, width = 400, height = 400, alpha = 0 })
  game.pass(10)
  game.checkMistakes()
  expectEqual("a big map of another addon, whose", game.ns.readMap(), "foreign")
  expectEqual("a big map of another addon, size", game.stateOf(game.map.map).width, 400)
end

for _, setsAlpha in ipairs({ false, true }) do -- One that pulls the map home at each SetPoint
  local game = start({ outside = 3, addParts = addParts })
  local before = game.describeMap()
  local state = game.stateOf(game.map.map)
  game.hooks.SetPoint = function()
    state.points = { { "CENTER", game.map.container, "CENTER", 0, 0 } }
    if setsAlpha then state.alpha = 1 end
  end
  expectEqual("pulled home, taken", game.ns.takeMap(), false)
  expectBack("pulled home", game, before)
  expectEqual("pulled home, whose", game.ns.readMap(), "denied") -- or the radar would try again each second
  local draws = game.getDraws()
  expectEqual("pulled home, taken again", game.ns.takeMap(), false)
  game.pass(10)
  expectBack("pulled home, later", game, before)
  expectEqual("pulled home, drawn anew", game.getDraws(), draws)
end

do -- One that pins the size of the map: the radar does not get it, and it is home with that size.
  local game = start({ outside = 3, addParts = addParts })
  local state = game.stateOf(game.map.map)
  state.width, state.height = 250, 250
  local before = game.describeMap()
  game.hooks.SetSize = function() state.width, state.height = 250, 250 end
  expectEqual("pinned size, taken", game.ns.takeMap(), false)
  expectBack("pinned size", game, before)
  expectEqual("pinned size, whose", game.ns.readMap(), "denied")
  -- It has learned another size in the meantime. Better that one than no map.
  game = start({ outside = 3, addParts = addParts })
  take("size pinned later", game)
  state = game.stateOf(game.map.map)
  game.hooks.SetSize = function() state.width, state.height = 250, 250 end
  game.ns.giveMapBack()
  game.pass(1.1)
  game.checkMistakes()
  expectEqual("size pinned later, alpha", state.alpha, 1)
  expectEqual("size pinned later, place", state.points[1][2], game.map.container)
  expectEqual("size pinned later, saved", game.getSavedOfCharacter().ownMap, nil)
end

do -- One that makes the map visible at each SetPoint, and then an error before it has its size
  local game = start({ outside = 3, addParts = addParts })
  local before = game.describeMap()
  game.hooks.SetPoint = function() game.stateOf(game.map.map).alpha = 1 end
  game.fails.SetSize = true
  expectEqual("visible in the middle, taken", pcall(game.ns.takeMap), false)
  game.fails = {}
  game.pass(1.1)
  expectBack("visible in the middle", game, before)
end

do -- One that puts the map in a corner of its own at each SetPoint: there it is seen and works, with its own size.
  local game = start({ outside = 3, addParts = addParts })
  local before = game.describeMap()
  local state = game.stateOf(game.map.map)
  local corner = { "TOP", game.uiParent, "TOP", 0, 0 }
  game.hooks.SetPoint = function() state.points = { { unpack(corner) } } end
  expectEqual("put in a corner, taken", game.ns.takeMap(), false)
  local expected = before:gsub("at CENTER MinimapContainer CENTER 0 0", "at TOP UIParent TOP 0 0")
  expectBack("put in a corner", game, expected)
  expectEqual("put in a corner, whose", game.ns.readMap(), "denied")
  expectEqual("put in a corner, taken again", game.ns.takeMap(), false)
  game.pass(10)
  expectBack("put in a corner, later", game, expected)

  -- And if a step fails then, it is tried again there too.
  game = start({ outside = 3, dots = 150, addParts = addParts })
  expected = game.describeMap():gsub("at CENTER MinimapContainer CENTER 0 0", "at TOP UIParent TOP 0 0")
  state = game.stateOf(game.map.map)
  game.hooks.SetPoint = function() state.points = { { "TOP", game.uiParent, "TOP", 0, 0 } } end
  game.fails.GetSettingValue = true
  game.ns.takeMap()
  game.fails = {}
  game.pass(1.1)
  expectBack("put in a corner, with an error", game, expected)
end

do -- Should SetPoint not take the place of the same point, there is no radar, and the map is where it was.
  local game = start({ outside = 3, addParts = addParts })
  local before = game.describeMap()
  game.keepsPoints = true
  expectEqual("two points, taken", game.ns.takeMap(), false)
  expectBack("two points", game, before)
end

for _, name in ipairs({ "SetPoint", "SetSize", "SetAlpha", "SetZoom", "SetIconScale", "SetMouseClickEnabled" }) do
  -- One whose hook raises an error each time. The map has moved by then.
  local game = start({ outside = 3, addParts = addParts })
  local before = game.describeMap()
  game.hooks[name] = function() error("a planned error in a hook", 0) end
  local isDone, message = pcall(game.ns.takeMap)
  expectEqual("a hook of " .. name .. " with an error", isDone, false)
  expectEqual("a hook of " .. name .. ", the error", message, "a planned error in a hook")
  game.pass(1.1)
  game.checkMistakes()
  expectEqual("a hook of " .. name .. ", everything", game.describeMap(), before)
  expectEqual("a hook of " .. name .. ", told of besides", game.plannedErrors, 0) -- the caller has the error already
end

-- An error at every single call, before it works and after it has worked

local function countCalls(act)
  local game = start({ outside = 3, inside = 2, dots = 150, addParts = addParts })
  local from = game.calls
  act(game)
  return game.calls - from
end
local ACTS = {
  ["taking"] = { function() end, function(game) pcall(game.ns.takeMap) end },
  ["giving back"] = { function(game) game.ns.takeMap() end, function(game) game.ns.giveMapBack() end },
  ["giving back in a cave"] = { function(game)
    game.ns.takeMap()
    game.goInside(true)
  end, function(game) game.ns.giveMapBack() end },
  ["the start of a fight"] = { function(game) game.ns.takeMap() end, function(game) startFight(game, true) end },
  ["a look, and then the end"] = { function(game) game.ns.takeMap() end, function(game)
    game.addPart("late sign", { mouse = {} })
    game.pass(1.1)
    game.ns.giveMapBack()
  end },
  ["a change of the zoom, and then the end"] = { function(game) game.ns.takeMap() end, function(game)
    game.goInside(true)
    game.goInside(false)
    game.ns.giveMapBack()
  end },
}
local steps = 0
for name, act in pairs(ACTS) do
  local count = countCalls(function(game)
    act[1](game)
    act[2](game)
  end)
  for number = 1, count do
    for _, failsAfter in ipairs({ false, true }) do
      local game = start({ outside = 3, inside = 2, dots = 150, addParts = addParts })
      act[1](game)
      local before = start({ outside = 3, inside = 2, dots = 150, addParts = addParts }).describeMap()
      game.failAt, game.failsAfter = game.calls + number, failsAfter
      act[2](game)
      game.pass(1.1) -- a second later at the latest
      game.failAt = nil -- if there were fewer calls than that
      local at = ("an error at call %d of %s%s"):format(number, name, failsAfter and ", after it has worked" or "")
      game.checkMistakes()
      if name == "taking" and game.ns.readMap() == "ours" then
        -- The call was beyond the end of taking, or the error did no harm.
        expectRadar(at, game)
        game.ns.giveMapBack()
        game.pass(1.1)
      end
      if game.isInFight then game.endFight() end
      if name:find("^a look") then -- without the part that has come
        local lines = {}
        for line in game.describeMap():gmatch("[^\n]+") do
          if not line:find("^late sign") then table.insert(lines, line) end
        end
        expectEqual(at, table.concat(lines, "\n"), before)
      elseif name:find("cave") or name:find("zoom") then -- the other zoom waits for the next visit
        expectEqual(at .. ", home", game.ns.readMap(), "home")
        game.goInside(false)
        game.goInside(true)
        game.goInside(false)
        expectEqual(at, game.describeMap(), before)
      else
        expectEqual(at, game.describeMap(), before)
      end
      steps = steps + 1
    end
  end
end
assert(steps > 1000, "hardly any step has failed: " .. steps)

-- An error at every single call of the logout, after which no look comes any more: what the game saves is the player's
-- own at once, and the next login finds nothing to do.
do
  local own = { outside = 3, inside = 2, dots = 150 }
  local count = countCalls(function(game)
    game.ns.takeMap()
    game.logout()
  end)
  for number = 1, count do
    local name = "an error at call " .. number .. " of the logout"
    local disk = newDisk(own)
    local game = login(disk, own)
    local before = game.describeMap()
    game.ns.takeMap()
    game.failAt = game.calls + number
    game.logout()
    game.checkMistakes()
    expectEqual(name, ("%s %s %s"):format(disk.settings.rotateMinimap, disk.settings.minimapZoom,
      tostring(disk.hasQuestAreas)), "0 3 true")
    expectEqual(name .. ", what waits", disk.saved.ownRotation, nil)
    expectBack(name .. ", the next login", login(disk, own), before)
  end
end

-- One kind of call fails for a while, whatever we try, and then works again.
for _, name in ipairs({ "SetPoint", "SetSize", "SetAlpha", "SetZoom", "SetIconScale", "SetCVar", "GetCVar",
  "SetTracking", "GetTrackingFilter", "GetPoint", "GetNumPoints", "GetWidth", "GetAlpha", "GetZoom", "GetParent",
  "IsProtected", "SetMouseClickEnabled", "SetMouseMotionEnabled", "EnableMouseWheel", "GetSettingValue",
  "IsMouseClickEnabled", "IsIndoors", "GetNumChildren", "GetChildren" }) do
  for _, failsAfter in ipairs({ false, true }) do
    local game = start({ outside = 3, dots = 100, addParts = addParts })
    local before = game.describeMap()
    take(name, game)
    game.fails[name], game.failsAfter = true, failsAfter
    game.ns.giveMapBack()
    game.pass(5)
    game.checkMistakes()
    local map = game.stateOf(game.map.map)
    if map.points[1][2] == game.uiParent or map.width ~= 198 then
      expectEqual(name .. " fails, the map is not home, alpha", map.alpha, 0)
      assert(not map.mouse.click, name .. " fails: the map takes clicks where it does not belong")
    end
    game.fails = {}
    game.pass(1.1)
    expectBack(name .. " works again", game, before)
    -- The player's window for errors gets it, but only once. That the dots have no size to read is no error.
    expectEqual(name .. " fails, told", game.plannedErrors, game.raised > 0 and name ~= "GetSettingValue" and 1 or 0)
    take(name .. ", taken again", game)
  end
end

do -- The size of the dots can never be read: they get the usual one, and the radar works on.
  local game = start({ outside = 3, dots = 100, addParts = addParts })
  local before = game.describeMap()
  game.fails.GetSettingValue = true
  for time = 1, 2 do
    take("dots without a size, " .. time, game)
    game.ns.giveMapBack()
    game.pass(1.1)
    expectBack("dots without a size, " .. time, game, before)
  end
end

-- What the next login finds

for _, own in ipairs({ { outside = 3, inside = 2 }, { outside = 3, isTurning = true, dots = 200, size = 50 } }) do
  for _, losesSettings in ipairs({ true, false }) do
    -- hasMark: whether the radar was open in an earlier session. isOn: whether the switch is still on at the login
    -- after the crash. It is off if the crash was in the session with the first click on it, if another character has
    -- turned it off, or if that is done in the first seconds after the login.
    for _, hasMark in ipairs({ true, false }) do
      for _, isOn in ipairs({ true, false }) do
        local name = ("settings lost %s, open before %s, switch %s"):format(tostring(losesSettings),
          tostring(hasMark), tostring(isOn))
        local disk = newDisk(own)
        disk.saved = { radar = true }
        local game = login(disk, own)
        local before = game.describeMap()
        if hasMark then
          -- A reload and a logout: a new map in its place, and the settings are back.
          take(name .. ", logout", game)
          game.logout()
          expectBack(name .. ", logout", game, before)
          expectEqual(name .. ", logout, saved", disk.savedCharacter.ownMap, nil)
          game = login(disk, own)
          expectBack(name .. ", the login after a logout", game, before)
        end

        -- A crash with the map taken. The game may have kept its settings by then or not.
        take(name .. ", crash", game)
        game.crash(losesSettings)
        disk.saved.radar = isOn or nil
        game = login(disk, own)
        local expected = before
        if not losesSettings then
          expected = expected:gsub("zoom 3 outside", "zoom 0 outside") -- number 6 of the assumptions
          -- Edit Mode sets turning and dots by itself. Of the areas nobody knows after the very first session.
          if not hasMark and not isOn then expected = expected:gsub("quest areas true", "quest areas false") end
        end
        expectBack(name .. ", the login after a crash", game, expected)
        expectEqual(name .. ", the mark after it", game.getSavedOfCharacter().hadRadar, hasMark or nil)
        take(name .. ", after a crash", game)
        game.ns.giveMapBack()
        expectBack(name .. ", and one more time", game, (expected:gsub("quest areas false", "quest areas true")))
      end
    end
  end
end

do -- A crash in the session after one that has left a zoom waiting: that one is still known.
  local own = { outside = 3, inside = 2 }
  local disk = newDisk(own)
  local game = login(disk, own)
  local before = game.describeMap()
  take("crash later", game)
  game.goInside(true)
  game.logout()
  game = login(disk, own)
  game.crash()
  game = login(disk, own)
  expectBack("crash later", game, before)
end

do -- A logout in a late fight in which the game refuses the setting: Edit Mode sets it at the next login.
  local own = { outside = 3 }
  local disk = newDisk(own)
  local game = login(disk, own)
  local before = game.describeMap()
  take("logout in a fight", game)
  game.stateOf(game.map.zoneText).isProtected = true
  game.isInFight = true
  game.logout()
  expectEqual("logout in a fight, saved", disk.saved.ownRotation, "0")
  expectBack("the login after a logout in a fight", login(disk, own), before)
end

-- What is saved is damaged: no error at the login, and nothing of it reaches the map.
for name, saved in pairs({
  ["a number"] = 5, ["a text"] = "x", ["true"] = true, ["false"] = false, ["an empty table"] = {},
  ["odd zooms"] = { outside = 6, inside = -1 }, ["half a zoom"] = { outside = 1.5, inside = "2" },
  ["tables"] = { outside = {}, inside = {} }, ["other fields"] = { note = "x" },
}) do
  local own = { outside = 3, inside = 2, isTurning = name == "odd zooms" }
  local disk = newDisk(own)
  disk.savedCharacter = { ownMap = saved, trackerTSM = false, hadRadar = saved }
  disk.saved = { ownRotation = saved, textSize = "large" }
  local game = login(disk, own)
  local before = login(newDisk(own), own).describeMap()
  expectBack("damaged: " .. name, game, before)
  expectEqual("damaged: " .. name .. ", the rest", game.getSavedOfCharacter().trackerTSM, false)
  expectEqual("damaged: " .. name .. ", the rest of the account", game.getSaved().textSize, "large")
  take("damaged: " .. name, game)
  game.ns.giveMapBack()
  expectBack("damaged, taken: " .. name, game, before)
end

do -- The radar can open before our five seconds after a login are over.
  local own = { outside = 3, inside = 2 }
  local disk = newDisk(own)
  local before = login(disk, own).describeMap()
  disk.savedCharacter, disk.saved = { ownMap = { outside = 3 } }, { radar = true }
  disk.settings.minimapZoom, disk.hasQuestAreas = "0", false
  local game = world.login(disk, { files = FILES })
  game.pass(3)
  take("soon after a login", game)
  game.pass(5)
  expectRadar("soon after a login, later", game)
  game.ns.giveMapBack()
  expectBack("soon after a login", game, before)
end

-- A long play of everything in any order, also two things at once. The test keeps the player's own values by itself.
-- After each step the map is the radar or with another addon, or it is home a second later, exactly as the player has
-- it.
do
  local seed = 3
  local function pick(count) -- the same numbers on every computer
    seed = (seed * 16807) % 2147483647
    return seed % count + 1
  end
  local counts = { taken = 0, home = 0, foreign = 0, logins = 0 }
  for _ = 1, 40 do
    local own = { outside = pick(6) - 1, inside = pick(6) - 1, size = 100, dots = 100, isTurning = pick(2) == 1,
      addParts = addParts }
    local disk = newDisk(own)
    disk.saved = { radar = true }
    local game = login(disk, own)
    game.tellsZoomAtOnce = pick(2) == 1
    local isInside, found = false, nil
    local function getZoom() return isInside and own.inside or own.outside end
    -- Home, with everything as the player has it. The other zoom may wait.
    local function checkHome(name)
      game.checkMistakes()
      local expected = login(newDisk(own), own)
      if isInside then expected.goInside(true) end
      local actual, wanted = game.describeMap(), expected.describeMap()
      local other = isInside and "%d outside" or "%d inside"
      expectEqual(name, (actual:gsub(other, "?")), (wanted:gsub(other, "?")))
      counts.home = counts.home + 1
    end
    local acts = {
      function() if game.ns.takeMap() then counts.taken = counts.taken + 1 end end,
      function() if game.ns.takeMap() then counts.taken = counts.taken + 1 end end,
      function() game.ns.giveMapBack() end,
      function() if game.isInFight then game.endFight() else startFight(game, pick(2) == 1) end end,
      function()
        -- Until the map has told of the last step and has followed. Within that tenth of a second a zoom can end up on
        -- the wrong side of the door, which is accepted.
        game.pass(0.1)
        isInside = not isInside
        game.goInside(isInside, pick(2) == 1)
        game.pass(0.2)
      end,
      function() game.fire("PLAYER_LEAVING_WORLD") end,
      function() game.pass(pick(20) / 10) end,
      function() -- the player changes the look in Edit Mode, which is only there outside a fight
        if game.isInFight then return end
        game.openEditMode()
        if game.ns.readMap() ~= "home" then return end
        own.size, own.dots, own.isTurning = 50 * pick(4), 50 * pick(4), pick(2) == 1
        game.useLayout({ size = own.size, dots = own.dots, isTurning = own.isTurning })
      end,
      function() -- and zooms, if the map is there
        if game.ns.readMap() ~= "home" or game.getSavedOfCharacter().ownMap then return end
        local zoom = pick(6) - 1
        game.zoom(zoom)
        own[isInside and "inside" or "outside"] = zoom
      end,
      function() -- another addon takes the map and gives it back
        if found then
          game.placeMap(found)
          found = nil
        elseif not game.isInFight then
          found = game.copyMap()
          game.placeMap({ points = { { "TOP", game.uiParent, "TOP", 0, -5 } }, width = 300, height = 300, alpha = 1 })
          counts.foreign = counts.foreign + 1
        end
      end,
      function()
        if found or pick(4) > 1 then return end
        game.logout()
        game = login(disk, own)
        if isInside then game.goInside(true) end
        game.pass(1)
        counts.logins = counts.logins + 1
      end,
    }
    for step = 1, 120 do
      acts[pick(#acts)]()
      if pick(3) == 1 then acts[pick(#acts)]() end
      game.checkMistakes()
      if not found and pick(3) == 1 then
        game.ns.giveMapBack()
        game.pass(1.1)
        checkHome("long play, step " .. step)
        expectEqual("long play, zoom", game.globals.Minimap:GetZoom(), getZoom())
      end
    end
  end
  assert(counts.taken > 300 and counts.home > 500 and counts.foreign > 100 and counts.logins > 20,
    ("the long play has hardly played anything: %d %d %d %d"):format(counts.taken, counts.home, counts.foreign,
      counts.logins))
end

print("radar_map_test: ok")
