return {
  'MeanderingProgrammer/render-markdown.nvim',
  dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-tree/nvim-web-devicons' },
  ft = { 'markdown' },
  keys = {
    { '<leader>tm', ':RenderMarkdown buf_toggle<CR>', desc = 'toggle render-markdown' },
  },
  opts = {
    sign = { enabled = false },
    heading = {
      icons = {},
      sign = false,
      width = 'block',
      backgrounds = {},
    },
    code = {
      width = 'block',
      language = false,
      left_pad = 2,
      right_pad = 2,
      border = 'thin',
      inline_pad = 1,
    },
    bullet = {
      icons = { '•', '◦', '▪', '▫' },
    },
    anti_conceal = {
      enabled = false,
    },
  },
  config = function(_, opts)
    require('render-markdown').setup(opts)

    local foxglove = require 'foxglove'
    foxglove.highlight(function(p)
      local heading = { fg = p.cyan1, bold = true }
      local strong = { fg = p.text1, bold = true }
      local groups = {
        ['@markup.heading'] = heading,
        ['@markup.strong'] = strong,
        ['@markup.strong.markdown_inline'] = strong,
        ['@markup.italic'] = { fg = p.text1, italic = true },
        ['@markup.raw.markdown_inline'] = { fg = p.red1, italic = false },
      }
      for level = 1, 6 do
        groups[('@markup.heading.%d.markdown'):format(level)] = heading
      end
      return groups
    end)
  end,
}
