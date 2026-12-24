local M = {}

local width = 50
local span = 7
local fetch_span = 11
local grace = 60 * 60
local cache_path = vim.fn.stdpath 'cache' .. '/dashboard-agenda.json'

local entries
local fetched_on
local loading = false
local started = false
local drawn
local timer

local function read_cache()
  local ok, data = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(cache_path), '\n'))
  end)
  if ok and type(data) == 'table' and type(data.fetched) == 'string' and type(data.entries) == 'table' then
    return data
  end
end

local function write_cache()
  pcall(vim.fn.writefile, { vim.json.encode { fetched = fetched_on, entries = entries } }, cache_path)
end

local function parse(date)
  local y, m, d = date:match '(%d+)-(%d+)-(%d+)'
  return os.time { year = tonumber(y), month = tonumber(m), day = tonumber(d), hour = 12 }
end

local function day(offset, from)
  return os.date('%Y-%m-%d', (from or parse(os.date '%Y-%m-%d')) + (offset or 0) * 86400)
end

local function clean_label(label)
  label = vim.trim((label:gsub('┄', ''):gsub('%s+', ' '):gsub(':%s*$', '')))
  return label ~= '' and label or 'All day'
end

local function fetch(files)
  local AgendaType = require 'orgmode.agenda.types.agenda'
  local AgendaFilter = require 'orgmode.agenda.filter'
  local agenda = AgendaType:new {
    files = files,
    span = fetch_span,
    agenda_filter = AgendaFilter:new(),
    start_on_weekday = false,
  }
  local overdue, items = {}, {}
  for _, agenda_day in ipairs(agenda:_get_agenda_days()) do
    for _, item in ipairs(agenda_day.agenda_items) do
      local date = item.headline_date
      if item.index and not item.headline:is_done() then
        local deadline = date:is_deadline()
        local entry = {
          title = item.headline:get_title(),
          hl = item:get_hlgroup() or (date:has_time() and 'AlphaAgendaTime') or nil,
          carry = (deadline and '@org.agenda.deadline') or (date:is_scheduled() and '@org.agenda.scheduled_past') or nil,
        }
        if entry.carry and not item.is_same_day and date:is_before(agenda_day.day, 'day') then
          entry.date = date:format '%Y-%m-%d'
          entry.label = deadline and 'Deadline' or 'Scheduled'
          table.insert(overdue, entry)
        elseif not (deadline and date:is_after(agenda_day.day, 'day')) then
          entry.date = agenda_day.day:format '%Y-%m-%d'
          entry.label = clean_label(item.label)
          if entry.label == 'All day' or (date:has_time() and not deadline) then
            entry.hl = 'AlphaAgendaTime'
          end
          if date:is_none() and date:has_time() and not date.is_date_range_start and not date.is_date_range_end then
            local s = os.date('%H:%M', date.timestamp)
            local e = os.date('%H:%M', date.timestamp_end or (date.timestamp + grace))
            entry.ends = e <= s and '24:00' or e
          end
          table.insert(items, entry)
        end
      end
    end
  end
  local all = vim.list_extend(overdue, items)
  local position = {}
  for i, e in ipairs(all) do
    position[e] = i
  end
  local function rank(e)
    return e.carry == '@org.agenda.deadline' and 1 or 0
  end
  table.sort(all, function(a, b)
    if a.date ~= b.date then return a.date < b.date end
    if rank(a) ~= rank(b) then return rank(a) < rank(b) end
    return position[a] < position[b]
  end)
  return all
end

local function visible()
  local today, last, now = day(0), day(span - 1), os.date '%H:%M'
  return vim.tbl_filter(function(e)
    if e.ends and e.date == today and e.ends <= now then
      return false
    end
    return e.date <= last and (e.date >= today or e.carry ~= nil)
  end, entries)
end

local function fit(s)
  local w = vim.fn.strdisplaywidth(s)
  if w > width then
    return vim.fn.strcharpart(s, 0, vim.fn.strchars(s) - (w - width) - 2) .. '..'
  end
  return s .. string.rep(' ', width - w)
end

