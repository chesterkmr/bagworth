-- Draws the light beam that marks a herb or an ore vein in the world, the full beam: it rises from the foot of the
-- plant or vein right by the player, with the sign of its kind in it, the name above that, and rays around the sign if
-- it can give a rare find. For a node that is too hard for the character all of it is gray, with a lock in the sign,
-- and below the name can stand what the skill means for the node. Also a small beam and the rays as they stand on the
-- page Gathering of the options, where nothing of them moves, for the radar its sign and the rays around a place, and
-- for Arrow.lua a second sign that stays at the edge of the screen.
-- What gets a beam and when is decided in NearBeam.lua. This file only asks the game for frames and for the time.
-- The color of the beam, which the player chooses on that page, is read and written only here.
--
-- The full beam hangs on a nameplate of the game. Never ask the plate, the beam on it or any part of the beam for an
-- edge, a size or a place, because the game raises an error there (see "Nodes and nameplates" in forever-api.md). So
-- all sizes are written down here, and the width of a text is measured on another one that is nowhere near a plate.
-- Never write a field of the plate, hook it or give it a script either. Nothing here takes the mouse.
--
-- Everything on the plate stands on its own level, with SetUsingParentLevel, so what lies over what is a matter of
-- layers and not of levels. The game's icon is on the layer ARTWORK at the upper edge of the plate, and our column
-- covered it there (seen on 2026-12-29). So the column stays below that layer, and our sign lies above it and is
-- larger: one sign and not two, whether the game draws its icon or not.

local addonName, ns = ...

local COLUMN_FILE = "Interface\\AddOns\\" .. addonName .. "\\images\\Beam"
local RAY_FILE = "Interface\\AddOns\\" .. addonName .. "\\images\\BeamRay"

-- Sizes in units of a screen that is 768 high. The text alone keeps to UI units.
local SCREEN_HEIGHT = 768
-- How far the column reaches above and below the lower edge of the plate, which hangs over the node: the foot has to
-- be at the ground, and a vein is higher than a herb. Where the column is bright is COLUMN_STRENGTHS in
-- tools/draw_beams.lua, so change them together.
local COLUMN_TOP = 190
local COLUMN_FOOT = { herb = 50, ore = 100 }
local SIGN_ABOVE_PLATE = 4 -- its middle, over that of the game's icon. The rays are around it
-- The parts of a sign, each of which lies in the one before: black edge, gold, dark disc, picture
local BEAM_SIGN, RADAR_SIGN = { 33.3, 30, 25.6, 19 }, { 24.4, 22, 18.8, 14 }
local SIGN_FROM_EDGE = 10 -- how far the second sign stays from the edge of the screen
local TEXT_ABOVE_SIGN = 21 -- from the middle of the sign to the strip, which leaves 6 between the strip and the gold
local RAY_LENGTH, RAY_WIDTH = 46, 13
local RAY_ANGLES = { 0, 180, 225, 315 } -- in degrees, 0 is right and 90 up, where the name is
local ALL_ANGLES = { 0, 45, 90, 135, 180, 225, 270, 315 }
local STRIP_ALPHA, STRIP_END = 0.68, 18 -- behind the text

-- The two lines of text, in UI units at a Text Size of 100%. All of them grow with it.
local ONE_LINE, TWO_LINES = 18, 34 -- the height of the strip
local NAME_BELOW_TOP, SKILL_BELOW_TOP = 9, 25 -- the middle of each, if both are there. The client hangs a text by that
local POINT_SIZE, POINT_GAP = 10, 5 -- the small arrow that stands behind the second line

-- The light of a column and of a ray, from below to above. The black below the gold keeps it visible on snow and sky.
local BLACK, WHITE, GRAY = { r = 0, g = 0, b = 0 }, { r = 1, g = 1, b = 1 }, { r = 0.7, g = 0.7, b = 0.7 }
-- Where no color stands, it is that of the beam. The second form of each is for what is too hard and has no white.
local COLUMN = {
  { alpha = 0.55, width = 43, color = BLACK },
  { alpha = 0.95, width = 24 },
  { alpha = 0.95, width = 10, color = WHITE },
}
local HARD_COLUMN = { { alpha = 0.3, color = BLACK }, { alpha = 0.7 } }
local RAY = { -- widths as parts of that of the ray
  { alpha = 0.6, width = 1.8, color = BLACK },
  { alpha = 0.95, width = 1 },
  { alpha = 0.95, width = 0.42, color = WHITE },
}
local HARD_RAY = { { alpha = 0.3, color = BLACK }, { alpha = 0.85 } }
local NO_LIGHT = {}

