return {
  'nvim-orgmode/orgmode',
  event = 'VeryLazy',
  ft = { 'org' },
  config = function()
    require('foxglove').highlight(function(palette)
      return {
        ['@org.agenda.day'] = { fg = palette.subtext0 },
        ['@org.agenda.weekend'] = { fg = palette.subtext0 },
        ['@org.agenda.today'] = { fg = palette.text0, bold = true },
        ['@org.agenda.weekend.today'] = { fg = palette.text0, bold = true },
      }
    end)

    require('orgmode').setup {
      org_agenda_files = '~/org/**/*.org',
      org_default_notes_file = '~/org/inbox.org',
      org_agenda_span = 14,
      org_log_done = 'note',
      org_todo_keywords = { 'TODO', 'NEXT', '|', 'DONE' },
      org_capture_templates = {
        t = { description = 'Task', template = '* TODO %?\n  %u' },
      },
    }

    vim.lsp.enable 'org'

    vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter' }, {
      group = vim.api.nvim_create_augroup('orgmode-checktime', { clear = true }),
      pattern = '*.org',
      command = 'checktime',
    })
  end,
}
