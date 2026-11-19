-- Enhance the user interface with features such as status line, buffer line, indentation guides, dashboard, and icons.
return {
  {
    -- Set lualine as statusline
    'nvim-lualine/lualine.nvim',
    -- See `:help lualine.txt`
    event = "VeryLazy",
    config = function ()
      local lualine = require('lualine')
      local C = require("catppuccin.palettes").get_palette("frappe")

      -- The whole statusline takes the color of the current mode
      local theme = {
        normal = { c = { fg = C.base, bg = C.blue } },
        insert = { c = { fg = C.base, bg = C.green } },
        visual = { c = { fg = C.base, bg = C.mauve } },
        replace = { c = { fg = C.base, bg = C.red } },
        command = { c = { fg = C.base, bg = C.peach } },
        terminal = { c = { fg = C.base, bg = C.teal } },
        inactive = { c = { fg = C.text, bg = C.mantle } },
      }

      local conditions = {
        hide_in_width = function()
          return vim.o.columns > 80
        end,
      }

      -- Config
      local config = {
        options = {
          -- Disable sections and component separators
          component_separators = '',
          section_separators = '',
          theme = theme,
          globalstatus = true,
          disabled_filetypes = { statusline = { "snacks_dashboard" } },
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
          return ' '
        end,
        -- a colored space fills the whole cell; block glyphs like ▊ leave a gap
        color = { bg = C.crust }, -- Sets highlighting of component
        padding = 0, -- padding would be drawn in the edge color too
      }

      ins_left {
        'mode',
        color = { gui = 'bold' },
      }

      ins_left {
        function()
          return vim.fn.fnamemodify(vim.fn.getcwd(), ':t')
        end,
        icon = '',
        color = { gui = 'bold' },
      }

      ins_left {
        'branch',
        icon = '',
        color = { gui = 'bold' },
      }

      ins_left {
        'diff',
        -- reuse the counts gitsigns already has instead of running git again
        source = function()
          local gs = vim.b.gitsigns_status_dict
          if gs then
            return { added = gs.added, modified = gs.changed, removed = gs.removed }
          end
        end,
        symbols = { added = ' ', modified = ' ', removed = ' ' },
        diff_color = {
          added = { fg = C.base },
          modified = { fg = C.base },
          removed = { fg = C.base },
        },
        cond = conditions.hide_in_width,
      }

      ins_left {
        'diagnostics',
        sources = { 'nvim_diagnostic' },
        symbols = { error = ' ', warn = ' ', info = ' ', hint = ' ' },
        diagnostics_color = {
          error = { fg = C.base },
          warn = { fg = C.base },
          info = { fg = C.base },
          hint = { fg = C.base },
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
        'searchcount',
        maxcount = 999,
        timeout = 500,
        icon = ' ',
      }

      ins_right { 'location', color = { gui = 'bold' } }

      ins_right {
        function ()
          if not vim.bo.expandtab then
            return "Tab:" .. vim.bo.tabstop
          end
          local size = vim.bo.shiftwidth
          if size == 0 then
            size = vim.bo.tabstop
          end
          return "Spaces:" .. size
        end
      }

      ins_right {
        'encoding', -- file encoding, empty for buffers without a file
        fmt = string.upper,
        cond = conditions.hide_in_width,
        color = { gui = 'bold' },
      }

      ins_right {
        'fileformat',
        fmt = string.upper,
        icons_enabled = false, -- I think icons are cool but Eviline doesn't have them. sigh
        color = { gui = 'bold' },
      }

      ins_right {
        -- Lsp servers attached to the current buffer
        function()
          local names = vim.tbl_map(function(client)
            return client.name
          end, vim.lsp.get_clients({ bufnr = 0 }))
          return table.concat(names, ', ')
        end,
        icon = ' ',
        color = { gui = 'bold' },
      }

      ins_right { 'progress', color = { gui = 'bold' } }

      ins_right {
        function()
          return ' '
        end,
        color = { bg = C.crust },
        padding = 0,
      }

      -- Now don't forget to initialize lualine
      lualine.setup(config)
    end,
  },

  -- winbar with LSP/treesitter breadcrumbs
  {
    "Bekaboo/dropbar.nvim",
    event = { "BufReadPost", "BufNewFile" },
    opts = {},
    -- stylua: ignore
    keys = {
      { "<leader>;", function() require("dropbar.api").pick() end, desc = "Pick symbols in winbar" },
      { "[;", function() require("dropbar.api").goto_context_start() end, desc = "Go to start of current context" },
      { "];", function() require("dropbar.api").select_next_context() end, desc = "Select next context" },
    },
  },

  -- icons
  { "nvim-tree/nvim-web-devicons", lazy = true },

  -- ui components
  { "MunifTanjim/nui.nvim", lazy = true },

  -- highlight interesting words
  {
    'dvoytik/hi-my-words.nvim',
    opts = {},
    keys = {
      { "<leader>u1", "<cmd>HiMyWordsToggle<cr>", desc = "HiMyWords Toggle" },
      { "<leader>u2", "<cmd>HiMyWordsClear<cr>", desc = "HiMyWords Clear" },
    },
  },

  {
    'nvim-mini/mini.trailspace',
    version = '*',
    event = "VeryLazy",
    opts = {
      only_in_normal_buffers = true
    },
  },
}
