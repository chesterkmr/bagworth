-- Run from the repo root: luajit tests/near_beam_test.lua
-- Loads the files for the full beam with the world of tests/world.lua. Checks what the beam looks like and when it is
-- there, and above all that the four settings of the game that it borrows are the player's own again after everything
-- that can end a session.
-- Sizes and strengths are written out here from the build-sheet.md of mark-gathering-nodes and never read from the
-- addon: a wrong number there has to be found here.

local world = dofile("tests/world.lua")
local HIDDEN = world.HIDDEN

local function expectEqual(name, actual, expected)
  assert(actual == expected, ("%s: expected %s, got %s"):format(name, tostring(expected), tostring(actual)))
end

local HERBALISM, MINING, SKINNING = 182, 186, 393

local MAGEROYAL = { name = "Mageroyal", id = 1624 }
local DREAMFOIL = { name = "Dreamfoil", id = 176584 }
local LOTUS = { name = "Black Lotus", id = 176589 }
local COPPER = { name = "Copper Vein", id = 1731 }
local RICH_VEIN = { name = "Rich Thorium Vein", id = 175404 }
local OOZE_VEIN = { name = "Ooze Covered Rich Thorium Vein", id = 177388 }
local HEAVY_VEIN = { name = "Heavy Thorium Vein", id = 566779 }
local SMALL_VEIN = { name = "Small Thorium Vein", id = 324 }
local MAILBOX = { name = "Mailbox", id = 142094 }
local CACTUS = { name = "Prickly Pear Fruit", id = 180 }
local INNKEEPER = { name = "Innkeeper Grosk", id = 6928, isPerson = true }
local CORPSE = { name = "War Golem", id = 2751, isPerson = true } -- that can be mined

local COLUMN, RAY = "Interface\\AddOns\\Baggregate\\images\\Beam", "Interface\\AddOns\\Baggregate\\images\\BeamRay"
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local IS_ORE = { [900002] = true } -- by the number of the object
for _, number in ipairs(world.NODES.ore) do IS_ORE[number] = true end

-- How far the column reaches above and below the lower edge of the plate, in units of a screen 768 high
local TOP, FOOT_HERB, FOOT_ORE = 190, 50, 100

-- What the player sees: "none", or the name and how many rays. The sign is checked against the kind of the node.
-- Stops the test at a beam of which a part is missing.
local function read(game)
  local columns, rays, circles, sign, text = 0, 0, 0, nil, "no name"
  local seen = game.listSeen()
  for _, part in ipairs(seen) do
    local object = part.object
    if object.file == RAY then
      if part.alpha > 0 then rays = rays + 1 end
    elseif object.file == COLUMN then columns = columns + 1
    elseif object.file == CIRCLE then circles = circles + 1
    elseif object.atlas then sign = object.atlas
    elseif object.text then text = object.text end
  end
  if #seen == 0 then return "none" end
  assert(columns == 3 and circles == 3 and rays % 3 == 0, "a part of the beam is missing")
  expectEqual("sign", sign, IS_ORE[game.picked.id] and "Mobile-Mining" or "Mobile-Herbalism")
  return text .. (rays > 0 and ", " .. rays / 3 .. " rays" or "")
end

-- The parts of the beam that move at the moment, and how: the column, sign and name, or the rays
local function readMotion(game)
  local moving = {}
  for _, group in ipairs(game.created) do
    if group.motions and game.isRunning(group) then
      for _, motion in ipairs(group.motions) do
        table.insert(moving, ("%s %s to %s, %g s after %g, %s%s"):format(motion.kind, motion.from, motion.to,
          motion.duration, motion.startDelay, motion.smoothing, motion.origin and ", " .. motion.origin or ""))
      end
    end
  end
  table.sort(moving)
  return table.concat(moving, "; ")
end
local COMES = "Alpha 0 to 1, 0.3 s after 0, OUT; Scale 1 0.01 to 1 1, 0.3 s after 0, OUT, BOTTOM 0 0"
local RAYS_OPEN = "Scale 0.3 0.3 to 1 1, 0.3 s after 0.15, OUT, CENTER 0 0"
local function areRaysOpening(game) return readMotion(game):find(RAYS_OPEN, 1, true) ~= nil end

-- Nothing of ours may be left on a plate, not even something that is hidden.
local function expectOffPlates(name, game)
  for _, object in ipairs(game.created) do
    assert(not game.isOnPlate(object), name .. ": something of ours is still on a nameplate")
  end
end

-- Watches every write: the player's own value has to be saved before ours takes its place.
local function watch(game)
  function game.beforeWrite(name, value, before)
    local own = game.getSaved().ownInteract
    assert(own and own[name], name .. " is written before the own value is saved")
    value, before = tonumber(value), tonumber(before)
    if value ~= tonumber(own[name]) and value ~= before then
      expectEqual("saved value of " .. name, tonumber(own[name]), before)
    end
  end
  return game
end
local function login(disk, character) return watch(world.login(disk, character)) end

-- A login that is over, with the switch on
local function start(character, settings)
  local game = login(world.newDisk(settings), character)
  game.pass(6)
  game.ns.switchNearBeam(true)
  return game
end

-- What the beam stands on

do
  local game = start()
  expectEqual("nothing near", read(game), "none")
  for _, case in ipairs({
    { MAGEROYAL, "Mageroyal" }, { COPPER, "Copper Vein" }, { MAILBOX, "none" }, { LOTUS, "Black Lotus, 4 rays" },
    { CACTUS, "none" }, { RICH_VEIN, "Rich Thorium Vein, 4 rays" }, { SMALL_VEIN, "Small Thorium Vein" },
    { OOZE_VEIN, "Ooze Covered Rich Thorium Vein, 4 rays" }, { INNKEEPER, "none" }, { CORPSE, "none" },
    { HEAVY_VEIN, "Heavy Thorium Vein, 4 rays" }, { DREAMFOIL, "Dreamfoil" },
  }) do
    for _, addsFirst in ipairs({ false, true }) do
      game.pick(nil)
      game.pick(MAGEROYAL)
      game.addsFirst = addsFirst -- the new plate can come before the old one goes
      game.pick(case[1])
      game.pass(1)
      expectEqual("from a Mageroyal to " .. case[1].name, read(game), case[2])
      game.pick(LOTUS)
      game.pass(1)
      expectEqual("and on to a Black Lotus", read(game), "Black Lotus, 4 rays")
      game.pick(case[1])
      game.pass(1)
      expectEqual("and back to " .. case[1].name, read(game), case[2])
      game.pick(nil)
      expectEqual("gone", read(game), "none")
      expectOffPlates("gone", game)
    end
  end
end

-- Every herb and every vein of the client has its beam from the first time on, for a character that has never gathered
-- anything, and for nobody without the profession. Six of them have rays.
do
  local RARE = { [176589] = true, [657409] = true, [175404] = true, [176644] = true, [177388] = true, [566779] = true }
  local both, herbalist, miner = start(), start({ skills = { HERBALISM } }), start({ skills = { MINING } })
  local count, rare = 0, 0
  for kind, numbers in pairs(world.NODES) do
    for _, number in ipairs(numbers) do
      local seen = "Node " .. number .. (RARE[number] and ", 4 rays" or "")
      for _, case in ipairs({
        { both, seen }, { herbalist, kind == "herb" and seen or "none" }, { miner, kind == "ore" and seen or "none" },
      }) do
        local game = case[1]
        game.pick({ name = "Node " .. number, id = number })
        game.pass(1)
        expectEqual(kind .. " " .. number .. ", never gathered", read(game), case[2])
        expectEqual(kind .. " " .. number .. ", saved places", game.getSaved().places, nil)
      end
      count, rare = count + 1, rare + (RARE[number] and 1 or 0)
    end
  end
  expectEqual("herbs and veins", count .. ", " .. rare .. " with rays", "153, 6 with rays")
