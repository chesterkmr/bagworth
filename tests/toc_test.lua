-- Run from the repo root: luajit tests/toc_test.lua
-- Fails if a file listed in Baggregate.toc is missing, or is a .lua file that does not compile,
-- or if a root .lua or .xml file is not listed there (the game would silently never load it). Bindings.xml alone must
-- not be listed, because the game loads it by its name, and the function that it calls has to exist.
-- Fails too if the TOC does not name GatherMate2 as an optional dependency, if a picture is missing in images/ or
-- nobody names it, and if the zip would have tools/, or lack images/ or a file that the game loads.

local failures = {}
local listedFiles = {}
local loadsAfter -- the addons that the game loads before ours, if they are there

for line in io.lines("Baggregate.toc") do
  loadsAfter = loadsAfter or line:match("^## OptionalDeps: (.-)%s*$")
  local fileName = line:match("^%s*([^#%s].-)%s*$")
  if fileName then
    listedFiles[fileName] = true
    local file, loadError
    if fileName:find("%.xml$") then
      file, loadError = io.open(fileName)
    else
      file, loadError = loadfile(fileName)
    end
    if not file then
      table.insert(failures, loadError)
    end
  end
end

if loadsAfter ~= "GatherMate2" then
  table.insert(failures, "Baggregate.toc: does not name GatherMate2 as the one optional dependency")
end

local BINDINGS = "Bindings.xml"
local hasBindings = false
local rootFiles = assert(io.popen("ls *.lua *.xml"))
for fileName in rootFiles:lines() do
  if fileName == BINDINGS then
    hasBindings = true
  elseif not listedFiles[fileName] then
    table.insert(failures, fileName .. ": not listed in Baggregate.toc")
  end
end
rootFiles:close()
if listedFiles[BINDINGS] then
  table.insert(failures, BINDINGS .. ": listed in Baggregate.toc, but the game loads it by itself")
end

-- What a key runs, such as "BaggregateToggleRadar()": a Lua file has to make that global function, and the two texts
-- beside the key.
local code = {} -- of all Lua files
for fileName in pairs(listedFiles) do
  local file = fileName:find("%.lua$") and io.open(fileName)
  if file then
    table.insert(code, "\n" .. file:read("*a"):gsub("\r", ""))
    file:close()
  end
end
code = table.concat(code)
local function expectGlobal(name)
  if not code:find("\n" .. name .. " = ", 1, true) and not code:find("\nfunction " .. name .. "(", 1, true) then
    table.insert(failures, BINDINGS .. ": no Lua file makes " .. name)
  end
end
local bindings = hasBindings and dofile("tests/own_frames.lua").readBindings() or {}
if not bindings[1] then table.insert(failures, BINDINGS .. ": missing, or without a key") end
for _, binding in ipairs(bindings) do
  local called = binding.code:match("^([%w_]+)%(%)$")
  if called then
    expectGlobal(called)
  else
    table.insert(failures, BINDINGS .. ": runs something else than one function: " .. binding.code)
  end
  expectGlobal(binding.category)
  expectGlobal("BINDING_NAME_" .. binding.name)
end

-- The file names of the pictures that are needed, each with the file that names it: a Lua file, with a path such as
-- "...\\images\\Beam", or the script that draws them, which counts for those that no Lua file names yet.
local neededImages = {}
for name in pairs(dofile("tools/draw_beams.lua")) do
  neededImages[name .. ".tga"] = "tools/draw_beams.lua"
end
for fileName in pairs(listedFiles) do
  local file = fileName:find("%.lua$") and io.open(fileName)
  if file then
    for name in file:read("*a"):gmatch("images\\+([%w_]+)") do
      neededImages[name .. ".tga"] = fileName
    end
    file:close()
  end
end

-- What runs in every frame. There are two, one for the radar and one for the arrow to the beam, and each runs only
-- while its own thing is there: tests/radar_test.lua and tests/arrow_test.lua. Whoever adds a third writes it down in
-- the skill wow-addon-coding, under "Events".
local MAY_UPDATE = { ["Radar.lua"] = 1, ["Arrow.lua"] = 1 }
for fileName in pairs(listedFiles) do
  local file = fileName:find("%.lua$") and io.open(fileName)
  if file then
    local _, count = file:read("*a"):gsub('Script%("OnUpdate"', "")
    if count ~= (MAY_UPDATE[fileName] or 0) then
      table.insert(failures, ("%s: has %d scripts for every frame, not %d"):format(fileName, count,
        MAY_UPDATE[fileName] or 0))
    end
    file:close()
  end
end

local images = {}
local imageFiles = assert(io.popen("ls images"))
for fileName in imageFiles:lines() do
  images[fileName] = true
  if not neededImages[fileName] then
    table.insert(failures, "images/" .. fileName .. ": no file names it")
  end
end
imageFiles:close()
for imageName, fileName in pairs(neededImages) do
  if not images[imageName] then
    table.insert(failures, "images/" .. imageName .. ": missing, but named in " .. fileName)
  end
end

local isToolsLeftOut = false
for line in io.lines(".pkgmeta") do
  local entry = line:match("^%s*%-%s*(%S+)")
  if entry == "tools" then
    isToolsLeftOut = true
  elseif entry and entry:find("^images") then
    table.insert(failures, ".pkgmeta: leaves out images, so the zip would have no pictures")
  elseif entry and (listedFiles[entry] or entry == BINDINGS or entry:find("%*")) then
    table.insert(failures, ".pkgmeta: leaves out " .. entry .. ", which the game loads")
  end
end
if not isToolsLeftOut then
  table.insert(failures, ".pkgmeta: does not leave out tools")
end

if #failures > 0 then
  io.stderr:write(table.concat(failures, "\n"), "\n")
  os.exit(1)
end

print("toc_test: ok")
