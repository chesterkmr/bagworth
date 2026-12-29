-- Draws the light beam that marks a herb or an ore vein in the world, the full beam: it stands on the plant or vein
-- right by the player, with a ring on the ground, its name below it, and rays if it can give a rare find. Also the same
-- beam and the rays as they stand on the page Gathering of the options, where nothing of them moves, and for the radar
-- its sign and the rays around a place.
-- What gets a beam and when is decided in NearBeam.lua. This file only asks the game for frames and for the time.
--
-- The full beam hangs on a nameplate of the game. Never ask the plate, the beam on it or any part of the beam for an
-- edge, a size or a place, because the game raises an error there (see "Nodes and nameplates" in forever-api.md). So
-- all sizes are written down here, and the width of a text is measured on another one that is nowhere near a plate.
-- Never write a field of the plate, hook it or give it a script either. Nothing here takes the mouse.
--
-- Everything on the plate stands on its own level, with SetUsingParentLevel: the game's icon is one level above it, so
-- it always lies over the beam. What of ours lies over what is therefore a matter of layers, not of levels.

local addonName, ns = ...

local COLUMN_FILE = "Interface\\AddOns\\" .. addonName .. "\\images\\Beam"
local RING_FILE = "Interface\\AddOns\\" .. addonName .. "\\images\\BeamRing"

-- Sizes in units of a screen that is 768 high. The text alone keeps to UI units.
local SCREEN_HEIGHT = 768
local COLUMN_HEIGHT = 150
local RING_WIDTH, RING_HEIGHT = 80, 40 -- of the whole picture. The gold line in it is 68 by 24
local SIGN_ABOVE_FOOT = 57 -- the middle of the game's icon, of our sign in its place, and of the rays
local SIGN_EDGE, SIGN_SIZE, SIGN_DISC, SIGN_PICTURE = 24.4, 22, 18.8, 14 -- each lies in the one before
local TEXT_BELOW_FOOT = 20
local RAY_LENGTH, RAY_WIDTH = 46, 13
local RAY_ANGLES = { 0, 45, 135, 180 } -- in degrees, 0 is right and 90 up, where the column is
local ALL_ANGLES = { 0, 45, 90, 135, 180, 225, 270, 315 }
local STRIP_HEIGHT, STRIP_ALPHA, STRIP_END = 18, 0.68, 18 -- behind the text. The first grows with it

-- The light of a column and of a ray, from below to above. The black below the gold keeps it visible on snow and sky.
local BLACK, WHITE = { r = 0, g = 0, b = 0 }, { r = 1, g = 1, b = 1 }
-- Where no color stands, it is the game's gold.
local COLUMN = {
  { alpha = 0.55, width = 43, color = BLACK },
  { alpha = 0.95, width = 24 },
  { alpha = 0.95, width = 10, color = WHITE },
}
local RAY = { -- widths as parts of that of the ray
  { alpha = 0.6, width = 1.8, color = BLACK },
  { alpha = 0.95, width = 1 },
  { alpha = 0.95, width = 0.42, color = WHITE },
}

local PLACE_RAY = { -- around a place on the radar. White, because gold means there that something is there now
  { alpha = 0.5, width = 1.6, color = BLACK },
  { alpha = 0.95, width = 1, color = WHITE },
}
local PLACE_RAY_LENGTH, PLACE_RAY_WIDTH, PLACE_RAY_START = 24, 10, 12

local PICTURES = { herb = "Mobile-Herbalism", ore = "Mobile-Mining", pool = "Mobile-Fishing" }

-- On the page of the options
local GAME_ICON, GAME_ICON_SIZE = "Cursor_GatherHerbs_32", 24 -- what the game shows over a herb
local SAMPLE_RAY_LENGTH, SAMPLE_RAY_WIDTH, SAMPLE_SIGN_SIZE = 10, 3, 9

local GROW_SECONDS, OPEN_SECONDS, OPEN_DELAY = 0.3, 0.3, 0.15
local OPEN_FROM = 0.3 -- of the size of the rays
local ALMOST_NOTHING = 0.01 -- of its height, from which the column grows
local AT_ONCE = 0.01 -- seconds

local fullBeam -- made when it is needed for the first time
local ruler -- a text that is never seen, for measuring
local openedAt -- when the rays of the beam opened last, nil for not yet since the login

local function createFrame(parent)
  local frame = CreateFrame("Frame", nil, parent)
  frame:SetSize(1, 1) -- only its middle counts
  frame:SetUsingParentLevel(true)
  return frame
end

-- Returns the pictures that lie in each other. lights: COLUMN, RAY or PLACE_RAY
local function createLight(frame, layer, lights)
  local textures = {}
  for index, light in ipairs(lights) do
    local color = light.color or NORMAL_FONT_COLOR
    local texture = frame:CreateTexture(nil, layer, nil, index)
    texture:SetTexture(COLUMN_FILE)
    texture:SetVertexColor(color.r, color.g, color.b, light.alpha)
    textures[index] = texture
  end
  return textures