end

-- A herb or a vein that a later version of the game adds. The numbers of what was gathered before say what it is.
do
  local NEW_HERB, NEW_VEIN = { name = "New Herb", id = 900001 }, { name = "New Vein", id = 900002 }
  local function gather(game, spell, node)
    game.cast(spell, node.name)
    game.loot({ 785 }, ("GameObject-0-6783-1-5-%d-00004D2F6B"):format(node.id), false, true)
    game.pick(nil)
  end
  local function see(game, node)
    game.pick(nil)
    game.pick(node)
    game.pass(1)
    return read(game)
  end
  local disk = world.newDisk()
  local game = login(disk)
  game.pass(6)
  game.ns.switchNearBeam(true)
  expectEqual("the first new herb", see(game, NEW_HERB), "none")
  gather(game, 2366, NEW_HERB)
  expectEqual("the second new herb", see(game, NEW_HERB), "New Herb")
  expectEqual("another new one", see(game, { name = "New Herb 2", id = 900003 }), "none")
  expectEqual("a mailbox", see(game, MAILBOX), "none")
  expectEqual("the first new vein", see(game, NEW_VEIN), "none")
  gather(game, 2575, NEW_VEIN)
  expectEqual("the second new vein", see(game, NEW_VEIN), "New Vein")
  game.hides = "name"
  expectEqual("the third new herb, name hidden", see(game, NEW_HERB), "no name")
  game.hides = "number"
  expectEqual("the third new herb, number hidden", see(game, NEW_HERB), "none")
  game.hides = nil
  expectEqual("a node without a number", see(game, { name = "New Herb" }), "none")

  -- The numbers are those of the saved places, so they are there after a login, for each character that can gather it.
  game.logout()
  for _, case in ipairs({
    { { HERBALISM }, "New Herb", "none" }, { { MINING }, "none", "New Vein" },
  }) do
    game = login(disk, { skills = case[1] })
    game.pass(6)
    expectEqual("a new herb after a login", see(game, NEW_HERB), case[2])
    expectEqual("a new vein after a login", see(game, NEW_VEIN), case[3])
    game.logout()
  end

  -- A place whose number was hidden helps nobody.
  game = start()
  game.cast(2366, "New Herb")
  game.loot({ 785 }, HIDDEN)
  expectEqual("gathered with a hidden number", see(game, NEW_HERB), "none")
end

-- Only what the professions gather
for _, case in ipairs({
  { { HERBALISM }, "Mageroyal", "none" }, { { MINING }, "none", "Copper Vein" },
  { { SKINNING, HERBALISM }, "Mageroyal", "none" }, { { SKINNING }, "none", "none" }, { {}, "none", "none" },
  { { 2944 }, "Mageroyal", "none" }, { { SKINNING, 2946 }, "none", "Copper Vein" }, -- the lines below the two
}) do
  -- All settings on by the player, so that there is a plate for a character that borrows nothing too
  local game = start({ skills = case[1] },
    { SoftTargetInteract = "3", SoftTargetIconGameObject = "1", SoftTargetInteractRange = "60" })
  local name = "skills " .. table.concat(case[1], ", ")
  game.pick(MAGEROYAL)
  expectEqual(name .. ", a herb", read(game), case[2])
  game.pick(COPPER)
  expectEqual(name .. ", a vein", read(game), case[3])
end

