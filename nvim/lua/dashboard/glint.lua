local M = {}

local ns = vim.api.nvim_create_namespace 'dashboard_glint'
local timer

local function stop()
  if timer then
    timer:stop()
    timer:close()
    timer = nil
  end
end

local function char_cols(s)
  local cols = {}
  for pos, ch in s:gmatch '()([%z\1-\127\194-\244][\128-\191]*)' do
    table.insert(cols, { pos - 1, #ch, ch ~= ' ' })
  end
  return cols
end

local function locate(buf, header)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local rows = {}
  for _, h in ipairs(header) do
    if h:find '%S' then
      for i, line in ipairs(lines) do
        local start = line:find(h, 1, true)
        if start then
          table.insert(rows, { row = i - 1, offset = start - 1, cols = char_cols(h) })
          break
        end
      end
    end
  end
  return rows
end

function M.sweep(buf, header, opts)
  opts = opts or {}
  local interval = opts.interval or 16
  local width = opts.width or 4
  stop()
  local t
  local max_cols = 0
  for _, h in ipairs(header) do
    max_cols = math.max(max_cols, vim.fn.strchars(h))
  end
  local own = vim.uv.new_timer()
  timer = own
  own:start(opts.delay or 300, interval, vim.schedule_wrap(function()
    if timer ~= own then
      return
    end
    if not vim.api.nvim_buf_is_valid(buf) or vim.fn.bufwinid(buf) == -1 then
      stop()
      return
    end
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    local rows = locate(buf, header)
    t = (t or -width) + 1
    if t > max_cols + #rows + width then
      stop()
      return
    end
    for r, row in ipairs(rows) do
      local head = t - (r - 1)
      for c = head - width + 1, head do
        local col = row.cols[c]
        if col and col[3] then
          vim.api.nvim_buf_set_extmark(buf, ns, row.row, row.offset + col[1], {
            end_col = row.offset + col[1] + col[2],
            hl_group = 'AlphaGlint',
            priority = 5000,
          })
        end
      end
    end
  end))
end

function M.setup(header)
  vim.api.nvim_create_autocmd('User', {
    group = vim.api.nvim_create_augroup('dashboard_glint', { clear = true }),
    pattern = 'AlphaReady',
    callback = function()
      M.sweep(vim.api.nvim_get_current_buf(), header)
    end,
  })
end

return M