end

local function addMotion(group, kind, seconds, delay)
  local motion = group:CreateAnimation(kind)
  motion:SetDuration(seconds)
  motion:SetStartDelay(delay or 0)
  motion:SetSmoothing("OUT")
  return motion
end

-- Returns a frame with rays around its middle. count: how many it can show at most. lights: RAY or PLACE_RAY
local function createStar(parent, count, layer, lights)
  local star = createFrame(parent)
  star.rays, star.lights = {}, lights
  for index = 1, count do star.rays[index] = createLight(star, layer, lights) end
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

-- Sets every ray each time, also those that are not needed, because the star may have shown others before.
-- angles: list of degrees, 0 is right and 90 up. length: of a ray. width: of the gold or the white in it
-- start: how far from the middle of the star the rays begin
local function drawStar(star, angles, length, width, start)
  for index, ray in ipairs(star.rays) do
    local angle = angles[index] and math.rad(angles[index])
    for layer, texture in ipairs(ray) do
      texture:SetShown(angle ~= nil)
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

-- Returns a sign with the picture of a kind in its field picture. It stands where the game draws no icon.
local function createSign(parent)
  local sign = createFrame(parent)
  ns.createCircle(sign, "OVERLAY", SIGN_EDGE, sign, 1):SetVertexColor(0, 0, 0, 0.75)
  ns.createCircle(sign, "OVERLAY", SIGN_SIZE, sign, 2)
    :SetVertexColor(NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
  ns.createCircle(sign, "OVERLAY", SIGN_DISC, sign, 3):SetVertexColor(0.043, 0.039, 0.031)
  sign.picture = sign:CreateTexture(nil, "OVERLAY", nil, 4)
  sign.picture:SetSize(SIGN_PICTURE, SIGN_PICTURE)
  sign.picture:SetPoint("CENTER", sign, "CENTER", 0, 0)
  return sign
end

-- Returns a text on a dark strip that fades out at both ends, all of which goes by the size of the frame.
local function createLabel(parent)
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

  label.text = label:CreateFontString(nil, "OVERLAY", "BaggregateFontNormal")
  label.text:SetPoint("CENTER", label, "CENTER", 0, 0)
  return label
end

-- name: nil for no text
local function drawLabel(label, name)
  label.name = name
  label:SetShown(name ~= nil)
  if name then
    label.text:SetText(name)
    label:SetSize(ruler:GetUnboundedStringWidthForText(name) + 2 * STRIP_END, ns.scale(STRIP_HEIGHT))
  end
end

-- Returns the column, with its foot on the middle of the parent.
local function createColumn(parent)
  local column = createFrame(parent)
  for index, texture in ipairs(createLight(column, "ARTWORK", COLUMN)) do
    texture:SetSize(COLUMN[index].width, COLUMN_HEIGHT)
    texture:SetPoint("BOTTOM", column, "BOTTOM", 0, 0)
  end
  column:SetSize(COLUMN[1].width, COLUMN_HEIGHT)
  column:SetPoint("BOTTOM", parent, "CENTER", 0, 0)
  return column
end

-- Returns a frame with the ring, both around the middle of the parent.
local function createGround(parent)
  local ground = createFrame(parent)
  ground:SetPoint("CENTER", parent, "CENTER", 0, 0)
  local ring = ground:CreateTexture(nil, "BORDER")
  ring:SetTexture(RING_FILE)
  ring:SetSize(RING_WIDTH, RING_HEIGHT)
  ring:SetPoint("CENTER", ground, "CENTER", 0, 0)
  return ground
end

local function createFullBeam()
  local beam = createFrame(UIParent)
  beam:Hide()
  beam:SetIgnoreParentAlpha(true) -- the game fades its plates
  beam:SetIgnoreParentScale(true) -- and gives them a scale of their own

  beam.star = createStar(beam, #RAY_ANGLES, "BACKGROUND", RAY)
  beam.star:SetPoint("CENTER", beam, "CENTER", 0, SIGN_ABOVE_FOOT)
  addOpening(beam.star)

  beam.column = createColumn(beam)
  beam.growth = beam.column:CreateAnimationGroup()
  local grow = addMotion(beam.growth, "Scale", GROW_SECONDS)
  grow:SetOrigin("BOTTOM", 0, 0)
  grow:SetScaleFrom(1, ALMOST_NOTHING)
  grow:SetScaleTo(1, 1)

  -- All that fades in while the column grows
  beam.rest = createFrame(beam)
  beam.rest:SetPoint("CENTER", beam, "CENTER", 0, 0)
  beam.ground = createGround(beam.rest)
  beam.sign = createSign(beam.ground)
  beam.sign:SetPoint("CENTER", beam.ground, "CENTER", 0, SIGN_ABOVE_FOOT)
  beam.label = createLabel(beam.rest)
  beam.fade = beam.rest:CreateAnimationGroup()
  local fade = addMotion(beam.fade, "Alpha", GROW_SECONDS)
  fade:SetFromAlpha(0)
  fade:SetToAlpha(1)

  local holder = CreateFrame("Frame", nil, UIParent)
  holder:Hide()
  ruler = holder:CreateFontString(nil, "OVERLAY", "BaggregateFontNormal")
  EventRegistry:RegisterCallback("Baggregate.TextSize", function() drawLabel(beam.label, beam.label.name) end, beam)
  return beam
end

-- Puts the full beam on a node, with its foot on the lower edge of the plate, which is the ground there.
-- plate: the game's nameplate of the node. node: what ns.readNode returned
-- needsSign: whether the game draws no icon over the node. isAfterFight: see ns.mayRaysOpen
function ns.drawFullBeam(plate, node, needsSign, isAfterFight)
  fullBeam = fullBeam or createFullBeam()
  local beam = fullBeam
  local isNew = not beam:IsShown() or beam.plate ~= plate
  beam.plate = plate

  beam:SetParent(plate)
  beam:SetUsingParentLevel(true)
  beam:SetScale(UIParent:GetEffectiveScale())
  beam:ClearAllPoints()
  beam:SetPoint("CENTER", plate, "BOTTOM", 0, 0)
  local factor = UIParent:GetHeight() / SCREEN_HEIGHT
  for _, part in ipairs({ beam.star, beam.column, beam.ground }) do part:SetScale(factor) end

  drawStar(beam.star, node.hasRareFind and RAY_ANGLES or {}, RAY_LENGTH, RAY_WIDTH, 0)
  beam.sign:SetShown(needsSign)
  beam.sign.picture:SetAtlas(PICTURES[node.kind])
  beam.label:SetPoint("TOP", beam.rest, "CENTER", 0, -TEXT_BELOW_FOOT * factor)
  drawLabel(beam.label, node.name)

  beam:Show()
  if isNew then
    beam.growth:Restart()
    beam.fade:Restart()
    if node.hasRareFind then openStar(beam.star, isAfterFight) end
  end
end

-- Takes the full beam away at once, and off the plate, so that nothing of ours stays on what belongs to the game.
function ns.hideFullBeam()
  if not fullBeam or not fullBeam:IsShown() then return end
  fullBeam:Hide()
  fullBeam:ClearAllPoints()
  fullBeam:SetParent(UIParent)
end

-- For the radar. Its parts keep to the level of their parent, as those of the beam do.

-- Returns the sign of the beam, and drawKind, which gives it the picture of a kind.
function ns.createKindSign(parent)
  local sign = createSign(parent)
  return sign, function(kind) sign.picture:SetAtlas(PICTURES[kind]) end
end

-- Returns a frame with eight rays around its middle, below everything on the layer ARTWORK. They never change.
function ns.createPlaceRays(parent)
  local star = createStar(parent, #ALL_ANGLES, "BORDER", PLACE_RAY)
  star:SetPoint("CENTER", parent, "CENTER", 0, 0)
  drawStar(star, ALL_ANGLES, PLACE_RAY_LENGTH, PLACE_RAY_WIDTH, PLACE_RAY_START)
  return star
end

-- For the options. Each returns a frame whose middle counts for its place, and neither ever moves nor changes.

-- Not with createFrame: on the level of the box around it, the ground of that box could lie over the sample.
local function createSample(parent)
  local sample = CreateFrame("Frame", nil, parent)
  sample:SetSize(1, 1)
  return sample
end

-- A full beam over an ordinary herb, with the game's icon. The middle is its foot. factor: its size, 1 for that in the
-- world on a screen that is 768 high
function ns.createFullSample(parent, factor)
  local sample = createSample(parent)
  createColumn(sample):SetScale(factor)
  local ground = createGround(sample)
  ground:SetScale(factor)
  local icon = ground:CreateTexture(nil, "OVERLAY")
  icon:SetAtlas(GAME_ICON)
  icon:SetSize(GAME_ICON_SIZE, GAME_ICON_SIZE)
  icon:SetPoint("CENTER", ground, "CENTER", 0, SIGN_ABOVE_FOOT)
  return sample
end

-- A small sign with rays on all sides
function ns.createRaysSample(parent)
  local sample = createSample(parent)
  local star = createStar(sample, #ALL_ANGLES, "BACKGROUND", RAY)
  star:SetPoint("CENTER", sample, "CENTER", 0, 0)
  drawStar(star, ALL_ANGLES, SAMPLE_RAY_LENGTH, SAMPLE_RAY_WIDTH, 0)
  local sign = createSign(sample)
  sign:SetPoint("CENTER", sample, "CENTER", 0, 0)
  sign:SetScale(SAMPLE_SIGN_SIZE / SIGN_SIZE)
  sign.picture:SetAtlas(PICTURES.herb)
  return sample
end