-- A character with only Fishing borrows nothing, and gets no beam, although the settings of the player would allow one.
do
  local game = start({ skills = {} })
  game.pick(MAGEROYAL)
  expectEqual("only Fishing, settings", game.readSettings(), "1 0 10 0")
  expectEqual("only Fishing, writes", #game.writes, 0)
  expectEqual("only Fishing, note", game.ns.getNearBeamState(), "noSkill")
  local disk = world.newDisk({ SoftTargetInteract = "3", SoftTargetIconGameObject = "1" })
  -- A damaged place says that a number is a pool.
  disk.saved = { nearBeam = true, places = { "pool,1624,1,1.0,1.0,Mageroyal" } }
  game = login(disk, { skills = {} })
  game.pass(6)
  game.pick(MAGEROYAL)
  expectEqual("only Fishing, a herb", read(game), "none")
end

-- What the game hides or does not tell
do
  local nameless = { id = 176589, name = "" }
  local numberless = { name = "Black Lotus" }
  for _, case in ipairs({
    { "name", LOTUS, "no name, 4 rays" }, { "number", LOTUS, "none" }, { "name, number", LOTUS, "none" },
    { nil, nameless, "no name, 4 rays" }, { nil, numberless, "none" }, { "name, number", MAILBOX, "none" },
  }) do
    local game = start()
    game.hides = case[1]
    game.pick(case[2])
    game.pass(1)
    expectEqual("hidden: " .. tostring(case[1]), read(game), case[3])
    -- The next one is plain again.
    game.hides = nil
    game.pick(COPPER)
    expectEqual("after hidden: " .. tostring(case[1]), read(game), "Copper Vein")
  end
  local game = start()
  game.zone = HIDDEN
  game.pick(LOTUS)
  expectEqual("a hidden zone", read(game), "none")
  game = start()
  game.hidesPlate = true
  game.pick(LOTUS)
  expectEqual("no plate for addons", read(game), "none")
end

-- Moments without a beam

do
  local game = start()
  game.pick(MAGEROYAL)
  game.startFight()
  expectEqual("a fight", read(game), "none")
  expectOffPlates("a fight", game)
  game.pass(10)
  game.endFight()
  expectEqual("after the fight", read(game), "Mageroyal")

  game.startFight()
  game.pick(COPPER)
  expectEqual("a node that comes in a fight", read(game), "none")
  game.endFight()
  expectEqual("a node that came in a fight, after it", read(game), "Copper Vein")
  game.startFight()
  game.pick(nil)
  game.endFight()
  expectEqual("a node that went in a fight", read(game), "none")

  -- The game tells of a fight a moment before it forbids anything.
  game.fire("PLAYER_REGEN_DISABLED")
  game.pick(COPPER)
  expectEqual("in the first moment of a fight", read(game), "none")
  game.endFight()

  for _, case in ipairs({
    { "a dungeon", { "Dire Maul", "party" }, "none" }, { "a raid", { "Molten Core", "raid" }, "none" },
    { "a battleground", { "Alterac Valley", "pvp" }, "none" }, { "outside", nil, "Copper Vein" },
  }) do
    game.pick(nil)
    game.instance = case[2]
    game.pick(COPPER)
    expectEqual(case[1], read(game), case[3])
  end
  game.zone = ""
  game.pick(MAGEROYAL)
  expectEqual("a place without a name", read(game), "none")
  game.zone = "Orgrimmar"
  game.pick(COPPER)
  expectEqual("a town", read(game), "Copper Vein")
  game.startFight()
  expectEqual("attacked in town", read(game), "none")
  game.endFight()
  expectEqual("in town after a fight", read(game), "Copper Vein")

  game.isDead = true
  game.fire("PLAYER_DEAD")
  expectEqual("dead", read(game), "none")
  game.fire("PLAYER_ALIVE") -- also when the ghost leaves the body
  expectEqual("a ghost", read(game), "none")
  game.isDead = false
  game.fire("PLAYER_UNGHOST")
  expectEqual("alive again", read(game), "Copper Vein")

  game.pick(nil)
  game.isFlying = true
  game.pick(LOTUS)
  expectEqual("on a flight", read(game), "none")
  game.isFlying = false
  game.fire("PLAYER_CONTROL_GAINED")
  game.pass(1)
  expectEqual("landed", read(game), "Black Lotus, 4 rays")

  -- Taking off beside the node, whose plate stays. The game tells of the flight before the event or after it.
  for _, isTold in ipairs({ true, false }) do
    local name = "taking off, told " .. tostring(isTold)
    game.isFlying = isTold
    game.fire("PLAYER_CONTROL_LOST")
    expectEqual(name, read(game), "none")
    game.isFlying = true
    game.pass(1)
    expectEqual(name .. ", on the way", read(game), "none")
    game.isFlying = false
    game.fire("PLAYER_CONTROL_GAINED")
    game.pass(1)
    expectEqual(name .. ", and back", read(game), "Black Lotus, 4 rays")
  end
end

-- The look, at each size of the interface and of the text. On any screen the client counts 768 from top to bottom, and
-- 0.5333 is the UI scale at which a point of a screen of 1440 is one unit.
for _, uiScale in ipairs({ 1, 0.64, 0.5333, 1.15 }) do
  for _, textScale in ipairs({ 1, 2, 0.8571 }) do
    local game = start({ uiScale = uiScale, textScale = textScale })
    for index, node in ipairs({ LOTUS, RICH_VEIN, LOTUS }) do -- on each of the three plates, which differ in height
      game.pick(nil)
      game.pick(node)
      game.pass(1)
      local name = ("UI scale %g, text %g, %s on plate %d"):format(uiScale, textScale, node.name, index)
      expectEqual(name, read(game), node.name .. ", 4 rays")
      local foot = node == LOTUS and FOOT_HERB or FOOT_ORE

      local plate = game.getPlate()
      local x, signY = plate.x, plate.top + 4
      local expected = {}
      local function expect(what, middleX, middleY, width, height)
        table.insert(expected, { what, middleX - width / 2, middleX + width / 2, middleY + height / 2,
          middleY - height / 2 })
      end
      -- From below to above. Rays: the foot of each in the middle of the star, the top outward
      for _, light in ipairs({ { "0 0 0 0.6", 1.8 }, { "1 0.82 0 0.95", 1 }, { "1 1 1 0.95", 0.42 } }) do
        for _, angle in ipairs({ 0, 180, 225, 315 }) do
          local radians = math.rad(angle)
          expect(("ray %d %s"):format(angle, light[1]), x + math.cos(radians) * 23, signY + math.sin(radians) * 23,
            13 * light[2], 46)
        end
      end
      for _, light in ipairs({ { "0 0 0 0.55", 43 }, { "1 0.82 0 0.95", 24 }, { "1 1 1 0.95", 10 } }) do
        expect("column " .. light[1], x, plate.foot + (TOP - foot) / 2, light[2], TOP + foot)
      end
      local textUnit = uiScale -- texts and what is behind them keep to the units of the interface
      local width = #node.name * 12 * textScale * world.LETTER_WIDTH * textUnit
      local height = 18 * textScale * textUnit
      local middle = signY + 30 / 2 + 6 + height / 2 -- 6 above the gold of the sign, and upward from there
      expect("strip 0 0 0 0.68", x, middle, width, height)
      expect("strip HORIZONTAL 0 0.68", x - width / 2 - 9 * textUnit, middle, 18 * textUnit, height)
      expect("strip HORIZONTAL 0.68 0", x + width / 2 + 9 * textUnit, middle, 18 * textUnit, height)
      expect("text", x, middle, width, 12 * textScale * textUnit)
      expect("circle 0 0 0 0.75", x, signY, 33.3, 33.3)
      expect("circle 1 0.82 0", x, signY, 30, 30)
      expect("circle 0.043 0.039 0.031", x, signY, 25.6, 25.6)
      expect("picture", x, signY, 19, 19)

      -- What lies over what: all on the level of the plate, so the layers decide, also with the game's icon.
      local LAYERS = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4 }
      local seen, count = {}, 0
      for _, part in ipairs(game.listSeen()) do
        local object = part.object
        local what
        if object.file == RAY then what = ("ray %.0f %s"):format(math.deg(object.rotation) + 90, object.tint)
        elseif object.file == COLUMN then what = "column " .. object.tint
        elseif object.file == CIRCLE then what = "circle " .. object.tint
        elseif object.atlas then what = "picture"
        elseif object.text then what = "text"
        else what = "strip " .. (object.gradient or object.color) end
        assert(not seen[what], what .. " is there twice")
        part.order = LAYERS[object.layer] * 100 + object.subLevel
        seen[what], count = part, count + 1
        expectEqual(name .. ", " .. what .. ", level", part.level, world.PLATE_LEVEL)
        local icon = LAYERS[world.ICON_LAYER]
        if what:find("^circle") or what == "picture" then
          assert(LAYERS[object.layer] > icon, name .. ", " .. what .. ": the game's icon may lie over our sign")
        elseif what:find("^column") or what:find("^ray") then
          assert(LAYERS[object.layer] < icon, name .. ", " .. what .. ": may lie over the game's icon")
        end
        expectEqual(name .. ", " .. what .. ", brightness", part.alpha, 1) -- although the plate is faint
      end
      local order = 0
      for _, part in ipairs(expected) do
        local what = part[1]
        local actual = assert(seen[what], name .. ": missing: " .. what)
        for side, edge in ipairs({ "left", "right", "top", "bottom" }) do
          assert(math.abs(actual[edge] - part[side + 1]) < 1e-6,
            ("%s, %s: %s is %.3f, expected %.3f"):format(name, what, edge, actual[edge], part[side + 1]))
        end
        assert(actual.order >= order, name .. ", " .. what .. ": lies below what it has to cover")
        order = actual.order
      end
      expectEqual(name .. ", number of parts", count, #expected)
    end
  end
end

do -- The beam takes no mouse, and the text follows the Text Size while it is there.
  local game = start()
  game.pick(MAGEROYAL)
  for _, object in ipairs(game.created) do
    if game.isOnPlate(object) then assert(not object.takesMouse and next(object.scripts) == nil, "takes the mouse") end
  end
  local function getStripHeight()
    for _, part in ipairs(game.listSeen()) do
      if part.object.gradient then return part.top - part.bottom end
    end
  end
  expectEqual("height of the strip", getStripHeight(), 18)
  game.setTextScale(2)
  expectEqual("height of the strip at 200%", getStripHeight(), 36)
  game.pick(nil)
  game.setTextScale(1)
  game.pick(MAGEROYAL)
  expectEqual("height of the strip at 100% again", getStripHeight(), 18)
end

-- Motion

do
  local game = start()
  game.pick(MAGEROYAL)
  expectEqual("an ordinary node comes", readMotion(game), COMES)
  game.pass(0.5)
  expectEqual("and then stands still", readMotion(game), "")
  game.fire("PLAYER_CONTROL_GAINED") -- looks again at the same node
  expectEqual("the same node again", readMotion(game), "")

  game.pick(LOTUS)
  assert(areRaysOpening(game), "the first rays do not open")
  expectEqual("the rays before they open", read(game), "Black Lotus")
  game.pass(0.1)
  expectEqual("the rays a moment before they open", read(game), "Black Lotus")
  game.pass(0.5)
  expectEqual("the rays after they opened", read(game), "Black Lotus, 4 rays")
  expectEqual("nothing moves any more", readMotion(game), "")

  -- The Interact Key changes its mind, for 59 seconds after the rays opened.
  for _ = 1, 10 do
    game.pick(DREAMFOIL)
    expectEqual("no rays", read(game), "Dreamfoil")
    game.pass(2)
    game.pick(RICH_VEIN)
    expectEqual("rays at once", read(game), "Rich Thorium Vein, 4 rays")
    expectEqual("only the beam comes", readMotion(game), COMES)
    game.pass(3)
  end
  game.pick(nil)
  game.pass(8.4)
  game.pick(LOTUS)
  expectEqual("59 seconds after they opened", areRaysOpening(game), false)
  game.pick(nil)
  game.pass(1.1) -- the minute to the second is in tests/gathering_test.lua
  game.pick(LOTUS)
  expectEqual("a minute after they opened", areRaysOpening(game), true)

  -- A fight begins while they open. After it they are there at once, and that starts no minute.
  game.startFight()
  game.pass(600)
  game.endFight()
  expectEqual("after a fight", read(game), "Black Lotus, 4 rays")
  expectEqual("after a fight only the beam comes", readMotion(game), COMES)
  game.pass(1)
  game.pick(HEAVY_VEIN)
  expectEqual("the next one after the fight", areRaysOpening(game), true)

  -- Gone while they open, and then an ordinary one and a rare one
  game.pick(DREAMFOIL)
  expectEqual("an ordinary one while they open", read(game), "Dreamfoil")
  game.pass(1)
  game.pick(LOTUS)
  expectEqual("a rare one after that", read(game), "Black Lotus, 4 rays")
end

-- What stands on the page of the options: the column of a vein at 0.46 of its size with a sign of 20, and a sign of 9
-- with 8 rays, 10 long and 3 wide. Nothing of it moves, and it starts no minute for the rays of a real beam.
do
  local game = start()
  local box = game.globals.CreateFrame("Frame", nil, game.uiParent)
  box:SetSize(630, 150)
  box:SetPoint("TOPLEFT", game.uiParent, "TOPLEFT", 100, -100)
  box:SetFrameLevel(10)
  local function readParts(sample)
    local parts, count = {}, 0
    for _, object in ipairs(game.created) do
      local root = object.parent
      while root and root ~= sample do root = root.parent end
      if root and object.isRegion and object:IsVisible() then
        local what = (object.file or object.atlas):match("[^\\]+$") .. " " .. (object.tint or "")
        if object.rotation then what = what .. (" %.0f"):format(math.deg(object.rotation) + 90) end
        assert(not parts[what], what .. " is there twice")
        local left, right, top, bottom = game.see(object)
        parts[what], count = ("%.2f %.2f %.2f %.2f"):format((left + right) / 2 - 100, 668 - (top + bottom) / 2,
          right - left, top - bottom), count + 1
        assert(object.parent:GetFrameLevel() > box:GetFrameLevel(), what .. " may lie behind the ground of its box")
        assert(not object.parent.takesMouse, what .. " takes the mouse")
      end
    end
    return parts, count
  end
  -- expected: [picture, tint and angle] = its middle from the upper left corner of the box, its width and its height
  local function expectParts(name, sample, expected)
    local parts, count = readParts(sample)
    for what, place in pairs(expected) do
      expectEqual(name .. ", " .. what, parts[what], place)
      count = count - 1
    end
    expectEqual(name .. ", other parts", count, 0)
  end

  local full = game.ns.createFullSample(box)
  full:SetPoint("CENTER", box, "TOPLEFT", 62, -142)
  expectParts("full beam on the page", full, { -- the column from 8.6 to 142
    ["Beam 0 0 0 0.55"] = "62.00 75.30 19.78 133.40", ["Beam 1 0.82 0 0.95"] = "62.00 75.30 11.04 133.40",
    ["Beam 1 1 1 0.95"] = "62.00 75.30 4.60 133.40",
    ["TempPortraitAlphaMask 0 0 0 0.75"] = "62.00 76.00 22.20 22.20",
    ["TempPortraitAlphaMask 1 0.82 0"] = "62.00 76.00 20.00 20.00",
    ["TempPortraitAlphaMask 0.043 0.039 0.031"] = "62.00 76.00 17.07 17.07",
    ["Mobile-Mining "] = "62.00 76.00 12.67 12.67",
  })

  local sample = game.ns.createRaysSample(box)
  sample:SetPoint("CENTER", box, "TOPLEFT", 172, -134)
  local expected = {
    ["TempPortraitAlphaMask 0 0 0 0.75"] = "172.00 134.00 9.98 9.98",
    ["TempPortraitAlphaMask 1 0.82 0"] = "172.00 134.00 9.00 9.00",
    ["TempPortraitAlphaMask 0.043 0.039 0.031"] = "172.00 134.00 7.69 7.69",
    ["Mobile-Herbalism "] = "172.00 134.00 5.73 5.73",
  }
  for _, light in ipairs({ { "0 0 0 0.6", 5.4 }, { "1 0.82 0 0.95", 3 }, { "1 1 1 0.95", 1.26 } }) do
    for angle = 0, 315, 45 do
      local radians = math.rad(angle)
      expected[("BeamRay %s %.0f"):format(light[1], angle)] = ("%.2f %.2f %.2f 10.00"):format(
        172 + math.cos(radians) * 5, 134 - math.sin(radians) * 5, light[2])
    end
  end
  expectParts("rays on the page", sample, expected)

  expectEqual("nothing moves on the page", readMotion(game), "")
  game.pick(LOTUS)
  expectEqual("the rays of a beam after the page", areRaysOpening(game), true)
end

-- The settings. "3 1 20.25 2" is ours: the Interact Key, icons on objects, the range and the arc.

local DEFAULTS, OURS = "1 0 10 0", "3 1 20.25 2"
local INTERACT, ICON = "SoftTargetInteract", "SoftTargetIconGameObject"
local RANGE, ARC = "SoftTargetInteractRange", "SoftTargetInteractArc"

-- The switch is off: nothing is written, one question at the login, and nothing is heard but the login.
do
  local game = login(world.newDisk())
  game.pick(LOTUS)
  game.pass(60)
  game.startFight()
  game.set(INTERACT, "3")
  game.set(ICON, "1")
  game.endFight()
  game.logout()
  expectEqual("switch off, writes", #game.writes, 0)
  expectEqual("switch off, questions", table.concat(game.asked, " "), RANGE)
  expectEqual("switch off, beam", read(game), "none")
  expectOffPlates("switch off", game)
  expectEqual("switch off, saved", game.getSaved().ownInteract, nil)
  for _, frame in ipairs(game.created) do
    local isOfPlaces = frame.events.WORLD_CURSOR_TOOLTIP_UPDATE -- Nodes.lua hears what is gathered all the time
    for event in pairs(isOfPlaces and {} or frame.events) do
      assert(event == "PLAYER_LOGIN" or event == "ADDON_LOADED" or event == "PLAYER_ENTERING_WORLD",
        "heard with the switch off: " .. event)
    end
  end
end

-- What the player had before, as { name, settings, all four, ours beside it }. With a range above ours the addon leaves
-- no mark in it. So after a crash nothing tells our settings from a choice of the player, and they stay.
local OWN = {
  { "defaults", {}, DEFAULTS, OURS },
  { "the Interact Key on", { [INTERACT] = "3" }, "3 0 10 0", OURS },
  { "a range of 60", { [RANGE] = "60.000000" }, "1 0 60 0", "3 1 60 2" },
  { "the Interact Key on and icons on objects", { [INTERACT] = "3", [ICON] = "1" }, "3 1 10 0", OURS },
  { "everything off", { [INTERACT] = "0", [ARC] = "1", [RANGE] = "5" }, "0 0 5 1", OURS },
  { "all as ours", { [INTERACT] = "3", [ICON] = "1", [RANGE] = "45", [ARC] = "2" }, "3 1 45 2", "3 1 45 2" },
}

-- What can happen to a session in which the switch is on: each gets the game and what crashes it. true: afterwards the
-- game has the own values.
local ENDS = {
  { "a logout", function(game) game.logout() end, true },
  { "a logout in a fight", function(game)
    game.startFight()
    game.logout()
  end },
  { "a crash", function(_, crash) crash() end },
  { "a crash that loses the settings too", function(_, crash) crash(true) end, true },
  { "a crash in a fight", function(game, crash)
    game.startFight()
    crash()
  end },
  { "a logout right after the login", nil, nil },
}

for _, own in ipairs(OWN) do
  local ownName, settings, before, ours = unpack(own)
  local hasMark = (tonumber(settings[RANGE]) or 10) < 20.25
  local atFirst = before

  -- On, off, on and off, without an end
  local game = login(world.newDisk(settings))
  game.pass(6)
  for _ = 1, 2 do
    game.ns.switchNearBeam(true)
    expectEqual(ownName .. ", switched on", game.readSettings(), ours)
    game.sendLate()
    game.pass(1)
    expectEqual(ownName .. ", late events", game.readSettings(), ours)
    assert(game.ns.isNearBeamOn(), ownName .. ": late events have turned the switch off")
    game.ns.switchNearBeam(false)
    expectEqual(ownName .. ", switched off", game.readSettings(), before)
    expectEqual(ownName .. ", saved after that", game.getSaved().ownInteract, nil)
    expectEqual(ownName .. ", switch saved after that", game.getSaved().nearBeam, nil)
    game.sendLate()
    expectEqual(ownName .. ", late events while off", game.readSettings(), before)
  end

  for _, ending in ipairs(ENDS) do
    local endName, finish, isBack = unpack(ending)
    -- What the next session is like, and how the switch is turned off in it
    for _, nextName in ipairs({ "off at once", "stays on", "off in a fight", "a login in a fight", "another character",
      "with a gamepad", "off before it is ready", "a crash again" }) do
      local name = ("%s, %s, then %s"):format(ownName, endName, nextName)
      before = atFirst
      local disk = world.newDisk(settings)
      local function crash(losesSettings)
        game.crash(losesSettings)
        -- What a logout has left is noted, so there a crash changes nothing.
        if not hasMark and not losesSettings and disk.saved.ownInteract.isBack then before = ours end
      end
      game = login(disk)
      game.pass(6)
      game.ns.switchNearBeam(true)
      game.logout()
      expectEqual(name .. ", first logout", game.readSettings(), before)

      game = login(disk) -- the switch is on since an earlier logout
      expectEqual(name .. ", right after the login", game.readSettings(), before)
      game.pass(4.8)
      expectEqual(name .. ", before 5 seconds", game.readSettings(), before)
      if finish then
        game.pass(1)
        expectEqual(name .. ", ready", game.readSettings(), ours)
        finish(game, crash)
      else
        game.logout()
      end
      expectEqual(name .. ", blocked", game.blocked, 0)
      if isBack and finish and not endName:find("crash") then
        expectEqual(name .. ", at the end", game.readSettings(), before)
      end

      if nextName == "off at once" then
        game = login(disk)
        game.pass(6)
        game.ns.switchNearBeam(false)
      elseif nextName == "stays on" then
        game = login(disk)
        game.pass(6)
        expectEqual(name .. ", on again", game.readSettings(), ours)
        game.pick(MAGEROYAL)
        expectEqual(name .. ", beam", read(game), "Mageroyal")
        game.logout()
        expectEqual(name .. ", second logout", game.readSettings(), before)
        game = login(disk)
        game.pass(6)
        game.ns.switchNearBeam(false)
      elseif nextName == "off in a fight" then
        game = login(disk)
        game.pass(6)
        game.startFight()
        game.ns.switchNearBeam(false)
        expectEqual(name .. ", blocked in the fight", game.blocked, 0)
        expectEqual(name .. ", waits", game.readSettings(), ours)
        -- And again: the fight does not end before the logout.
        game.logout()
        expectEqual(name .. ", blocked at the logout", game.blocked, 0)
        game = login(disk)
        expectEqual(name .. ", the switch stays off", game.ns.isNearBeamOn(), false)
        game.pass(6)
      elseif nextName == "a login in a fight" then
        game = login(disk, { isInFight = true })
        local left = game.readSettings()
        game.pass(6)
        expectEqual(name .. ", nothing in the fight", game.readSettings(), left)
        game.endFight()
        expectEqual(name .. ", after the fight", game.readSettings(), ours)
        game.ns.switchNearBeam(false)
      elseif nextName == "another character" then
        game = login(disk, { skills = { SKINNING } })
        game.pass(6)
        expectEqual(name .. ", borrows nothing", game.readSettings(), before)
        game.startFight()
        game.endFight()
        game.logout()
        expectEqual(name .. ", its logout", game.readSettings(), before)
        game = login(disk)
        game.pass(6)
        expectEqual(name .. ", back to the first one", game.readSettings(), ours)
        crash() -- so only what the other character has saved is known
        game = login(disk)
        game.pass(6)
        game.ns.switchNearBeam(false)
      elseif nextName == "with a gamepad" then
        game = login(disk, { hasGamepad = true })
        game.pass(6)
        game.ns.switchNearBeam(false)
        game.startFight()
        game.endFight()
        game.logout()
        expectEqual(name .. ", writes with a gamepad", #game.writes, 0)
        game = login(disk)
        game.pass(6)
      elseif nextName == "off before it is ready" then
        game = login(disk)
        game.pass(1)
        game.ns.switchNearBeam(false)
        game.pass(6)
      else
        game = login(disk)
        game.pass(6)
        crash()
        game = login(disk)
        game.pass(6)
        expectEqual(name .. ", on after two crashes", game.readSettings(), ours)
        game.ns.switchNearBeam(false)
      end
      expectEqual(name, game.readSettings(), before)
      expectEqual(name .. ", saved", game.getSaved().ownInteract, nil)
      expectEqual(name .. ", blocked", game.blocked, 0)
      expectOffPlates(name, game)

      -- Nothing is left for later either.
      game.logout()
      game = login(disk)
      game.pass(6)
      expectEqual(name .. ", the time after", game.readSettings(), before)
      expectEqual(name .. ", writes after", #game.writes, 0)
    end
  end
end

-- While the addon is disabled or removed the player changes something, also to what we would set. That is a choice, and
-- nothing of ours may undo it: neither at once nor later. before: how the last session with the addon ended
do
  local function read4(settings)
    return ("%g %g %g %g"):format(settings[INTERACT], settings[ICON], settings[RANGE], settings[ARC])
  end
  local CHANGES = {
    { [INTERACT] = "3" }, { [INTERACT] = "3", [ICON] = "1" }, { [INTERACT] = "3", [ICON] = "1", [ARC] = "2" },
    { [ICON] = "1" }, { [ARC] = "2" }, { [RANGE] = "15" }, { [INTERACT] = "3", [RANGE] = "45" },
    { [INTERACT] = "0", [ICON] = "0", [ARC] = "0", [RANGE] = "10.000000" }, {},
  }
  local LAST = {
    ["a logout"] = function(game) game.logout() end,
    ["a crash that loses the settings"] = function(game) game.crash(true) end,
    ["a character that gathers nothing"] = function(game, disk)
      game.logout()
      game = login(disk, { skills = { SKINNING } })
      game.pass(6)
      game.logout()
    end,
    ["a short login"] = function(game, disk)
      game.logout()
      game = login(disk)
      game.pass(1)
      game.logout()
    end,
  }
  local NEXT = {
    ["off at once"] = function(game) game.ns.switchNearBeam(false) end,
    ["two more sessions"] = function(game, disk, ours)
      expectEqual("on again after a change", game.readSettings(), ours)
      game.logout()
      game = login(disk)
      game.pass(6)
      expectEqual("on once more after a change", game.readSettings(), ours)
      game.ns.switchNearBeam(false)
      return game
    end,
  }
  for _, own in ipairs({ OWN[1], OWN[2], OWN[3] }) do
    for lastName, finish in pairs(LAST) do
      for _, change in ipairs(CHANGES) do
        for nextName, go in pairs(NEXT) do
          for _, character in ipairs({ {}, { skills = { SKINNING } }, { isInFight = true } }) do
            local disk = world.newDisk(own[2])
            local game = login(disk)
            game.pass(6)
            game.ns.switchNearBeam(true)
            game.logout()
            game = login(disk)
            game.pass(6)
            finish(game, disk)
            for name, value in pairs(change) do disk.settings[name] = value end
            local chosen = read4(disk.settings)
            local range = tonumber(disk.settings[RANGE])
            local ours = range < 20.25 and OURS or ("3 1 %g 2"):format(range)

            game = login(disk, character)
            game.pass(6)
            if character.isInFight then
              expectEqual("a change, in a fight", game.readSettings(), chosen)
              game.endFight()
            end
            local name = ("%s, %s, changed to %s, %s"):format(own[1], lastName, chosen, nextName)
            if character.skills then
              expectEqual(name .. ", another character", game.readSettings(), chosen)
              game.logout()
              expectEqual(name .. ", another character, its logout", game.readSettings(), chosen)
              game = login(disk)
              game.pass(6)
            end
            game = go(game, disk, ours) or game
            expectEqual(name, game.readSettings(), chosen)
            expectEqual(name .. ", saved", game.getSaved().ownInteract, nil)
            expectEqual(name .. ", blocked", game.blocked, 0)
          end
        end
      end
    end
  end

  -- One case is lost: such a change, then a session that crashes. Only a logout writes to the disk, so the values from
  -- before the change are all that is known.
  local disk = world.newDisk()
  local game = login(disk)
  game.pass(6)
  game.ns.switchNearBeam(true)
  game.logout()
  disk.settings[INTERACT] = "3"
  game = login(disk)
  game.pass(6)
  game.crash()
  game = login(disk)
  game.pass(6)
  game.ns.switchNearBeam(false)
  expectEqual("a change, and a crash in the next session", game.readSettings(), DEFAULTS)

  -- After a crash or a logout in a fight ours are still there. What the player has changed since then stays, and the
  -- rest goes back.
  for _, way in ipairs({ "crash", "fight" }) do
    for _, case in ipairs({
      { { [INTERACT] = "0" }, "0 0 10 0" }, { { [ARC] = "1" }, "1 0 10 1" },
      { { [INTERACT] = "1", [ICON] = "0" }, "1 0 10 0" }, { {}, DEFAULTS },
    }) do
      disk = world.newDisk()
      game = login(disk)
      game.pass(6)
      game.ns.switchNearBeam(true)
      game.logout()
      game = login(disk)
      game.pass(6)
      if way == "crash" then
        game.crash()
      else
        game.startFight()
        game.logout()
      end
      for name, value in pairs(case[1]) do disk.settings[name] = value end
      game = login(disk)
      game.pass(6)
      expectEqual("changed after a " .. way .. ", on", game.readSettings(), OURS)
      game.ns.switchNearBeam(false)
      expectEqual("changed after a " .. way, game.readSettings(), case[2])
    end
  end
end

-- A crash in the very session in which the switch was turned on: nothing is saved, and only our mark in the range
-- tells.
-- { own settings, what somebody changed after it, what is there after the next login }
for _, case in ipairs({
  { {}, {}, DEFAULTS },
  { { [INTERACT] = "3", [ARC] = "1" }, {}, DEFAULTS }, -- the own values are lost
  { {}, { [ARC] = "1" }, "1 0 10 1" }, -- what is not ours stays
  { {}, { [INTERACT] = "0" }, "0 0 10 0" },
  { { [RANGE] = "60" }, {}, "3 1 60 2" }, -- without the mark nothing is recognized (number 2 of the assumptions)
}) do
  for _, isInFight in ipairs({ false, true }) do
    local disk = world.newDisk(case[1])
    local game = login(disk)
    game.pass(6)
    game.ns.switchNearBeam(true)
    game.crash()
    for name, value in pairs(case[2]) do disk.settings[name] = value end
    game = login(disk, { isInFight = isInFight })
    game.pass(6)
    if isInFight then game.endFight() end
    expectEqual("a crash in the first session", game.readSettings(), case[3])
    expectEqual("a crash in the first session, switch", game.ns.isNearBeamOn(), false)
    expectEqual("a crash in the first session, saved", game.getSaved().ownInteract, nil)
    expectEqual("a crash in the first session, blocked", game.blocked, 0)
    game.ns.switchNearBeam(true)
    game.ns.switchNearBeam(false)
    expectEqual("a crash in the first session, on and off", game.readSettings(), case[3])
  end
end

-- What is saved is damaged: whatever is lost gets the game's default, but only where our value stands.
for _, own in ipairs({ false, "x", 5, {}, { [INTERACT] = "x", [ARC] = {} }, { [INTERACT] = false, [ICON] = "0" } }) do
  for _, isOn in ipairs({ true, false }) do
    local disk = world.newDisk({ [INTERACT] = "3", [ICON] = "1", [RANGE] = "20.250000", [ARC] = "2" })
    disk.saved = { nearBeam = isOn or nil, ownInteract = own }
    local game = login(disk)
    if not isOn then game.pass(1) end
    game.pass(5)
    if isOn then
      expectEqual("damaged, on", game.readSettings(), OURS)
      game.ns.switchNearBeam(false)
    end
    expectEqual("damaged", game.readSettings(), DEFAULTS)
    -- A logout before anything was looked at
    disk = world.newDisk()
    disk.saved = { nearBeam = isOn or nil, ownInteract = own }
    login(disk).logout()
  end
end

-- Somebody else changes a setting while they are ours.
do
  local game = start(nil, { [INTERACT] = "3" })
  game.pick(MAGEROYAL)
  game.set(INTERACT, "1") -- the player, in the game's options
  expectEqual("the Interact Key turned off, switch", game.ns.isNearBeamOn(), false)
  expectEqual("the Interact Key turned off, settings", game.readSettings(), DEFAULTS)
  expectEqual("the Interact Key turned off, beam", read(game), "none")
  expectEqual("the Interact Key turned off, saved", game.getSaved().ownInteract, nil)
  game.ns.switchNearBeam(true)
  game.ns.switchNearBeam(false)
  expectEqual("on and off after that", game.readSettings(), DEFAULTS)

  game = start()
  game.startFight()
  game.set(INTERACT, "0")
  expectEqual("turned off in a fight, switch", game.ns.isNearBeamOn(), false)
  expectEqual("turned off in a fight, blocked", game.blocked, 0)
  game.endFight()
  expectEqual("turned off in a fight, after it", game.readSettings(), "0 0 10 0")

  for _, case in ipairs({
    { ARC, "1", "3 1 20.25 1", "1 0 10 1" }, { ICON, "0", "3 0 20.25 2", DEFAULTS },
    { RANGE, "15", "3 1 15 2", "1 0 15 0" }, { RANGE, "60", "3 1 60 2", "1 0 60 0" },
  }) do
    local disk = world.newDisk()
    game = login(disk)
    game.pass(6)
    game.ns.switchNearBeam(true)
    game.set(case[1], case[2]) -- another addon
    game.sendLate()
    game.startFight()
    game.endFight()
    game.fire("SKILL_LINES_CHANGED")
    local name = case[1] .. " changed to " .. case[2]
    expectEqual(name .. ", it stays", game.readSettings(), case[3])
    expectEqual(name .. ", switch", game.ns.isNearBeamOn(), true)
    game.logout()
    expectEqual(name .. ", at the logout", game.readSettings(), case[4])
    game = login(disk)
    game.pass(6)
    game.ns.switchNearBeam(false)
    expectEqual(name .. ", off", game.readSettings(), case[4])
  end

  -- Between two sessions, with the addon off: the new value is the player's own.
  local disk = world.newDisk()
  game = login(disk)
  game.pass(6)
  game.ns.switchNearBeam(true)
  game.logout()
  disk.settings[ARC], disk.settings[RANGE] = "1", "30"
  game = login(disk)
  game.pass(6)
  expectEqual("changed between two sessions, on", game.readSettings(), "3 1 30 2")
  game.ns.switchNearBeam(false)
  expectEqual("changed between two sessions, off", game.readSettings(), "1 0 30 1")

  -- The game writes its own values a moment after the login, before ours are there.
  game = login(world.newDisk({ [ARC] = "1" }))
  game.ns.switchNearBeam(true)
  game.pass(1)
  game.set(INTERACT, "3")
  game.set(INTERACT, "1")
  game.pass(5)
  expectEqual("written by the game after the login", game.readSettings(), OURS)
  expectEqual("written by the game after the login, switch", game.ns.isNearBeamOn(), true)
end

-- What the page of the options says beside the switch
do
  local disk = world.newDisk()
  local game = login(disk)
  expectEqual("note at first", game.ns.getNearBeamState(), nil)
  game.pass(6)
  game.ns.switchNearBeam(true)
  expectEqual("note while on", game.ns.getNearBeamState(), "on")
  local draws = 0
  function game.ns.drawOptions() draws = draws + 1 end
  game.set(ARC, "1")
  expectEqual("note after another setting changed", game.ns.getNearBeamState(), "on")
  game.set(INTERACT, "1")
  expectEqual("note after the Interact Key was turned off", game.ns.getNearBeamState(), "keyOff")
  expectEqual("the page hears of that", draws, 1)
  game.startFight()
  game.endFight()
  expectEqual("note after a fight", game.ns.getNearBeamState(), "keyOff")
  game.skills = {}
  expectEqual("note without a profession", game.ns.getNearBeamState(), "noSkill")
  game.skills = { MINING }
  expectEqual("note with it again", game.ns.getNearBeamState(), "keyOff")
  game.hasGamepad = true
  expectEqual("note with a gamepad, while off", game.ns.getNearBeamState(), "gamepad")
  game.hasGamepad = false
  expectEqual("note without it again", game.ns.getNearBeamState(), "keyOff")
  game.logout()
  game = login(disk)
  game.pass(6)
  expectEqual("note after a login", game.ns.getNearBeamState(), nil)
  for _, isOn in ipairs({ true, false }) do
    game.ns.switchNearBeam(true)
    game.set(INTERACT, "0")
    expectEqual("note once more", game.ns.getNearBeamState(), "keyOff")
    game.ns.switchNearBeam(isOn)
    expectEqual("note after a click", game.ns.getNearBeamState(), isOn and "on" or nil)
  end
end

do -- Turned on in a fight, the Interact Key is on only after it. Then the page hears of that, and at a login too.
  local disk = world.newDisk()
  local game = login(disk)
  game.pass(6)
  local draws = 0
  function game.ns.drawOptions() draws = draws + 1 end
  game.startFight()
  game.ns.switchNearBeam(true)
  expectEqual("note in the fight", game.ns.getNearBeamState(), nil)
  expectEqual("the page in the fight", draws, 0)
  game.endFight()
  expectEqual("note after that fight", game.ns.getNearBeamState(), "on")
  expectEqual("the page after that fight", draws, 1)
  game.startFight()
  game.endFight()
  expectEqual("the page after another fight", draws, 1)
  game.logout()
  game = login(disk)
  function game.ns.drawOptions() draws = draws + 1 end
  expectEqual("note right after a login", game.ns.getNearBeamState(), nil)
  game.pass(6)
  expectEqual("note a while after a login", game.ns.getNearBeamState(), "on")
  expectEqual("the page after a login", draws, 2)
end

-- "Interface for gamepads": nothing is borrowed, so the Interact Key is not on because of us, and the note does not say
-- so. Turned on before it or with it, and turned off again.
do
  local game = start()
  game.hasGamepad = true
  expectEqual("note with a gamepad", game.ns.getNearBeamState(), "gamepad")
  expectEqual("the switch with a gamepad", game.ns.isNearBeamOn(), true)
  game.skills = {}
  expectEqual("note with a gamepad, without a profession", game.ns.getNearBeamState(), "noSkill")
  game.skills = { MINING }
  game.hasGamepad = false
  expectEqual("note without the gamepad again", game.ns.getNearBeamState(), "on")

  game = login(world.newDisk(), { hasGamepad = true })
  game.pass(6)
  game.ns.switchNearBeam(true)
  expectEqual("note, switched on with a gamepad", game.ns.getNearBeamState(), "gamepad")
  expectEqual("switched on with a gamepad, writes", #game.writes, 0)
end

-- A character that gathers nothing changes the Interact Key for itself. The others have to keep to that.
do
  local disk = world.newDisk()
  local game = login(disk)
  game.pass(6)
  game.ns.switchNearBeam(true)
  game.crash() -- so that there is nothing on the disk yet
  game = login(world.newDisk(), { skills = { SKINNING } })
  game.pass(6)
  game.ns.switchNearBeam(true)
  expectEqual("without a profession", game.readSettings(), DEFAULTS)
  expectEqual("without a profession, writes", #game.writes, 0)

  for _, way in ipairs({ "logout", "crash" }) do
    disk = world.newDisk()
    game = login(disk)
    game.pass(6)
    game.ns.switchNearBeam(true)
    game.logout()
    game = login(disk)
    game.pass(6)
    game[way]()
    game = login(disk, { skills = {} })
    game.pass(6)
    expectEqual("other character after a " .. way, game.readSettings(), DEFAULTS)
    game.set(INTERACT, "3")
    game.set(ARC, "1")
    game.sendLate()
    game.fire("SKILL_LINES_CHANGED")
    expectEqual("other character, its change", game.readSettings(), "3 0 10 1")
    expectEqual("other character, switch", game.ns.isNearBeamOn(), true)
    game.logout()
    game = login(disk)
    game.pass(6)
    expectEqual("first character again", game.readSettings(), OURS)
    game.ns.switchNearBeam(false)
    expectEqual("first character again, off", game.readSettings(), "3 0 10 1")
  end
end

-- What is still heard while the interface closes borrows nothing again.
for _, isInFight in ipairs({ false, true }) do
  local disk = world.newDisk()
  local game = login(disk)
  game.pass(6)
  game.ns.switchNearBeam(true)
  if isInFight then game.startFight() end
  game.fire("PLAYER_LOGOUT")
  local left = game.readSettings()
  expectEqual("at the logout", left, isInFight and "3 0 20.25 0" or DEFAULTS)
  if isInFight then game.endFight() end
  game.fire("SKILL_LINES_CHANGED")
  game.sendLate()
  expectEqual("after the logout", game.readSettings(), left)
  game.logout()
  game = login(disk)
  game.pass(6)
  game.ns.switchNearBeam(false)
  expectEqual("the next login", game.readSettings(), DEFAULTS)
end

-- A profession is learned and forgotten.
do
  local game = start({ skills = { SKINNING } })
  game.pick(MAGEROYAL)
  expectEqual("before learning", game.readSettings(), DEFAULTS)
  game.skills[2] = HERBALISM
  game.fire("SKILL_LINES_CHANGED")
  expectEqual("learned", game.readSettings(), OURS)
  expectEqual("learned, beam", read(game), "Mageroyal")
  game.sendLate()
  expectEqual("learned, late events", game.ns.isNearBeamOn(), true)
  game.skills[2] = nil
  game.fire("SKILL_LINES_CHANGED")
  expectEqual("forgotten", game.readSettings(), DEFAULTS)
  expectEqual("forgotten, beam", read(game), "none")
  expectEqual("forgotten, switch", game.ns.isNearBeamOn(), true)
  game.sendLate()
  expectEqual("forgotten, late events", game.ns.isNearBeamOn(), true)
  game.ns.switchNearBeam(false)
  expectEqual("forgotten, off", game.readSettings(), DEFAULTS)
  expectEqual("forgotten, off, saved", game.getSaved().ownInteract, nil)
end

-- A click in a fight, and the settings follow after it.
do
  local game = login(world.newDisk())
  game.pass(6)
  game.startFight()
  game.ns.switchNearBeam(true)
  game.pass(3)
  expectEqual("switched on in a fight", game.readSettings(), DEFAULTS)
  game.endFight()
  expectEqual("switched on in a fight, after it", game.readSettings(), OURS)
  game.startFight()
  game.ns.switchNearBeam(false)
  game.ns.switchNearBeam(true)
  game.ns.switchNearBeam(false)
  expectEqual("switched off in a fight", game.readSettings(), OURS)
  game.endFight()
  expectEqual("switched off in a fight, after it", game.readSettings(), DEFAULTS)
  expectEqual("blocked", game.blocked, 0)
  -- A fight that began with the switch on and ended with it off is forgotten.
  game.ns.switchNearBeam(true)
  game.pick(MAGEROYAL)
  expectEqual("the beam after all that", read(game), "Mageroyal")
end

-- The game refuses a write, although there is no fight.
for _, refused in ipairs({ INTERACT, ICON, RANGE, ARC }) do
  local disk = world.newDisk()
  local game = login(disk)
  game.pass(6)
  game.refuses = { [refused] = true }
  game.ns.switchNearBeam(true)
  game.ns.switchNearBeam(false)
  expectEqual("refused at the start: " .. refused, game.readSettings(), DEFAULTS)
  expectEqual("refused at the start, saved: " .. refused, game.getSaved().ownInteract, nil)

  for _, isLogout in ipairs({ false, true }) do
    game.refuses = {}
    game.ns.switchNearBeam(true)
    game.refuses = { [refused] = true }
    game.ns.switchNearBeam(false)
    assert(game.readSettings() ~= DEFAULTS and game.getSaved().ownInteract, "refused when it goes back: " .. refused)
    if isLogout then -- the next login tries again
      game.logout()
      game = login(disk)
      game.pass(6)
    else -- the end of the next fight does
      game.refuses = {}
      game.startFight()
      game.endFight()
    end
    expectEqual("refused, at the next chance: " .. refused, game.readSettings(), DEFAULTS)
    expectEqual("refused, at the next chance, saved: " .. refused, game.getSaved().ownInteract, nil)
  end
end

do -- With the interface for gamepads the game sets the four settings itself and picks nodes without us. No beam comes.
  local disk = world.newDisk()
  disk.saved = { nearBeam = true }
  local game = login(disk, { hasGamepad = true })
  game.pass(6)
  for _, node in ipairs({ LOTUS, COPPER }) do
    game.pick(node)
    game.pass(1)
    expectEqual("with a gamepad, " .. node.name, read(game), "none")
    game.pick(nil)
  end
  game.startFight()
  game.pick(LOTUS)
  game.endFight()
  expectEqual("with a gamepad, after a fight", read(game), "none")
  game.logout()
  game = login(disk)
  game.pass(6)
  game.pick(LOTUS)
  game.pass(1)
  expectEqual("without it again", read(game), "Black Lotus, 4 rays")
end

-- The interface for gamepads is turned on and off while the settings are borrowed, also with an own range above ours.
for _, own in ipairs({ OWN[1], OWN[3] }) do
  local disk = world.newDisk(own[2])
  local game = login(disk)
  game.pass(6)
  game.ns.switchNearBeam(true)
  game.logout() -- from here on it is saved that everything was given back, which is not so after the next logout
  game = login(disk)
  game.pass(6)
  local count = #game.writes
  game.hasGamepad = true
  game.fire("CVAR_UPDATE", INTERACT, "1")
  game.startFight()
  game.endFight()
  game.fire("SKILL_LINES_CHANGED")
  expectEqual("gamepad, writes", #game.writes, count)
  expectEqual("gamepad, switch", game.ns.isNearBeamOn(), true)
  game.logout()
  expectEqual("gamepad, writes at the logout", #game.writes, count)
  game = login(disk)
  game.pass(6)
  expectEqual("without it again", game.readSettings(), own[4])
  game.ns.switchNearBeam(false)
  expectEqual("without it again, off", game.readSettings(), own[3])
end

-- A long play of everything that happens, for each of the own values. Whenever the switch is off and nothing waits,
-- they are there. Left out is only the crash in the first session, which loses them.
do
  local seed = 7
  local function pick(count) -- the same numbers on every computer
    seed = (seed * 16807) % 2147483647
    return seed % count + 1
  end
  local nodes = { MAGEROYAL, LOTUS, COPPER, RICH_VEIN, MAILBOX, INNKEEPER, DREAMFOIL }
  for _, own in ipairs(OWN) do
    local name, settings, before = unpack(own)
    local disk = world.newDisk(settings)
    local game = login(disk)
    local isReady, checks = false, 0
    local function enter()
      expectEqual(name .. ", blocked", game.blocked, 0)
      game = login(disk, { skills = ({ { HERBALISM }, { SKINNING, MINING }, { SKINNING } })[pick(3)],
        isInFight = pick(4) == 1, hasGamepad = pick(8) == 1 })
      isReady = false
    end
    local acts = {
      function() game.ns.switchNearBeam(true) end,
      function() game.ns.switchNearBeam(false) end,
      function() if not game.isInFight then game.startFight() end end,
      function() if game.isInFight then game.endFight() end end,
      function() game.pick(nodes[pick(#nodes)]) end,
      function() game.pick(nil) end,
      function() game.sendLate() end,
      function() game.fire("SKILL_LINES_CHANGED") end,
      function()
        game.pass(6)
        isReady = true
      end,
      function()
        game.logout()
        enter()
      end,
      function()
        if disk.saved and disk.saved.ownInteract then
          -- With a range above ours a crash keeps them, see OWN.
          game.crash(pick(2) == 1 or (tonumber(settings[RANGE]) or 10) > 20.25)
          enter()
        end
      end,
    }
    for _ = 1, 2000 do
      acts[pick(#acts)]()
      if isReady and not game.isInFight and not game.hasGamepad then
        if not game.ns.isNearBeamOn() then
          expectEqual(name .. ", long play", game.readSettings(), before)
          expectEqual(name .. ", long play, saved", game.getSaved().ownInteract, nil)
          expectOffPlates(name .. ", long play", game)
          checks = checks + 1
        end
      end
      if game.isInFight then expectEqual(name .. ", long play, beam in a fight", read(game), "none") end
    end
    assert(checks > 100, "the long play has hardly checked anything: " .. checks)
  end
end

-- What the places need of the world acts as recorded.
do
  local game = start()
  local heard = {}
  local frame = game.globals.CreateFrame("Frame")
  frame:RegisterEvent("LOOT_READY")
  frame:RegisterEvent("UNIT_SPELLCAST_SENT")
  frame:SetScript("OnEvent", function(_, event) table.insert(heard, event) end)
  game.cast(2576, "Copper Vein")
  game.loot({ 2770 }, "GameObject-0-6783-1-5-1731-00004D2F6B", false, true)
  expectEqual("loot comes twice", table.concat(heard, " "), "UNIT_SPELLCAST_SENT LOOT_READY LOOT_READY")
  game.instance = { "Dire Maul", "party" }
  expectEqual("no position in an instance", game.globals.UnitPosition("player"), nil)
end

print("near_beam_test: ok")
