-- Basic options
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.hlsearch = true
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4

-- Disable arrow keys in normal and insert modes
for _, key in ipairs({ '<Up>', '<Down>', '<Left>', '<Right>' }) do
  vim.keymap.set({ 'n', 'i' }, key, '<Nop>')
end

-- Plugins (vim-plug)
local Plug = vim.fn['plug#']

vim.call('plug#begin')

Plug('preservim/nerdtree')
Plug('vim-airline/vim-airline')
Plug('vim-airline/vim-airline-themes')
Plug('junegunn/fzf', { ['do'] = function() vim.fn['fzf#install']() end })
Plug('junegunn/fzf.vim')
Plug('tpope/vim-fugitive')
Plug('airblade/vim-gitgutter')
Plug('Yggdroot/indentLine')
Plug('ryanoasis/vim-devicons')
-- Completion menu (stable v1 branch) and ready-made snippets
Plug('saghen/blink.cmp', { ['tag'] = 'v1.*' })
Plug('rafamadriz/friendly-snippets')

vim.call('plug#end')

-- Keymaps
vim.keymap.set('n', '<C-f>', ':NERDTreeToggle<CR>')
vim.keymap.set('n', '<C-g>', ':Files<CR>')
vim.keymap.set('n', '<C-t>', ':botright split +terminal<CR>')
vim.keymap.set('n', '<C-m>', function()
  vim.wo.conceallevel = vim.wo.conceallevel == 0 and 2 or 0
end)

vim.keymap.set('t', '<Esc>', [[<C-\><C-n><C-w>k]])

-- Terminal: enter insert mode automatically
local term_group = vim.api.nvim_create_augroup('UserTerminal', { clear = true })

vim.api.nvim_create_autocmd('TermOpen', {
  group = term_group,
  callback = function()
    vim.cmd('startinsert')
  end,
})

vim.api.nvim_create_autocmd('BufEnter', {
  group = term_group,
  callback = function()
    if vim.bo.buftype == 'terminal' then
      vim.cmd('startinsert')
    end
  end,
})

-- Plugin settings
vim.g.airline_powerline_fonts = 1
vim.g.webdevicons_enable = 1
vim.g.webdevicons_enable_airline_statusline = 1
vim.g.indentLine_color_gui = '#1d4ed8'
vim.g.indentLine_color_term = 26
vim.g.fzf_colors = {
  ['fg']      = { 'fg', 'Normal' },
  ['bg']      = { 'bg', 'Normal' },
  ['hl']      = { 'fg', 'Conditional' },
  ['fg+']     = { 'fg', 'CursorLine', 'CursorColumn', 'Normal' },
  ['bg+']     = { 'bg', 'CursorLine', 'CursorColumn' },
  ['hl+']     = { 'fg', 'Statement' },
  ['info']    = { 'fg', 'PreProc' },
  ['border']  = { 'fg', 'VertSplit' },
  ['prompt']  = { 'fg', 'Conditional' },
  ['pointer'] = { 'fg', 'Exception' },
  ['marker']  = { 'fg', 'Keyword' },
  ['spinner'] = { 'fg', 'Label' },
  ['header']  = { 'fg', 'Comment' },
}

-- Theme: deep_blue_void
vim.opt.termguicolors = true
vim.cmd('syntax enable')
vim.opt.background = 'dark'

vim.cmd('hi clear')
if vim.fn.exists('syntax_on') == 1 then
  vim.cmd('syntax reset')
end
vim.g.colors_name = 'deep_blue_void'

local bg = '#0b192c'

