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

  {
    -- Set lualine as statusline
    'nvim-lualine/lualine.nvim',
    -- See `:help lualine.txt`
    event = "VeryLazy",
    config = function ()
      local lualine = require('lualine')
      local colors_theme = require("catppuccin.palettes").get_palette("frappe")

      local colors = {
        bg       = colors_theme.mantle,
        fg       = colors_theme.text,
        yellow   = colors_theme.yellow,
        cyan     = colors_theme.sapphire,
        darkblue = colors_theme.teal,
        green    = colors_theme.green,
        orange   = colors_theme.peach,
        violet   = colors_theme.mauve,
        magenta  = colors_theme.pink,
        blue     = colors_theme.blue,
        red      = colors_theme.red,
      }

      local conditions = {
        buffer_not_empty = function()
          return vim.fn.empty(vim.fn.expand('%:t')) ~= 1
        end,
        hide_in_width = function()
          return vim.fn.winwidth(0) > 80
        end,
        check_git_workspace = function()
          local filepath = vim.fn.expand('%:p:h')
          local gitdir = vim.fn.finddir('.git', filepath .. ';')
          return gitdir and #gitdir > 0 and #gitdir < #filepath
        end,
      }

      -- Config
      local config = {
        options = {
          -- Disable sections and component separators
          component_separators = '',
          section_separators = '',
          theme = {
            -- We are going to use lualine_c an lualine_x as left and
            -- right section. Both are highlighted by c theme .  So we
            -- are just setting default looks o statusline
            normal = { c = { fg = colors.fg, bg = colors.bg } },
            inactive = { c = { fg = colors.fg, bg = colors.bg } },
          },
        },
        sections = {
          -- these are to remove the defaults
          lualine_a = {},
          lualine_b = {},
          lualine_y = {},
          lualine_z = {},
          -- These will be filled later
          lualine_c = {},
          lualine_x = {},
        },
        inactive_sections = {
          -- these are to remove the defaults
          lualine_a = {},
          lualine_b = {},
          lualine_y = {},
          lualine_z = {},
          lualine_c = {},
          lualine_x = {},
        },
      }

      -- Inserts a component in lualine_c at left section
      local function ins_left(component)
        table.insert(config.sections.lualine_c, component)
      end

      -- Inserts a component in lualine_x ot right section
      local function ins_right(component)
        table.insert(config.sections.lualine_x, component)
      end

      ins_left {
        function()
          return '▊'
        end,
        color = { fg = colors.blue }, -- Sets highlighting of component
        padding = { left = 0, right = 1 }, -- We don't need space before this
      }

      ins_left {
        'mode',
      }

      ins_left {
        function()
          return vim.fn.fnamemodify(vim.fn.getcwd(), ':t')
        end,
        icon = '',
        color = { fg = colors.fg, gui = 'bold' },
      }

      ins_left {
        'branch',
        icon = '',
        color = { fg = colors.fg, gui = 'bold' },
      }

      ins_left {
        'diff',
        symbols = { added = ' ', modified = ' ', removed = ' ' },
        diff_color = {
          added = { fg = colors.fg },
          modified = { fg = colors.fg },
          removed = { fg = colors.fg },
        },
        cond = conditions.hide_in_width,
      }

      ins_left {
        'diagnostics',
        sources = { 'nvim_diagnostic' },
        symbols = { error = ' ', warn = ' ', info = ' ', hint = ' ' },
        diagnostics_color = {
          error = { fg = colors.fg },
          warn = { fg = colors.fg },
          info = { fg = colors.fg },
          hint = { fg = colors.fg },
        },
        cond = conditions.hide_in_width,
      }

      -- Insert mid section. You can make any number of sections in neovim :)
      -- for lualine it's any number greater then 2
      ins_left {
        function()
          return '%='
        end,
      }

      -- Add components to right sections

      ins_right {
        function ()
          local search = vim.fn.searchcount({ maxcount = 0 })
          if next(search) ~= nil then
            if search.current > 0 and vim.v.hlsearch ~= 0 then
              return search.current .. "/" .. search.total
            else
              return ""
            end
          end
        end,
        icon = ' ',
      }

      ins_right { 'location', color = { fg = colors.fg, gui = 'bold' } }

      ins_right {
        function ()
          if not vim.opt.expandtab:get() then
            return "Tab:" .. vim.opt.tabstop:get() .. " "
          else
            local size = vim.opt.shiftwidth:get()
            if size == 0 then
              size = vim.opt.tabstop:get()
            end
            return "Spaces:" .. size .. " "
          end
        end
      }

      ins_right {
        'o:encoding', -- option component same as &encoding in viml
        fmt = string.upper, -- I'm not sure why it's upper case either ;)
        cond = conditions.hide_in_width,
        color = { fg = colors.fg, gui = 'bold' },
      }

      ins_right {
        'fileformat',
        fmt = string.upper,
        icons_enabled = false, -- I think icons are cool but Eviline doesn't have them. sigh
        color = { fg = colors.fg, gui = 'bold' },
      }

      ins_right {
        -- Lsp server name .
        function()
          local msg = ''
          local buf_ft = vim.api.nvim_buf_get_option(0, 'filetype')
          local clients = vim.lsp.get_active_clients()
          if next(clients) == nil then
            return msg
          end
          for _, client in ipairs(clients) do
            local filetypes = client.config.filetypes
            if filetypes and vim.fn.index(filetypes, buf_ft) ~= -1 then
              return client.name
            end
          end
          return msg
        end,
        icon = ' ',
        color = { fg = colors.fg, gui = 'bold' },
      }

      ins_right { 'progress', color = { fg = colors.fg, gui = 'bold' } }

      ins_right {
        function()
          return '▊'
        end,
        color = { fg = colors.blue },
        padding = { left = 1 },
      }

      -- Now don't forget to initialize lualine
      lualine.setup(config)
    end,
  },

  -- Add indentation guides even on blank lines
  {
    'lukas-reineke/indent-blankline.nvim',
    -- event = { "BufReadPost", "BufNewFile" },
    cmd = { "IBLToggle", "IBLEnable", "IBLDisable" },
    opts = {
      indent = {
        char = "│",
        tab_char = "│",
      },
      scope = { enabled = false },
      exclude = {
        filetypes = {
          "help",
          "terminal",
          "lazy",
          "lspinfo",
          "TelescopePrompt",
          "TelescopeResults",
          "mason",
          "notify",
          "toggleterm",
          "",
        },
        buftypes = {
          "terminal",
        },
      },
    },
    main = 'ibl',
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
    'akinsho/toggleterm.nvim',
    version = "*",
    config = true,
    keys = {
      { "<leader>T", "<cmd>ToggleTerm direction=float<cr>", mode = "n", desc = "[T]oggle terminal" },
    }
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

  -- highlight whitespace
  {
    'lukoshkin/trailing-whitespace',
    event = { "BufReadPost", "BufNewFile" },
    commit = "2d4aeb132973da15edbe0d093ce836563ee2aef1",
  },

  { 'rainbowhxch/beacon.nvim', opts = {}, event = { "BufReadPost", "BufNewFile" } },

  -- highlight interesting words
  {
    'dvoytik/hi-my-words.nvim',
    opts = {},
    keys = {
      { "<leader>1", "<cmd>HiMyWordsToggle<cr>", desc = "HiMyWordsToggle" },
      { "<leader>2", "<cmd>HiMyWordsClear<cr>", desc = "HiMyWordsClear" },
    },
  },

  {
    'stevearc/oil.nvim',
    opts = {},
    -- Optional dependencies
    -- dependencies = { { "echasnovski/mini.icons", opts = {} } },
    dependencies = { "nvim-tree/nvim-web-devicons" }, -- use if prefer nvim-web-devicons
  },

  -- icons
  { "nvim-tree/nvim-web-devicons", lazy = true },

  -- Useful plugin to show you pending keybinds.
  { 'folke/which-key.nvim', opts = {}, event = "VeryLazy", },
}
