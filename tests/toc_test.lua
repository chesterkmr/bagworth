-- Run from the repo root: luajit tests/toc_test.lua
-- Fails if a file listed in Baggregate.toc is missing, or is a .lua file that does not compile,
-- or if a root .lua or .xml file is not listed there (the game would silently never load it).
-- Fails too if a picture is missing in images/ or nobody names it, and if the zip would have tools/ or lack images/.

local failures = {}
local listedFiles = {}

for line in io.lines("Baggregate.toc") do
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

local rootFiles = assert(io.popen("ls *.lua *.xml"))
for fileName in rootFiles:lines() do
  if not listedFiles[fileName] then
    table.insert(failures, fileName .. ": not listed in Baggregate.toc")
  end
end
rootFiles:close()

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