local PLACE_RAY = { -- around a place on the radar. White, because gold means there that something is there now
  { alpha = 0.5, width = 1.6, color = BLACK },
  { alpha = 0.95, width = 1, color = WHITE },
}
local PLACE_RAY_LENGTH, PLACE_RAY_WIDTH, PLACE_RAY_START = 24, 10, 12

local PICTURES = { herb = "Mobile-Herbalism", ore = "Mobile-Mining", pool = "Mobile-Fishing" }
local LOCK, LOCK_WIDTH, LOCK_HEIGHT = "communities-icon-lock", 13, 16 -- in the sign of what is too hard
-- The game's small arrows for a height above and below, 16 by 32. The one that points up is the upper half.
local POINT_FILE = "Interface\\Minimap\\Minimap-PositionArrows"

-- On the page of the options
local SAMPLE_COLUMN_SCALE, SAMPLE_BEAM_SIGN_SIZE, SAMPLE_SIGN_ABOVE_FOOT = 0.46, 20, 66
local SAMPLE_RAY_LENGTH, SAMPLE_RAY_WIDTH, SAMPLE_SIGN_SIZE = 10, 3, 9

local GROW_SECONDS, OPEN_SECONDS, OPEN_DELAY = 0.3, 0.3, 0.15
local OPEN_FROM = 0.3 -- of the size of the rays
local ALMOST_NOTHING = 0.01 -- of its height, from which the column grows
local AT_ONCE = 0.01 -- seconds

local fullBeam, edgeSign -- each made when it is needed for the first time
-- The colors that the player can choose from, in the order of the page. What is saved is the key, and nothing for the
-- first one, which is the game's gold. "own" is the color that the player has picked, once there is one.
ns.BEAM_COLORS = {
  { key = "gold", name = "Gold" }, { key = "skyBlue", name = "Sky blue", digits = "4fd0ff" },
  { key = "green", name = "Green", digits = "5cff5c" }, { key = "violet", name = "Violet", digits = "c79bff" },
  { key = "pink", name = "Pink", digits = "ff8ad8" }, { key = "own", name = "Your own color" },
}

local rulers = {} -- [font] = a text that is never seen, for measuring
local openedAt -- when the rays of the beam opened last, nil for not yet since the login

-- digits: six of them, as in "4fd0ff", from the list above or saved
-- Returns red, green and blue, and whether that is close to gray. nil for anything else.
local function readDigits(digits)
  if type(digits) ~= "string" then return end
  local red, green, blue = digits:match("^(%x%x)(%x%x)(%x%x)$")
  if not red then return end
  red, green, blue = tonumber(red, 16) / 255, tonumber(green, 16) / 255, tonumber(blue, 16) / 255
  local _, _, _, isNearGray = ns.fitColor(red, green, blue) -- it is light enough already
  return red, green, blue, isNearGray
end

-- key: of a color in the list. Returns red, green and blue, and whether that is close to gray. nil for the player's own
-- one while there is none, and for a key that is not in the list.
function ns.readBeamColor(key)
  if key == "own" then return readDigits(BaggregateDB.ownBeamColor) end
  if key == "gold" then return NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, false end
  for _, color in ipairs(ns.BEAM_COLORS) do
    if color.key == key then return readDigits(color.digits) end
  end
end

-- Returns the key of the color that counts. Whatever was saved and cannot be read counts as gold.
function ns.getBeamColor()
  return ns.readBeamColor(BaggregateDB.beamColor) and BaggregateDB.beamColor or "gold"
end

-- The color that counts, for paintLight
local function getColor()
  local red, green, blue = ns.readBeamColor(ns.getBeamColor())
  return { r = red, g = green, b = blue }
end

local function createFrame(parent)
  local frame = CreateFrame("Frame", nil, parent)
  frame:SetSize(1, 1) -- only its middle counts
  frame:SetUsingParentLevel(true)
  return frame
end

