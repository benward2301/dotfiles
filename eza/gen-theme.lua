
local out_dir = arg[1] or "."
local home = os.getenv("HOME")

local ok, icon_colors = pcall(dofile, home .. "/.local/share/foxglove/devicons.lua")
if not ok or type(icon_colors) ~= "table" then
  icon_colors = {}
end

local function find_data_file(subdir, name)
  local rel = subdir .. "/" .. name
  local candidates = {
    vim.fn.stdpath("data") .. "/lazy/nvim-web-devicons/lua/nvim-web-devicons/" .. rel,
  }
  for _, p in ipairs(vim.fn.glob(
    vim.fn.stdpath("data") .. "/site/pack/*/*/nvim-web-devicons/lua/nvim-web-devicons/" .. rel,
    false, true
  )) do
    candidates[#candidates + 1] = p
  end
  for _, p in ipairs(candidates) do
    if vim.fn.filereadable(p) == 1 then
      return p
    end
  end
  error("could not locate nvim-web-devicons data file: " .. rel)
end

local function load_table(subdir, name)
  return dofile(find_data_file(subdir, name))
end

local function sorted_keys(t)
  local keys = {}
  for k in pairs(t) do
    keys[#keys + 1] = k
  end
  table.sort(keys)
  return keys
end

local function title_case(name)
  return (name:gsub("%a", string.upper, 1))
end

local function entry(key, color)
  return string.format('  "%s": { icon: { style: { foreground: "%s" } } }', key, color)
end

local function ascii_key(key)
  return not key:find("[\128-\255]")
end

local function resolve(color)
  return icon_colors[color:lower()] or color
end

local by_extension = load_table("default", "icons_by_file_extension.lua")
local by_filename = load_table("default", "icons_by_filename.lua")

local lines = { "extensions:" }
local seen_ext = {}
for _, ext in ipairs(sorted_keys(by_extension)) do
  local color = by_extension[ext].color
  local folded = ext:lower()
  if color and ascii_key(folded) and not folded:find("%.") and not seen_ext[folded] then
    seen_ext[folded] = true
    lines[#lines + 1] = entry(folded, resolve(color))
  end
end

lines[#lines + 1] = "filenames:"
local seen_name = {}
local function emit_name(key, color)
  if color and ascii_key(key) and not seen_name[key] then
    seen_name[key] = true
    lines[#lines + 1] = entry(key, resolve(color))
  end
end
for _, name in ipairs(sorted_keys(by_filename)) do
  local color = by_filename[name].color
  emit_name(name, color)
  if name:match("^%a") then
    emit_name(title_case(name), color)
  end
end

local path = out_dir .. "/theme.yml"
local f = assert(io.open(path, "w"))
f:write(table.concat(lines, "\n") .. "\n")
f:close()