-- group = { ctermfg, ctermbg, guifg, guibg, styles }
local highlights = {
  Normal       = { 'Cyan', 17, '#7dd3fc', bg },
  NonText      = { 'DarkCyan', 17, '#1e3a8a', bg },
  SpecialKey   = { 'DarkCyan', 17, '#1e3a8a', bg },
  EndOfBuffer  = { 'DarkBlue', 17, '#10243e', bg },
  LineNr       = { 'DarkCyan', 17, '#4b79a1', bg },
  CursorLine   = { 'NONE', 18, 'NONE', '#112847' },
  CursorLineNr = { 'Cyan', 18, '#00f5d4', '#112847', { bold = true } },
  SignColumn   = { 'Cyan', 17, '#38bdf8', bg },
  FoldColumn   = { 'DarkCyan', 17, '#4b79a1', bg },
  VertSplit    = { 'DarkCyan', 17, '#1d4ed8', bg },
  WinSeparator = { 'DarkCyan', 17, '#1d4ed8', bg },

  StatusLine   = { 'White', 26, '#e0f2fe', '#1d4ed8', { bold = true } },
  StatusLineNC = { 'Cyan', 18, '#bae6fd', '#1e3a8a' },
  WildMenu     = { 'White', 33, '#ffffff', '#2563eb', { bold = true } },

  Visual     = { 'NONE', 25, 'NONE', '#1d4ed8' },
  Search     = { 'Black', 'Cyan', '#081322', '#00f5d4', { bold = true } },
  IncSearch  = { 'Black', 'Cyan', '#081322', '#38bdf8', { bold = true } },
  MatchParen = { 'Cyan', 18, '#00f5d4', '#153259', { bold = true, underline = true } },
  Pmenu      = { 'Cyan', 17, '#bae6fd', '#0e213b' },
  PmenuSel   = { 'Black', 'Cyan', '#081322', '#38bdf8', { bold = true } },

  Statement  = { 'Magenta', 17, '#c084fc', bg, { bold = true } },
  Keyword    = { 'Magenta', 17, '#a855f7', bg, { bold = true } },
  Function   = { 'Cyan', 17, '#00f5d4', bg, { bold = true } },
  Identifier = { 'LightCyan', 17, '#38bdf8', bg },
  String     = { 'LightCyan', 17, '#67e8f9', bg },
  Constant   = { 'LightBlue', 17, '#93c5fd', bg },
  Type       = { 'Cyan', 17, '#22d3ee', bg },
  Special    = { 'LightBlue', 17, '#818cf8', bg },
  Comment    = { 'DarkCyan', 17, '#5c85ad', bg, { italic = true } },
  Underlined = { 'Cyan', 17, '#38bdf8', bg, { underline = true } },

  Todo       = { 'Black', 135, '#081322', '#c084fc', { bold = true } },
  WarningMsg = { 'Yellow', 17, '#fbbf24', bg, { bold = true } },
  Error      = { 'White', 1, '#ffffff', '#7f1d1d', { bold = true } },
  ErrorMsg   = { 'Red', 17, '#f87171', bg, { bold = true } },

  Directory               = { 'Blue', 17, '#38bdf8', bg, { bold = true } },
  NERDTreeDir             = { 'Blue', 17, '#38bdf8', bg, { bold = true } },
  NERDTreeDirSlash        = { 'DarkBlue', 17, '#1d4ed8', bg },
  NERDTreeOpenDirSymbol   = { 'Blue', 17, '#60a5fa', bg },
  NERDTreeClosedDirSymbol = { 'Blue', 17, '#60a5fa', bg },
  NERDTreeFile            = { 'LightCyan', 17, '#bae6fd', bg },
  NERDTreeExecFile        = { 'LightCyan', 17, '#00f5d4', bg },
  GitGutterAdd            = { 'Cyan', 17, '#00f5d4', bg, { bold = true } },
  GitGutterChange         = { 'LightBlue', 17, '#38bdf8', bg, { bold = true } },
  GitGutterDelete         = { 'Magenta', 17, '#c084fc', bg, { bold = true } },
  IndentGuidesOdd         = { 'DarkCyan', 17, '#1e3a8a', bg },
  IndentGuidesEven        = { 'DarkCyan', 17, '#2b547e', bg },
}

for group, c in pairs(highlights) do
  local opts = { ctermfg = c[1], ctermbg = c[2], fg = c[3], bg = c[4] }
  vim.api.nvim_set_hl(0, group, vim.tbl_extend('force', opts, c[5] or {}))
end

-- Blue airline statusline
vim.g.airline_theme = 'cool'

local function force_blue_airline()
  local name = 'airline#themes#cool#palette'
  if vim.fn.exists('g:' .. name) == 0 then
    return
  end

  local blue_main = { '#e0f2fe', '#1d4ed8', 195, 26 }
  local blue_mid  = { '#bae6fd', '#1e3a8a', 153, 18 }
  local blue_dark = { '#7dd3fc', '#172554', 117, 17 }

  -- vim.g returns a copy, so write it back after editing
  local palette = vim.g[name]

  for _, mode in ipairs({ 'normal', 'insert', 'visual', 'replace', 'commandline', 'inactive', 'terminal' }) do
    local section = palette[mode]
    if section then
      section.airline_a = blue_main
      section.airline_b = blue_mid
      section.airline_c = blue_dark
      section.airline_x = blue_dark
      section.airline_y = blue_mid
      section.airline_z = blue_main
    end
  end

  vim.g[name] = palette
  vim.fn['airline#update_statusline']()
end

vim.api.nvim_create_autocmd('User', {
  group = vim.api.nvim_create_augroup('UserAirline', { clear = true }),
  pattern = 'AirlineAfterInit',
  callback = force_blue_airline,
})

-- Autocompletion (blink.cmp)
-- pcall keeps Neovim usable before :PlugInstall has been run
local has_blink, blink = pcall(require, 'blink.cmp')
if has_blink then
  blink.setup({
    keymap = {
      preset = 'enter', -- Enter accepts, Ctrl+Space opens, Ctrl+n / Ctrl+p select
      ['<Tab>'] = { 'select_next', 'snippet_forward', 'fallback' },
      ['<S-Tab>'] = { 'select_prev', 'snippet_backward', 'fallback' },
      -- keep arrow keys disabled inside the menu too
      ['<Up>'] = { 'fallback' },
      ['<Down>'] = { 'fallback' },
    },
    completion = {
      documentation = { auto_show = true, auto_show_delay_ms = 200 },
      accept = { auto_brackets = { enabled = true } },
    },
    signature = { enabled = true }, -- show function parameters while typing
    sources = { default = { 'lsp', 'path', 'snippets', 'buffer' } },
  })
end

-- C / C++ language server (clangd)
vim.lsp.config('clangd', {
  cmd = {
    'clangd',
    '--background-index',        -- index the whole project
    '--clang-tidy',              -- extra code checks
    '--completion-style=detailed',
    '--header-insertion=iwyu',   -- add missing #include automatically
  },
  filetypes = { 'c', 'cpp', 'objc', 'objcpp' },
  root_markers = { 'compile_commands.json', 'compile_flags.txt', '.clangd', '.git' },
})
vim.lsp.enable('clangd')

-- Errors and warnings shown next to the code
vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
})

-- Go to definition (K = docs, grn = rename, grr = references are built in)
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('UserLsp', { clear = true }),
  callback = function(args)
    vim.keymap.set('n', 'gd', vim.lsp.buf.definition, { buffer = args.buf })
  end,
})
