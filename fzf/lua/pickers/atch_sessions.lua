local sh = require("utils.sh")

local function ago(secs)
  secs = math.max(0, secs)
  local d, h, m = math.floor(secs / 86400), math.floor(secs % 86400 / 3600), math.floor(secs % 3600 / 60)
  if d > 0 then return d .. "d " .. h .. "h ago" end
  if h > 0 then return h .. "h " .. m .. "m ago" end
  if m > 0 then return m .. "m ago" end
  return secs .. "s ago"
end

local function parse_line(line)
  local name, rest = line:match("^(%S+)%s+(.+)$")
  if not name then return nil end
  if not rest:match("^since ") then return nil end
  local tag = rest:match("%[(%a+)%]%s*$")
  if tag == "stale" then return nil end
  local status = tag == "attached" and "Attached" or "Detached"
  return { name = name, status = status }
end

return {
  format = "json",
  input = function()
    local dir = os.getenv("HOME") .. "/.cache/atch/"
    local now = os.time()
    local rows = {}
    for _, line in ipairs(sh.lines("atch list 2>/dev/null")) do
      local r = parse_line(line)
      if r then
        local base = sh.shquote(dir .. r.name)
        r.title = sh.trim(sh.run("cat " .. base .. ".title 2>/dev/null"))
        r.mtime = tonumber(sh.trim(sh.run("stat -c %Y " .. base .. ".log 2>/dev/null || stat -c %Y " .. base .. " 2>/dev/null"))) or 0
        r.age = ago(now - r.mtime)
        rows[#rows + 1] = r
      end
    end
    table.sort(rows, function(a, b)
      local x, y = a.status == "Attached", b.status == "Attached"
      if x ~= y then return y end
      return a.mtime > b.mtime
    end)
    return rows
  end,
  fields = {
    { expr = function(r) return r.age end, color = "blue" },
    {
      expr = function(r) return r.status end,
      colors = {
        { color = "green", values = { "Attached" } },
        { color = "yellow" },
      },
    },
    { expr = function(r) return r.name end, color = "cyan" },
    { expr = function(r) return r.title end, color = "white" },
  },
  output = function(r) return r.name end,
  eval = {
    ["ctrl-o"] = [[atch {}]],
    ["ctrl-r"] = [[atch {}]],
  },
  options = {
    bind = {
      [[ctrl-x:execute(n=$(printf '%s' {1} | jq -r '.name // empty'); [ -n "$n" ] && [ "$n" != "$(atch current 2>/dev/null)" ] && atch attach "$n" < /dev/tty > /dev/tty)+reload({reload})]],
    },
  },
}
