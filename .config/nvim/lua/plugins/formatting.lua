return {
  {
    "stevearc/conform.nvim",
    cmd = { "ConformInfo" },
    opts = {
      formatters_by_ft = {
        lua = { "stylua" },
        c = { "clang-format" },
        cpp = { "clang-format" },
      },
    },

    keys = {
      {
        "<leader>mp", function()
          require("conform").format({
            lsp_fallback = true,
            async = false,
            timeout_ms = 1000,
          })
        end,
        desc = "Format file or range (in visual mode)",
        mode = { "n", "v", "x" },
      },
    },
  },
}
