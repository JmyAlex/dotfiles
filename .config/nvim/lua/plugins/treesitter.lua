local parsers = {
  "javascript",
  "typescript",
  "c",
  "cpp",
  "doxygen",
  "make",
  "html",
  "css",
  "lua",
  "luadoc",
  "luap",
  "rust",
  "go",
  "java",
  "python",
  "requirements",
  "query",
  "regex",
  "json",
  "yaml",
  "toml",
  "xml",
  "fish",
  "bash",
  "awk",
  "vim",
  "vimdoc",
  "markdown",
  "markdown_inline",
  "cmake",
  "dockerfile",
  "diff",
  "printf",
}

return {
  {
    -- Parsers and queries; highlighting itself is built into Neovim.
    -- The main branch does not support lazy-loading.
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    version = false,
    lazy = false,
    build = ':TSUpdate',
    -- Incremental selection is built into Neovim 0.12 (`an` / `in` in visual mode);
    -- keep the old <C-space> / <BS> keys on top of it.
    keys = {
      {
        "<c-space>",
        function()
          -- start by selecting the node under the cursor
          local node = vim.treesitter.get_node()
          if not node then
            return
          end
          local sr, sc, er, ec = node:range()
          if ec == 0 and er > sr then
            er = er - 1
            ec = #vim.fn.getline(er + 1) + 1
          end
          vim.api.nvim_win_set_cursor(0, { sr + 1, sc })
          vim.cmd("normal! v")
          vim.api.nvim_win_set_cursor(0, { er + 1, math.max(ec - 1, 0) })
        end,
        desc = "Increment Selection",
      },
      { "<c-space>", "an", mode = "x", remap = true, desc = "Increment Selection" },
      { "<bs>", "in", mode = "x", remap = true, desc = "Decrement Selection" },
    },
    config = function()
      require('nvim-treesitter').install(parsers)

      vim.api.nvim_create_autocmd('FileType', {
        group = vim.api.nvim_create_augroup('my-treesitter', { clear = true }),
        callback = function(event)
          -- no-op for filetypes without an installed parser
          pcall(vim.treesitter.start, event.buf)
        end,
      })
    end,
  },

  {
    "nvim-treesitter/nvim-treesitter-context",
    event = "VeryLazy",
    opts = { mode = "cursor", max_lines = 3 },
  },

  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    event = "VeryLazy",
    opts = {
      move = { set_jumps = true },
    },
    config = function(_, opts)
      require("nvim-treesitter-textobjects").setup(opts)

      local moves = {
        goto_next_start = { ["]f"] = "@function.outer", ["]c"] = "@class.outer", ["]a"] = "@parameter.inner" },
        goto_next_end = { ["]F"] = "@function.outer", ["]C"] = "@class.outer", ["]A"] = "@parameter.inner" },
        goto_previous_start = { ["[f"] = "@function.outer", ["[c"] = "@class.outer", ["[a"] = "@parameter.inner" },
        goto_previous_end = { ["[F"] = "@function.outer", ["[C"] = "@class.outer", ["[A"] = "@parameter.inner" },
      }

      local move = require("nvim-treesitter-textobjects.move")
      for method, keymaps in pairs(moves) do
        for key, query in pairs(keymaps) do
          vim.keymap.set({ "n", "x", "o" }, key, function()
            -- When in diff mode, we want to use the default
            -- vim text objects c & C instead of the treesitter ones.
            if vim.wo.diff and key:find("[cC]") then
              return vim.cmd("normal! " .. key)
            end
            move[method](query, "textobjects")
          end, { desc = method:gsub("_", " ") .. " " .. query })
        end
      end
    end,
  },
}
