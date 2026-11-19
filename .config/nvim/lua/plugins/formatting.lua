return {
  {
    "stevearc/conform.nvim",
    cmd = { "ConformInfo" },
    lazy = true,
    opts = {
      formatters_by_ft = {
        lua = { "stylua" },
        c = { "clang-format" },
        cpp = { "clang-format" },
        sh = { "shfmt" },
        bash = { "shfmt" },
        python = { "ruff_organize_imports", "ruff_format" },
        -- json, jsonc and yaml are formatted by jsonls / yamlls (LSP fallback)
      },
    },

    keys = {
      {
        "<leader>cf", function()
          require("conform").format({
            lsp_format = "fallback",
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