local function day_hl(date, is_today)
  local wday = os.date('*t', parse(date)).wday
  local weekend = wday == 1 or wday == 7
  if is_today and weekend then return '@org.agenda.weekend.today' end
  if is_today then return '@org.agenda.today' end
  if weekend then return '@org.agenda.weekend' end
end

local function render(shown)
  local today = day(0)
  local relative = { [day(-1)] = 'Yesterday', [today] = 'Today', [day(1)] = 'Tomorrow' }
  local label_width, day_width = 0, 0
  local days = {}
  for i, e in ipairs(shown) do
    days[i] = relative[e.date] or os.date('%a %d', parse(e.date))
    label_width = math.max(label_width, vim.fn.strdisplaywidth(e.label))
    day_width = math.max(day_width, vim.fn.strdisplaywidth(days[i]))
  end
  local lines, hls = {}, {}
  local prev_day
  for i, e in ipairs(shown) do
    local line_hl = {}
    local line = days[i] ~= prev_day and days[i] or ''
    if line ~= '' then
      table.insert(line_hl, { '@org.agenda.day', 0, #line })
      local extra = day_hl(e.date, e.date == today)
      if extra then
        table.insert(line_hl, { extra, 0, #line })
      end
    end
    prev_day = days[i]
    line = line .. string.rep(' ', day_width + 2 - vim.fn.strdisplaywidth(line))
    local label_start = #line
    line = line .. e.label
    local label_hl = e.carry and e.date < today and e.carry or e.hl
    if label_hl then
      table.insert(line_hl, { label_hl, label_start, #line })
    end
    line = line .. string.rep(' ', day_width + label_width + 4 - vim.fn.strdisplaywidth(line))
    local title_start = #line
    line = fit(line .. e.title)
    table.insert(line_hl, { 'AlphaAgendaTitle', title_start, #(line:gsub('%s+$', '')) })
    table.insert(lines, line)
    table.insert(hls, line_hl)
  end
  return lines, hls
end

local function redraw()
  if vim.bo.filetype == 'alpha' then
    require('alpha').redraw()
  end
end

local function update(files)
  local fetched = fetch(files)
  local today = day(0)
  if fetched_on == today and vim.deep_equal(fetched, entries) then
    return
  end
  entries, fetched_on = fetched, today
  write_cache()
  redraw()
end

function M.refresh()
  if loading then return end
  local files = require('orgmode').files
  loading = true
  files:load(files.load_state == 'loaded')
    :next(function()
      vim.schedule(function() update(files) end)
    end)
    :finally(vim.schedule_wrap(function() loading = false end))
end

local function section(body)
  return {
    { type = 'padding', val = 2 },
    { type = 'text', val = 'Coming up', opts = { hl = 'SpecialComment', position = 'center' } },
    { type = 'padding', val = 1 },
    body,
  }
end

local function covered()
  return fetched_on ~= nil and fetched_on <= day(0) and day(fetch_span - 1, parse(fetched_on)) >= day(span - 1)
end

local function tick()
  if vim.bo.filetype == 'alpha' and entries and not vim.deep_equal({ day(0), visible() }, drawn) then
    redraw()
  end
end

local function start()
  started = true
  local data = read_cache()
  if data then
    entries, fetched_on = data.entries, data.fetched
  end
  require('orgmode.colors.highlights').define_agenda_colors()
  vim.api.nvim_create_autocmd('BufWritePost', {
    group = vim.api.nvim_create_augroup('dashboard_agenda', { clear = true }),
    pattern = '*.org',
    callback = function() M.refresh() end,
  })
  timer = vim.uv.new_timer()
  timer:start((60 - os.date('*t').sec) * 1000, 60000, vim.schedule_wrap(tick))
end

function M.section(w)
  width = w or width
  return {
    type = 'group',
    val = function()
      if not started then
        start()
      end
      vim.schedule(M.refresh)
      if not covered() then
        drawn = nil
        return section { type = 'text', val = { 'Loading..' }, opts = { hl = 'Comment', position = 'center' } }
      end
      local shown = visible()
      drawn = { day(0), shown }
      if #shown == 0 then
        return {}
      end
      local lines, hls = render(shown)
      return section { type = 'text', val = lines, opts = { hl = hls, position = 'center' } }
    end,
    opts = {},
  }
end

return M
