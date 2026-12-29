-- Draws the light beam that marks a herb or an ore vein in the world, the full beam: it rises from the foot of the
-- plant or vein right by the player, with the sign of its kind in it, the name above that, and rays around the sign if
-- it can give a rare find. Also a small beam and the rays as they stand on the page Gathering of the options, where
-- nothing of them moves, and for the radar its sign and the rays around a place.
-- What gets a beam and when is decided in NearBeam.lua. This file only asks the game for frames and for the time.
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
local TEXT_ABOVE_SIGN = 21 -- from the middle of the sign to the strip, which leaves 6 between the strip and the gold
local RAY_LENGTH, RAY_WIDTH = 46, 13
local RAY_ANGLES = { 0, 180, 225, 315 } -- in degrees, 0 is right and 90 up, where the name is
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
local SAMPLE_COLUMN_SCALE, SAMPLE_BEAM_SIGN_SIZE, SAMPLE_SIGN_ABOVE_FOOT = 0.46, 20, 66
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
local function createLight(frame, layer, file, lights)
  local textures = {}
  for index, light in ipairs(lights) do
    local color = light.color or NORMAL_FONT_COLOR
    local texture = frame:CreateTexture(nil, layer, nil, index)
    texture:SetTexture(file)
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
  for index = 1, count do star.rays[index] = createLight(star, layer, RAY_FILE, lights) end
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

-- Returns a sign with the picture of a kind in its field picture. sizes: BEAM_SIGN or RADAR_SIGN
local function createSign(parent, sizes)
  local edge, gold, disc, picture = unpack(sizes)
  local sign = createFrame(parent)
  ns.createCircle(sign, "OVERLAY", edge, sign, 1):SetVertexColor(0, 0, 0, 0.75)
  ns.createCircle(sign, "OVERLAY", gold, sign, 2)
    :SetVertexColor(NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
  ns.createCircle(sign, "OVERLAY", disc, sign, 3):SetVertexColor(0.043, 0.039, 0.031)
  sign.picture = sign:CreateTexture(nil, "OVERLAY", nil, 4)
  sign.picture:SetSize(picture, picture)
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

-- words: nil for no text
local function drawLabel(label, words)
  label.words = words
  label:SetShown(words ~= nil)
  if words then
    label.text:SetText(words)
    label:SetSize(ruler:GetUnboundedStringWidthForText(words) + 2 * STRIP_END, ns.scale(STRIP_HEIGHT))
  end
end

-- Returns the column. The height of the frame is that of the light.
local function createColumn(parent)
  local column = createFrame(parent)
  for index, texture in ipairs(createLight(column, "BORDER", COLUMN_FILE, COLUMN)) do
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
  beam.label = createLabel(beam.head)
  beam.fade = beam.head:CreateAnimationGroup()
  local fade = addMotion(beam.fade, "Alpha", GROW_SECONDS)
  fade:SetFromAlpha(0)
  fade:SetToAlpha(1)

  beam.star = createStar(beam, #RAY_ANGLES, "BACKGROUND", RAY)
  beam.star:SetPoint("CENTER", beam.head, "CENTER", 0, 0)
  addOpening(beam.star)

  local holder = CreateFrame("Frame", nil, UIParent)
  holder:Hide()
  ruler = holder:CreateFontString(nil, "OVERLAY", "BaggregateFontNormal")
  EventRegistry:RegisterCallback("Baggregate.TextSize", function() drawLabel(beam.label, beam.label.words) end, beam)
  return beam
end

-- Puts the full beam on a node.
-- plate: the game's nameplate of the node. node: what ns.readNode returned. isAfterFight: see ns.mayRaysOpen
function ns.drawFullBeam(plate, node, isAfterFight)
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
  for _, part in ipairs({ beam.star, beam.column, beam.sign }) do part:SetScale(factor) end
  beam.column:SetHeight(COLUMN_TOP + COLUMN_FOOT[node.kind])
  beam.column:SetPoint("BOTTOM", beam, "CENTER", 0, -COLUMN_FOOT[node.kind])
  beam.head:SetPoint("CENTER", plate, "TOP", 0, SIGN_ABOVE_PLATE * factor)

  drawStar(beam.star, node.hasRareFind and RAY_ANGLES or {}, RAY_LENGTH, RAY_WIDTH, 0)
  beam.sign.picture:SetAtlas(PICTURES[node.kind])
  beam.label:SetPoint("BOTTOM", beam.head, "CENTER", 0, TEXT_ABOVE_SIGN * factor) -- so a larger text grows upward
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
  fullBeam.head:ClearAllPoints()
  fullBeam:SetParent(UIParent)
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
  return star
end

-- For the options. Each returns a frame whose middle counts for its place, and neither ever moves nor changes.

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
  return sample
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
  return sample
end
