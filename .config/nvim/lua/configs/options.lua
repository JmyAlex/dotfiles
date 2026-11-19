local opt = vim.opt
local g = vim.g

g.mapleader = " "
g.maplocalleader = ' '

-- No remote plugins are used; the python3 provider check alone costs ~75ms when opening a .py file
g.loaded_python3_provider = 0
g.loaded_node_provider = 0
g.loaded_perl_provider = 0
g.loaded_ruby_provider = 0

-- global statusline
opt.laststatus = 3
opt.showmode = false
opt.cmdheight = 0

opt.title = true
opt.clipboard = "unnamedplus"

-- mason-installed tools, after system ones (e.g. Homebrew llvm's native clangd)
vim.env.PATH = vim.env.PATH .. ":" .. vim.fn.stdpath("data") .. "/mason/bin"
opt.cul = true -- cursor line

-- Enable break indent
opt.breakindent = true

-- Indenting
opt.expandtab = true
opt.smartindent = true
opt.shiftwidth = 4
opt.tabstop = 4
opt.softtabstop = 4

opt.fillchars = { eob = " " }
opt.listchars = { tab = '⟶ ', eol='¬', extends='❯', precedes='❮', trail='␣' }
opt.showbreak = '↪'

-- Case insensitive searching UNLESS /C or capital in search
opt.ignorecase = true
opt.smartcase = true

opt.shiftround = true

opt.mouse = "a"

-- Set completeopt to have a better completion experience
opt.completeopt = 'menuone,noselect'

-- Numbers
opt.number = true
-- opt.numberwidth = 2

-- disable nvim intro
opt.shortmess:append "sI"

opt.signcolumn = "yes"

opt.splitbelow = true
opt.splitright = true

opt.termguicolors = true

opt.swapfile = false

-- Save undo history
opt.undofile = true
opt.undolevels = 3000

-- Decrease update time
opt.updatetime = 250
opt.timeout = true
opt.timeoutlen = 300

-- Preview substitutions live, as you type!
vim.opt.inccommand = 'split'

-- Minimal number of screen lines to keep above and below the cursor.
vim.opt.scrolloff = 4

opt.smoothscroll = true

-- if performing an operation that would fail due to unsaved changes in the buffer (like `:q`),
-- instead raise a dialog asking if you wish to save the current file(s)
-- See `:help 'confirm'`
opt.confirm = true