-- Returns the pictures that lie in each other, still without a color. count: how many
local function createLight(frame, layer, file, count)
  local textures = {}
  for index = 1, count do
    textures[index] = frame:CreateTexture(nil, layer, nil, index)
    textures[index]:SetTexture(file)
  end
  return textures
end

-- textures: from createLight. lights: COLUMN, HARD_COLUMN and the like, for one that stays dark NO_LIGHT
-- color: for the light that has none of its own
local function paintLight(textures, lights, color)
  for index, texture in ipairs(textures) do
    local light = lights[index]
    texture:SetShown(light ~= nil)
    if light then
      local tint = light.color or color
      texture:SetVertexColor(tint.r, tint.g, tint.b, light.alpha)
    end
  end
end

local function addMotion(group, kind, seconds, delay)
  local motion = group:CreateAnimation(kind)
  motion:SetDuration(seconds)
  motion:SetStartDelay(delay or 0)
  motion:SetSmoothing("OUT")
  return motion
end

-- Returns a frame with rays around its middle. count: how many it can show at most
-- lights: RAY or PLACE_RAY, for how many pictures a ray has and how wide each is
local function createStar(parent, count, layer, lights)
  local star = createFrame(parent)
  star.rays, star.lights = {}, lights
  for index = 1, count do star.rays[index] = createLight(star, layer, RAY_FILE, #lights) end
  return star
end

-- Gives a star, in its field opening, the motion with which its rays open.
local function addOpening(star)
  star.opening = star:CreateAnimationGroup()
  star.opening:SetToFinalAlpha(true) -- see openStar
  local grow = addMotion(star.opening, "Scale", OPEN_SECONDS, OPEN_DELAY)
  grow:SetOrigin("CENTER", 0, 0)
  grow:SetScaleFrom(OPEN_FROM, OPEN_FROM)
  grow:SetScaleTo(1, 1)
  local appear = addMotion(star.opening, "Alpha", AT_ONCE, OPEN_DELAY)
  appear:SetEndDelay(OPEN_SECONDS - AT_ONCE) -- it lasts as long as the other one, so that the rays stay
  appear:SetFromAlpha(0)
  appear:SetToAlpha(1)
end

-- Gives the rays their places. They are seen once paintStar has given them a color.
-- angles: list of degrees, 0 is right and 90 up. length: of a ray. width: of the gold or the white in it
-- start: how far from the middle of the star the rays begin
local function drawStar(star, angles, length, width, start)
  star.count = #angles
  for index, ray in ipairs(star.rays) do
    local angle = angles[index] and math.rad(angles[index])
    for layer, texture in ipairs(ray) do
      if angle then
        -- The foot of the picture lies towards the middle of the star, and its top points outward.
        local distance = start + length / 2
        texture:SetSize(width * star.lights[layer].width, length)
        texture:SetPoint("CENTER", star, "CENTER", math.cos(angle) * distance, math.sin(angle) * distance)
        texture:SetRotation(angle - math.pi / 2)
      end
    end
  end
end

-- Sets every ray each time, also those that are not needed, because the star may have shown others before.
-- lights, color: as for paintLight
local function paintStar(star, lights, color)
  for index, ray in ipairs(star.rays) do paintLight(ray, index <= star.count and lights or NO_LIGHT, color) end
end

-- For a beam that comes. Its rays open once, or are there at once. isAfterFight: see ns.mayRaysOpen
local function openStar(star, isAfterFight)
  star.opening:Stop()
  local opens = ns.mayRaysOpen(openedAt, GetTime(), isAfterFight)
  star:SetAlpha(opens and 0 or 1) -- the motion waits a moment, and until then nothing of the rays may be there
  if opens then
    openedAt = GetTime()
    star.opening:Play()
  end
end

-- Returns a sign with the picture of a kind in its field picture and its ring, which is gold at first, in the field
-- ring. sizes: BEAM_SIGN or RADAR_SIGN
local function createSign(parent, sizes)
  local edge, gold, disc, picture = unpack(sizes)
  local sign = createFrame(parent)
  ns.createCircle(sign, "OVERLAY", edge, sign, 1):SetVertexColor(0, 0, 0, 0.75)
  sign.ring = ns.createCircle(sign, "OVERLAY", gold, sign, 2)
  sign.ring:SetVertexColor(NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
  ns.createCircle(sign, "OVERLAY", disc, sign, 3):SetVertexColor(0.043, 0.039, 0.031)
  sign.picture = sign:CreateTexture(nil, "OVERLAY", nil, 4)
  sign.picture:SetSize(picture, picture)
  sign.picture:SetPoint("CENTER", sign, "CENTER", 0, 0)
  return sign
end

-- Returns a text on a dark strip that fades out at both ends, all of which goes by the size of the frame.
local function createLabel(parent, font)
  local label = createFrame(parent)
  local clear, dark = CreateColor(0, 0, 0, 0), CreateColor(0, 0, 0, STRIP_ALPHA)
  local function createEnd(side, from, to)
    local texture = label:CreateTexture(nil, "ARTWORK")
    texture:SetColorTexture(1, 1, 1)
    texture:SetGradient("HORIZONTAL", from, to)
    texture:SetWidth(STRIP_END)
    texture:SetPoint("TOP" .. side, label, "TOP" .. side, 0, 0)
    texture:SetPoint("BOTTOM" .. side, label, "BOTTOM" .. side, 0, 0)
    return texture
  end
  local middle = label:CreateTexture(nil, "ARTWORK")
  middle:SetColorTexture(0, 0, 0, STRIP_ALPHA)
  middle:SetPoint("TOPLEFT", createEnd("LEFT", clear, dark), "TOPRIGHT", 0, 0)
  middle:SetPoint("BOTTOMRIGHT", createEnd("RIGHT", dark, clear), "BOTTOMLEFT", 0, 0)

  label.text = label:CreateFontString(nil, "OVERLAY", font)
  return label
end

local function getWidth(font, words)
  if not rulers[font] then
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:Hide()
    rulers[font] = holder:CreateFontString(nil, "OVERLAY", font)
  end
  return rulers[font]:GetUnboundedStringWidthForText(words)
end

-- Draws what stands in the fields of the label: name, nil for no name, line, nil for no second line, and pointColor,
-- the color of the small arrow behind that, nil for no arrow. Without line it needs nothing of addSkillParts.
local function drawLabel(label)
  local name, line = label.name, label.line
  label:SetShown(name ~= nil or line ~= nil)
  local width = 0
  if name then
    label.text:SetText(name)
    label.text:SetPoint("CENTER", label, line and "TOP" or "CENTER", 0, line and -ns.scale(NAME_BELOW_TOP) or 0)
    width = getWidth("BaggregateFontNormal", name)
  end
  label.text:SetShown(name ~= nil)
  if label.skill then
    label.skill:SetShown(line ~= nil)
    label.point:SetShown(line ~= nil and label.pointColor ~= nil)
  end
  if line then
    local side, y = name and "TOP" or "CENTER", name and -ns.scale(SKILL_BELOW_TOP) or 0
    local lineWidth = getWidth("BaggregateFontHighlight", line)
    local color, room = label.pointColor, 0 -- for the arrow with its gap
    if color then
      room = ns.scale(POINT_GAP + POINT_SIZE)
      label.point:SetVertexColor(color.r, color.g, color.b)
      label.point:SetSize(ns.scale(POINT_SIZE), ns.scale(POINT_SIZE))
      label.point:SetPoint("CENTER", label, side, (lineWidth + ns.scale(POINT_GAP)) / 2, y)
    end
    label.skill:SetText(line)
    label.skill:SetPoint("CENTER", label, side, -room / 2, y) -- the middle of the two together is that of the strip
    width = math.max(width, lineWidth + room)
  end
  label:SetSize(width + 2 * STRIP_END, ns.scale(name and line and TWO_LINES or ONE_LINE))
end

-- For the arrow. Returns such a strip with words that stay the same, and a function that gives it its size: call it
-- first, and at our event Baggregate.TextSize.
function ns.createTextStrip(parent, words)
  local strip = createLabel(parent, "BaggregateFontHighlight")
  strip.text:SetText(words)
  strip.text:SetPoint("CENTER", strip, "CENTER", 0, 0)
  return strip, function()
    strip:SetSize(getWidth("BaggregateFontHighlight", words) + 2 * STRIP_END, ns.scale(ONE_LINE))
  end
end

-- Returns the column, with its light in the field light, which has no color yet. The height of the frame is that of
-- the light.
local function createColumn(parent)
  local column = createFrame(parent)
  column.light = createLight(column, "BORDER", COLUMN_FILE, #COLUMN)
  for index, texture in ipairs(column.light) do
    texture:SetWidth(COLUMN[index].width)
    texture:SetPoint("TOP", column, "TOP", 0, 0)
    texture:SetPoint("BOTTOM", column, "BOTTOM", 0, 0)
  end
  return column
end

local function createFullBeam()
  local beam = createFrame(UIParent)
  beam:Hide()
  beam:SetIgnoreParentAlpha(true) -- the game fades its plates
  beam:SetIgnoreParentScale(true) -- and gives them a scale of their own

  beam.column = createColumn(beam)
  beam.growth = beam.column:CreateAnimationGroup()
  local grow = addMotion(beam.growth, "Scale", GROW_SECONDS)
  grow:SetOrigin("BOTTOM", 0, 0)
  grow:SetScaleFrom(1, ALMOST_NOTHING)
  grow:SetScaleTo(1, 1)

  -- Sign and name, which fade in while the column grows. The middle of the head is that of the sign.
  beam.head = createFrame(beam)
  beam.sign = createSign(beam.head, BEAM_SIGN)
  beam.sign:SetPoint("CENTER", beam.head, "CENTER", 0, 0)
  beam.label = createLabel(beam.head, "BaggregateFontNormal")
  beam.fade = beam.head:CreateAnimationGroup()
  local fade = addMotion(beam.fade, "Alpha", GROW_SECONDS)
  fade:SetFromAlpha(0)
  fade:SetToAlpha(1)

  beam.star = createStar(beam, #RAY_ANGLES, "BACKGROUND", RAY)
  beam.star:SetPoint("CENTER", beam.head, "CENTER", 0, 0)
  addOpening(beam.star)

  EventRegistry:RegisterCallback("Baggregate.TextSize", function() drawLabel(beam.label) end, beam)
  return beam
end

-- What only a beam with a skill line needs. Made at its first one and not with the beam: if something in here raises an
-- error, the beam must be there without it. The fields are set last, so that none of them is there without the others.
local function addSkillParts(beam)
  local lock = beam.sign:CreateTexture(nil, "OVERLAY", nil, 4)
  lock:Hide() -- first of all, in case that the rest goes wrong
  lock:SetAtlas(LOCK)
  lock:SetSize(LOCK_WIDTH, LOCK_HEIGHT)
  lock:SetPoint("CENTER", beam.sign, "CENTER", 0, 0)
  local point = beam.label:CreateTexture(nil, "OVERLAY")
  point:Hide()
  point:SetTexture(POINT_FILE)
  point:SetTexCoord(0, 1, 0, 0.5)
  local skill = beam.label:CreateFontString(nil, "OVERLAY", "BaggregateFontHighlight")
  beam.lock, beam.label.point, beam.label.skill = lock, point, skill
end

-- Gives light, rays and sign the color of the beam, or the gray of what is too hard.
local function paintBeam(beam)
  local isTooHard = beam.isTooHard
  local color = isTooHard and GRAY or getColor()
  paintLight(beam.column.light, isTooHard and HARD_COLUMN or COLUMN, color)
  paintStar(beam.star, isTooHard and HARD_RAY or RAY, color)
  beam.sign.ring:SetVertexColor(color.r, color.g, color.b)
  beam.sign.picture:SetShown(not isTooHard)
  if beam.lock then beam.lock:SetShown(isTooHard) end
end

-- Puts the full beam on a node, with its name and in the color of the beam. What the skill means for it comes after
-- that, with ns.drawSkill: nothing here may need what that one needs.
-- plate: the game's nameplate of the node. node: what ns.readNode returned. isAfterFight: see ns.mayRaysOpen
-- Returns whether the beam has just come to this node.
function ns.drawFullBeam(plate, node, isAfterFight)
  fullBeam = fullBeam or createFullBeam()
  local beam = fullBeam
  local isNew = not beam:IsShown() or beam.plate ~= plate
  beam.plate = plate
  beam.wasTooHard, beam.isTooHard = beam.isTooHard, false

  beam:SetParent(plate)
  beam:SetUsingParentLevel(true)
  beam:SetScale(UIParent:GetEffectiveScale())
  beam:ClearAllPoints()
  beam:SetPoint("CENTER", plate, "BOTTOM", 0, 0)
  local factor = UIParent:GetHeight() / SCREEN_HEIGHT
  for _, part in ipairs({ beam.star, beam.column, beam.sign }) do part:SetScale(factor) end
  beam.column:SetHeight(COLUMN_TOP + COLUMN_FOOT[node.kind])
  beam.column:SetPoint("BOTTOM", beam, "CENTER", 0, -COLUMN_FOOT[node.kind])
  beam.head:SetPoint("CENTER", plate, "TOP", 0, SIGN_ABOVE_PLATE * factor)

  drawStar(beam.star, node.hasRareFind and RAY_ANGLES or {}, RAY_LENGTH, RAY_WIDTH, 0)
  beam.sign.picture:SetAtlas(PICTURES[node.kind])
  beam.label:SetPoint("BOTTOM", beam.head, "CENTER", 0, TEXT_ABOVE_SIGN * factor) -- so a larger text grows upward
  beam.label.name, beam.label.line, beam.label.pointColor = node.name, nil, nil
  drawLabel(beam.label)
  paintBeam(beam)

  beam:Show()
  if isNew then
    beam.growth:Restart()
    beam.fade:Restart()
    if node.hasRareFind then openStar(beam.star, isAfterFight) end
  end
  return isNew
end

-- Adds what the skill of the character means for the node, right after ns.drawFullBeam. If this raises an error, call
-- that one again: it takes everything of this away.
-- line, isTooHard, pointColor: what ns.judgeSkill returned
function ns.drawSkill(line, isTooHard, pointColor)
  local beam = fullBeam
  if not beam.lock then addSkillParts(beam) end
  beam.isTooHard = isTooHard
  beam.label.line, beam.label.pointColor = line, pointColor
  drawLabel(beam.label)
  paintBeam(beam)
  if beam.wasTooHard and not isTooHard then beam.growth:Restart() end -- the missing point has come
end

-- Draws a second sign exactly over that of the beam. The game holds it on the screen, so it stays at the edge while
-- the node is beside the screen. If the game does not do that, the sign of the beam is still there.
-- Only for a beam that is there, so never in a fight: the game would refuse what the new frame needs, and both of these
-- calls come only once, while it hangs on nothing of the game.
-- kind: that of the node
function ns.drawEdgeSign(kind)
  if not edgeSign then
    local frame = createFrame(UIParent)
    frame:Hide()
    frame:SetSize(BEAM_SIGN[1], BEAM_SIGN[1]) -- the game holds the frame, and not what hangs on it
    frame:SetIgnoreParentAlpha(true)
    frame:SetIgnoreParentScale(true)
    frame:SetClampedToScreen(true)
    frame:SetClampRectInsets(-SIGN_FROM_EDGE, SIGN_FROM_EDGE, SIGN_FROM_EDGE, -SIGN_FROM_EDGE)
    frame.sign = createSign(frame, BEAM_SIGN)
    frame.sign:SetPoint("CENTER", frame, "CENTER", 0, 0)
    edgeSign = frame
  end
  local plate, color = fullBeam.plate, getColor()
  edgeSign.sign.picture:SetAtlas(PICTURES[kind])
  edgeSign.sign.ring:SetVertexColor(color.r, color.g, color.b)
  edgeSign:SetParent(plate)
  edgeSign:SetUsingParentLevel(true)
  edgeSign:SetScale(UIParent:GetEffectiveScale() * UIParent:GetHeight() / SCREEN_HEIGHT)
  edgeSign:ClearAllPoints()
  edgeSign:SetPoint("CENTER", plate, "TOP", 0, SIGN_ABOVE_PLATE)
  edgeSign:Show()
end

-- Takes it away and off the plate.
function ns.hideEdgeSign()
  if not edgeSign or not edgeSign:IsShown() then return end
  edgeSign:Hide()
  edgeSign:ClearAllPoints()
  edgeSign:SetParent(UIParent)
end

-- Takes the full beam away at once, and off the plate, so that nothing of ours stays on what belongs to the game. The
-- sign at the edge goes with it.
function ns.hideFullBeam()
  if not fullBeam or not fullBeam:IsShown() then return end
  fullBeam:Hide()
  fullBeam:ClearAllPoints()
  fullBeam.head:ClearAllPoints()
  fullBeam:SetParent(UIParent)
  ns.hideEdgeSign()
end

-- Chooses the color of the beam. What is there has it at once: beam, sign at the edge and arrow. For the page of the
-- options call ns.drawOptions.
-- key: of a color in the list, or nil for gold, and to forget the player's own color
-- red, green, blue: only for "own", the color that the player has picked. A dark one is made lighter.
function ns.setBeamColor(key, red, green, blue)
  if red then
    red, green, blue = ns.fitColor(red, green, blue)
    BaggregateDB.ownBeamColor = ("%02x%02x%02x"):format(red * 255 + 0.5, green * 255 + 0.5, blue * 255 + 0.5)
  elseif not key then
    BaggregateDB.ownBeamColor = nil
  end
  BaggregateDB.beamColor = key ~= "gold" and key or nil
  if fullBeam then paintBeam(fullBeam) end
  if edgeSign then
    local color = getColor()
    edgeSign.sign.ring:SetVertexColor(color.r, color.g, color.b)
  end
  ns.paintArrow()
end

-- Returns a function that brings back what is chosen and what the player's own color is now.
function ns.noteBeamColor()
  local key, digits = BaggregateDB.beamColor, BaggregateDB.ownBeamColor
  return function()
    BaggregateDB.ownBeamColor = digits
    ns.setBeamColor(key or "gold")
  end
end

-- For the radar. Its parts keep to the level of their parent, as those of the beam do.

-- Returns a sign like that of the beam, and drawKind, which gives it the picture of a kind.
function ns.createKindSign(parent)
  local sign = createSign(parent, RADAR_SIGN)
  return sign, function(kind) sign.picture:SetAtlas(PICTURES[kind]) end
end

-- Returns a frame with eight rays around its middle, below everything on the layer ARTWORK. They never change.
function ns.createPlaceRays(parent)
  local star = createStar(parent, #ALL_ANGLES, "BORDER", PLACE_RAY)
  star:SetPoint("CENTER", parent, "CENTER", 0, 0)
  drawStar(star, ALL_ANGLES, PLACE_RAY_LENGTH, PLACE_RAY_WIDTH, PLACE_RAY_START)
  paintStar(star, PLACE_RAY, WHITE)
  return star
end

-- For the options. Each returns a frame whose middle counts for its place, and a function that gives it the color of
-- the beam: it has none before that. Neither ever moves.

-- Not with createFrame: on the level of the box around it, the ground of that box could lie over the sample.
local function createSample(parent)
  local sample = CreateFrame("Frame", nil, parent)
  sample:SetSize(1, 1)
  return sample
end

-- A small full beam over an ordinary vein, without a name. The middle is its foot.
function ns.createFullSample(parent)
  local sample = createSample(parent)
  local column = createColumn(sample)
  column:SetScale(SAMPLE_COLUMN_SCALE)
  column:SetHeight(COLUMN_TOP + COLUMN_FOOT.ore)
  column:SetPoint("BOTTOM", sample, "CENTER", 0, 0)
  local sign, scale = createSign(sample, BEAM_SIGN), SAMPLE_BEAM_SIGN_SIZE / BEAM_SIGN[2]
  sign:SetScale(scale)
  sign:SetPoint("CENTER", sample, "CENTER", 0, SAMPLE_SIGN_ABOVE_FOOT / scale)
  sign.picture:SetAtlas(PICTURES.ore)
  return sample, function()
    local color = getColor()
    paintLight(column.light, COLUMN, color)
    sign.ring:SetVertexColor(color.r, color.g, color.b)
  end
end

-- A small sign with rays on all sides
function ns.createRaysSample(parent)
  local sample = createSample(parent)
  local star = createStar(sample, #ALL_ANGLES, "BACKGROUND", RAY)
  star:SetPoint("CENTER", sample, "CENTER", 0, 0)
  drawStar(star, ALL_ANGLES, SAMPLE_RAY_LENGTH, SAMPLE_RAY_WIDTH, 0)
  local sign = createSign(sample, RADAR_SIGN)
  sign:SetPoint("CENTER", sample, "CENTER", 0, 0)
  sign:SetScale(SAMPLE_SIGN_SIZE / RADAR_SIGN[2])
  sign.picture:SetAtlas(PICTURES.herb)
  return sample, function()
    local color = getColor()
    paintStar(star, RAY, color)
    sign.ring:SetVertexColor(color.r, color.g, color.b)
  end
end
