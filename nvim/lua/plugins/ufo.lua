return {
  'kevinhwang91/nvim-ufo',
  dependencies = { 'kevinhwang91/promise-async' },
  event = 'VeryLazy',
  config = function()
    require('ufo').setup {
      provider_selector = function()
        if vim.t.diffview_view_initialized then
          return ''
        end
        return { 'treesitter', 'indent' }
      end,
    }

    vim.cmd ':set fillchars+=foldclose:_'

    vim.keymap.set('n', 'zR', require('ufo').openAllFolds)
    vim.keymap.set('n', 'zM', require('ufo').closeAllFolds)

    require('foxglove').highlight(function(c)
      return { FoldColumn = { fg = c.text2 } }
    end)
  end,
}
