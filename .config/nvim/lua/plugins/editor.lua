-- Provides functionality like a file explorer, search and replace, fuzzy finding, git integration.
return {
  {
    -- Adds git releated signs to the gutter, as well as utilities for managing changes
    'lewis6991/gitsigns.nvim',
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      -- See `:help gitsigns.txt`
      signs = {
        add = { text = '+' },
        change = { text = '~' },
        delete = { text = '_' },
        topdelete = { text = '‾' },
        changedelete = { text = '~' },
      },
      on_attach = function(bufnr)
        vim.keymap.set('n', '<leader>gp', require('gitsigns').prev_hunk, { buffer = bufnr, desc = '[G]o to [P]revious Hunk' })
        vim.keymap.set('n', '<leader>gn', require('gitsigns').next_hunk, { buffer = bufnr, desc = '[G]o to [N]ext Hunk' })
        vim.keymap.set('n', '<leader>ph', require('gitsigns').preview_hunk, { buffer = bufnr, desc = '[P]review [H]unk' })
        vim.keymap.set('n', '<leader>b', require('gitsigns').blame_line, { buffer = bufnr, desc = '[B]lame line' })
      end,
    },
  },

  -- "gc" to comment visual regions/lines
  {
    'numToStr/Comment.nvim',
    opts = {},
    keys = {
      { "gcc", mode = "n", desc = "Comment toggle current line" },
      { "gc", mode = { "n", "o" }, desc = "Comment toggle linewise" },
      { "gc", mode = "x", desc = "Comment toggle linewise (visual)" },
      { "gbc", mode = "n", desc = "Comment toggle current block" },
      { "gb", mode = { "n", "o" }, desc = "Comment toggle blockwise" },
      { "gb", mode = "x", desc = "Comment toggle blockwise (visual)" },
    },
  },

  -- Fuzzy Finder (files, lsp, etc)
  {
    'nvim-telescope/telescope.nvim',
    branch = '0.1.x',
    -- cmd = "Telescope",
    dependencies = {
      'nvim-lua/plenary.nvim',
      -- Fuzzy Finder Algorithm which requires local dependencies to be built.
      -- Only load if `make` is available. Make sure you have the system
      -- requirements installed.
      {
        'nvim-telescope/telescope-fzf-native.nvim',
        -- NOTE: If you are having trouble with this installation,
        --       refer to the README for telescope-fzf-native for more instructions.
        build = 'make',
        cond = function()
          return vim.fn.executable 'make' == 1
        end,
        config = function ()
          -- Enable telescope fzf native, if installed
          pcall(require('telescope').load_extension, 'fzf')
        end
      },
    },
    keys = {
      { "<leader>?", "<cmd>Telescope oldfiles<cr>", mode = "n", desc = "[?] Find recently opened files" },
      { "<leader><space>", "<cmd>Telescope buffers<cr>", mode = "n", desc = "[ ] Find existing buffers" },
      { "<leader>/", "<cmd>Telescope current_buffer_fuzzy_find<cr>", mode = "n", desc = "[/] Fuzzily search in current buffer" },
      { "<leader>gf", "<cmd>Telescope git_files<cr>", mode = "n", desc = "Search [G]it [F]iles" },
      { "<leader>gs", "<cmd>Telescope git_status<cr>", mode = "n", desc = "Search [G]it [S]tatus" },
      { "<leader>sa", "<cmd>Telescope find_files follow=true no_ignore=true hidden=true prompt_title=All_Files<cr>", mode = "n", desc = "[S]earch [A]ll" },
      { "<leader>sf", "<cmd>Telescope find_files<cr>", mode = "n", desc = "[S]earch [F]iles" },
      { "<leader>sh", "<cmd>Telescope help_tags<cr>", mode = "n", desc = "[S]earch [H]elp" },
      { "<leader>sw", "<cmd>Telescope grep_string<cr>", mode = "n", desc = "[S]earch current [W]ord" },
      { "<leader>sg", "<cmd>Telescope live_grep<cr>", mode = "n", desc = "[S]earch by [G]rep" },
      { "<leader>sd", "<cmd>Telescope diagnostics<cr>", mode = "n", desc = "[S]earch [D]iagnostics" },
      { "<leader>sp", "<cmd>Telescope project<cr>", mode = "n", desc = "[S]earch [P]roject" },
    },
    opts = function ()
      local actions = require('telescope.actions')
      local action_layout = require("telescope.actions.layout")
      return {
        defaults = {
          mappings = {
            i = {
              ['<C-u>'] = false,
              ['<C-d>'] = false,
              -- ["<c-j>"] = actions.move_selection_next,
              -- ["<c-k>"] = actions.move_selection_previous,
              ["<C-q>"] = actions.smart_send_to_qflist + actions.open_qflist,
              ["<a-q>"] = false,
              -- ["<esc>"] = actions.close,
              ["<M-p>"] = action_layout.toggle_preview,
              ["<C-n>"] = actions.cycle_history_next,
              ["<C-p>"] = actions.cycle_history_prev,
            },
          },
        },
      }
    end,
  },

  {
    "nvim-tree/nvim-tree.lua",
    cmd = { "NvimTreeToggle", "NvimTreeFocus" },
    opts = {
      disable_netrw = true,
      hijack_cursor = true,
      update_focused_file = {
        enable = true,
      },
      git = {
        enable = false,
        ignore = true,
      },
      renderer = {
        highlight_git = false,
        highlight_opened_files = "none",
        root_folder_label = false,
      },
      view = { adaptive_size = true },
    },
    keys = {
      { "<c-n>", "<cmd>NvimTreeToggle<cr>", desc = "Nvim Tree" },
    },
  },

  {
    'simrat39/symbols-outline.nvim',
    cmd = { "SymbolsOutline", "SymbolsOutlineOpen", "SymbolsOutlineClose" },
    opts = {
      highlight_hovered_item = false,
      auto_preview = false,
      -- relative_width = false,
      -- width = 35,
      auto_close = true,
      show_symbol_details = false,
    },
    keys = {
      { "<leader>t", "<cmd>SymbolsOutline<cr>", desc = "SymbolsOutline" },
    },
  },

  {
    'stevearc/oil.nvim',
    opts = {},
    -- Optional dependencies
    -- dependencies = { { "echasnovski/mini.icons", opts = {} } },
    dependencies = { "nvim-tree/nvim-web-devicons" }, -- use if prefer nvim-web-devicons
  },

  -- Useful plugin to show you pending keybinds.
  { 'folke/which-key.nvim', opts = {}, event = "VeryLazy", },
}
