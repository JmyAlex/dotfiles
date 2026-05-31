-- autocmds
local autocmd = vim.api.nvim_create_autocmd
local api = vim.api

-- Disable statusline in dashboard
autocmd("FileType", {
  pattern = "alpha",
  callback = function()
    vim.opt.laststatus = 0
  end,
})

autocmd("BufUnload", {
  buffer = 0,
  callback = function()
    vim.opt.laststatus = 3
  end,
})

-- Resize splits when the window is resized
autocmd("VimResized", {
    pattern = "*",
    command = "wincmd =",
})

-- Only shown when not in insert mode so I don't go insane.
local trailingGrp = api.nvim_create_augroup("trailing", { clear = true })
autocmd(
  { "InsertLeave" },
  { pattern = "*", command = "set listchars+=trail:␣", group = trailingGrp }
)
autocmd(
  { "InsertEnter" },
  { pattern = "*", command = "set listchars-=trail:␣", group = trailingGrp }
)

-- show cursor line only in active window
local cursorGrp = api.nvim_create_augroup("CursorLine", { clear = true })
autocmd(
  { "InsertLeave", "WinEnter" },
  { pattern = "*", command = "set cursorline", group = cursorGrp }
)
autocmd(
  { "InsertEnter", "WinLeave" },
  { pattern = "*", command = "set nocursorline", group = cursorGrp }
)

-- Don't auto commenting new lines
autocmd("BufEnter", {
  pattern = "*",
  command = "set fo-=c fo-=r fo-=o",
})

-- lua files tabbing
autocmd("BufWinEnter", {
  command = "set expandtab tabstop=2 shiftwidth=2",
  pattern = "*.lua"
})

-- git commit
autocmd("FileType", {
  command = "set tw=68 spell",
  pattern = "gitcommit"
})

-- Highlight on yank
local yankGrp = api.nvim_create_augroup("YankHighlight", { clear = true })
api.nvim_create_autocmd("TextYankPost", {
  command = "silent! lua vim.highlight.on_yank()",
  group = yankGrp,
})

-- go to last loc when opening a buffer
api.nvim_create_autocmd( "BufReadPost", {
  command = [[if line("'\"") > 1 && line("'\"") <= line("$") | execute "normal! g`\"" | endif]],
})

-- workaround to remove ^M in Snacks preview
vim.api.nvim_create_autocmd("User", {
  pattern = "VeryLazy",
  callback = function()
    local preview = require("snacks.picker.preview")
    local orig_file = preview.file

    preview.file = function(ctx)
      orig_file(ctx)

      vim.schedule(function()
        if not vim.api.nvim_buf_is_valid(ctx.buf) then
          return
        end

        local lines = vim.api.nvim_buf_get_lines(ctx.buf, 0, -1, false)
        local changed = false

        for i, line in ipairs(lines) do
          local fixed = line:gsub("\r$", "")
          if fixed ~= line then
            lines[i] = fixed
            changed = true
          end
        end

        if changed then
          vim.bo[ctx.buf].modifiable = true
          vim.api.nvim_buf_set_lines(ctx.buf, 0, -1, false, lines)
          vim.bo[ctx.buf].modifiable = false
        end
      end)
    end
  end,
})
