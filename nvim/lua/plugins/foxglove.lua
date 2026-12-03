local xdg_config = os.getenv 'XDG_CONFIG_HOME' or (os.getenv 'HOME' .. '/.config')

return {
  'benward2301/foxglove.nvim',
  lazy = false,
  priority = 1000,
  mini = true,
  dependencies = {
    { 'nvim-tree/nvim-web-devicons', opts = {} }
  },
  config = function()
    local foxglove = require 'foxglove'

    foxglove.highlight('PmenuMatch', function(p)
      return { fg = p.match }
    end)
    foxglove.highlight('QuickScopePrimary', function(p)
      return { sp = p.match, underline = true }
    end)
    foxglove.highlight('QuickScopeSecondary', function(p)
      return { sp = p.match, underdouble = true }
    end)

    foxglove.setup {
      post_palette = function(p)
        local match = p.yellow0
        local splash = p.orange1
        if (p.name == 'carbonfox') then
          match = '#ffb784'
          splash = match
        elseif (p.name == 'carbon-light') then
          match = '#eb6200'
          splash = match
        end
        p.match = match
        p.splash = splash
      end,
      maps = {
        move_down = { '<Tab>', '<C-j>', '<C-n>' },
        move_up = { '<S-Tab>', '<C-k>', '<C-p>' }
      },
    }

    local ok, err = pcall(vim.cmd.colorscheme, 'foxglove')
    if not ok then
      vim.notify(tostring(err), vim.log.levels.ERROR)
    end

    vim.api.nvim_create_autocmd('User', {
      pattern = 'FoxgloveThemeChanged',
      callback = function(ev)
        local name = ev.data.theme.palette
        local palette_changed = not ev.data.previous or ev.data.previous.palette ~= name
        if palette_changed then
          require('artifacts').write(name, require('foxglove').palette())
        end
        vim.system({ xdg_config .. '/foxglove/apply.sh' }, { detach = true })
      end,
    })
  end,
}
