return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    opts = function ()
      return {
        require("catppuccin").setup({
          flavour = "frappe", -- latte, frappe, macchiato, mocha
          styles = {
            comments = { "italic" },
            conditionals = { "italic" },
            loops = {},
            functions = {},
            keywords = { "bold", "italic" },
            strings = {},
            variables = {},
            numbers = {},
            booleans = {},
            properties = {},
            types = {},
            operators = {},
          },
          integrations = {
            navic = { enabled = true, custom_bg = "lualine" },
            treesitter_context = true,
            noice = true,
            notify = true,
            beacon = true,
            mason = true,
            symbols_outline = true,
            blink_cmp = true,
          },
        })
      }
    end,
    config = function()
      vim.cmd.colorscheme 'catppuccin'
    end,
  },
}
