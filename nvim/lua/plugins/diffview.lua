return {
  'dlyongemallo/diffview-plus.nvim',
  event = 'VeryLazy',
  cmd = {
    'DiffviewOpen',
    'DiffviewFileHistory',
    'DiffviewClose',
    'DiffviewToggleFiles',
    'DiffviewFocusFiles',
    'DiffviewRefresh',
  },
  config = function()
    local actions = require 'diffview.actions'
    local is_panel_focused = function()
      return not not string.match(vim.fn.expand '%', '^diffview.*Panel$')
    end
    local diffview_common_keymap = {
      {
        'n',
        'q',
        function()
          if #vim.api.nvim_list_tabpages() > 1 then
            vim.cmd 'tabclose'
          else
            vim.cmd 'qall'
          end
        end,
        { desc = 'Close Diffview' },
      },
      {
        'n',
        's',
      },
      {
        'n',
        'S',
      },
      {
        'n',
        '\\',
        function(...)
          if is_panel_focused() then
            vim.api.nvim_input '<C-w>W'
          else
            actions.focus_files(...)
          end
        end,
        { desc = 'Bring focus to the file panel' },
      },
      {
        'n',
        '<leader>e',
        function(...)
          actions.toggle_files(...)
          if is_panel_focused() then
            vim.cmd 'wincmd p'
          end
        end,
        { desc = 'Toggle the file panel' },
      },
      {
        'n',
        'C',
        function()
          vim.api.nvim_input 'zc'
        end,
      },
      {
        'n',
        '<C-j>',
        function()
          if is_panel_focused() then
            vim.api.nvim_input '<C-w>W'
          end
          vim.schedule(function()
            vim.api.nvim_input ']c'
          end)
        end,
      },
      {
        'n',
        '<C-k>',
        function()
          if is_panel_focused() then
            vim.api.nvim_input '<C-w>W'
          end
          vim.schedule(function()
            vim.api.nvim_input '[c'
          end)
        end,
      },
    }

    require('diffview').setup {
      file_panel = {
        win_config = {
          position = 'left',
          width = 35,
        },
      },
      view = {
        default = { layout = 'diff1_inline' },
        inline = { fold_unchanged = true, deletion_highlight = 'full_width' },
        cycle_layouts = {
          default = { 'diff1_inline', 'diff2_horizontal' },
        },
      },
      keymaps = {
        view = diffview_common_keymap,
        file_panel = vim.list_extend({
          { 'n', 'l', actions.focus_entry, { desc = 'Open the diff and focus it (toggle folder on directories)' } },
        }, diffview_common_keymap),
        file_history_panel = diffview_common_keymap,
      },
      hooks = {
        diff_buf_win_enter = function(_, winid)
          vim.api.nvim_win_call(winid, function()
            if vim.wo.diff then
              vim.opt_local.winhighlight:append { DiffDelete = 'DiffviewDiffDeleteFiller' }
            end
          end)
        end,
        view_opened = function()
          if vim.g.diffview_replace_tab then
            vim.g.diffview_replace_tab = nil
            local tabs = vim.api.nvim_list_tabpages()
            if #tabs > 1 then
              vim.api.nvim_set_current_tabpage(tabs[1])
              vim.cmd 'tabclose'
            end
          end
        end,
      },
    }

    vim.keymap.set('n', '<leader>d', ':DiffviewOpen<CR>')

    require('foxglove').highlight(function(p)
      return {
        DiffviewDiffDelete = { bg = p.red4 },
        DiffviewDiffDeleteFiller = { bg = p.red4, fg = p.base4 },
        DiffviewDiffChange = { bg = p.green4 },
        DiffviewDiffTextInline = { bg = p.green3 },
      }
    end)
    vim.opt.fillchars:append { diff = '╱' }
  end,
}
