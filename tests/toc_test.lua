-- Run from the repo root: luajit tests/toc_test.lua
-- Fails if a file listed in Baggregate.toc is missing or does not compile,
-- or if a root .lua file is not listed there (the game would silently never load it).

local failures = {}
local listedFiles = {}

for line in io.lines("Baggregate.toc") do
  local fileName = line:match("^%s*([^#%s].-)%s*$")
  if fileName then
    listedFiles[fileName] = true
    local chunk, loadError = loadfile(fileName)
    if not chunk then
      table.insert(failures, loadError)
    end
  end
end

local rootFiles = assert(io.popen("ls *.lua"))
for fileName in rootFiles:lines() do
  if not listedFiles[fileName] then
    table.insert(failures, fileName .. ": not listed in Baggregate.toc")
  end
end
rootFiles:close()

if #failures > 0 then
  io.stderr:write(table.concat(failures, "\n"), "\n")
  os.exit(1)
end

print("toc_test: ok")
