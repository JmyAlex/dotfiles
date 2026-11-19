return {
  {
    -- LSP Configuration & Plugins
    'neovim/nvim-lspconfig',
    event = { "BufReadPost", "BufNewFile", "BufWritePre" },
    dependencies = {
      "mason.nvim",
      "mason-org/mason-lspconfig.nvim",

      -- JSON/YAML schemas for jsonls and yamlls
      { "b0o/SchemaStore.nvim", lazy = true, version = false },

      -- Useful status updates for LSP
      -- NOTE: `opts = {}` is the same as calling `require('fidget').setup({})`
      { 'j-hui/fidget.nvim', opts = {} },
    },
    config = function ()
      vim.diagnostic.config({
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = " ",
            [vim.diagnostic.severity.WARN] = " ",
            [vim.diagnostic.severity.HINT] = " ",
            [vim.diagnostic.severity.INFO] = " ",
          },
        },
        -- virtual_text = false,
      })

      --  This function gets run when an LSP connects to a particular buffer.
      --  Goto mappings (gd, gr, gI, gy, gD) are provided by Snacks picker.
      vim.api.nvim_create_autocmd('LspAttach', {
        callback = function(event)

          local map = function(keys, func, desc, mode)
            mode = mode or 'n'
            vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
          end

          map('<leader>cr', vim.lsp.buf.rename, 'Rename')
          map('<leader>ca', vim.lsp.buf.code_action, 'Code Action')

          -- See `:help K` for why this keymap
          map('K', vim.lsp.buf.hover, 'Hover Documentation')

          local client = vim.lsp.get_client_by_id(event.data.client_id)

          -- hover for python is provided by pyright
          if client and client.name == 'ruff' then
            client.server_capabilities.hoverProvider = false
          end

          -- The following two autocommands are used to highlight references of the
          -- word under your cursor when your cursor rests there for a little while.
          --    See `:help CursorHold` for information about when this is executed
          --
          -- When you move your cursor, the highlights will be cleared (the second autocommand).
          if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight, event.buf) then
            local highlight_augroup = vim.api.nvim_create_augroup('my-lsp-highlight', { clear = false })
            vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.document_highlight,
            })

            vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.clear_references,
            })

            vim.api.nvim_create_autocmd('LspDetach', {
              group = vim.api.nvim_create_augroup('my-lsp-detach', { clear = true }),
              callback = function(event2)
                vim.lsp.buf.clear_references()
                vim.api.nvim_clear_autocmds { group = 'my-lsp-highlight', buffer = event2.buf }
              end,
            })
          end

          -- inlay hints
          if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
              vim.lsp.inlay_hint.enable(true, { bufnr = event.buf })
          end

          -- code lens
          -- if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_codeLens, event.buf) then
          --   vim.lsp.codelens.enable(true, { bufnr = event.buf })
          -- end

        end
      })

      local servers = {
        clangd = {},
        bashls = {},
        -- gopls = {},
        pyright = {
          settings = {
            -- imports are organized by ruff
            pyright = { disableOrganizeImports = true },
          },
        },
        ruff = {},
        jsonls = {
          settings = {
            json = {
              schemas = require('schemastore').json.schemas(),
              validate = { enable = true },
            },
          },
        },
        yamlls = {
          settings = {
            yaml = {
              -- use SchemaStore.nvim's catalog instead of the built-in download
              schemaStore = { enable = false, url = "" },
              schemas = require('schemastore').yaml.schemas(),
            },
          },
        },
        -- rust_analyzer = {},
        -- ts_ls = {},

        lua_ls = {
          settings = {
            Lua = {
              completion = {
                callSnippet = 'Replace',
              },
              codeLens = {
                enable = true,
              },
              hint = {
                enable = true,
                setType = false,
                paramType = true,
                paramName = "Disable",
                semicolon = "Disable",
                arrayIndex = "Disable",
              },
            },
          },
        },
      }

      -- blink.cmp supports additional completion capabilities, so broadcast that to all servers
      vim.lsp.config('*', { capabilities = require('blink.cmp').get_lsp_capabilities() })

      -- Server configs are merged on top of the defaults shipped by nvim-lspconfig
      for name, config in pairs(servers) do
        vim.lsp.config(name, config)
      end

      -- Ensure the servers above are installed; installed servers are enabled with vim.lsp.enable()
      require('mason-lspconfig').setup {
        ensure_installed = vim.tbl_keys(servers),
        automatic_enable = {
          -- installed as a formatter for conform, not as a language server
          exclude = { "stylua" },
        },
      }
    end,
  },

  -- cmdline tools and lsp servers
  {

    "mason-org/mason.nvim",
    cmd = "Mason",
    keys = { { "<leader>cm", "<cmd>Mason<cr>", desc = "Mason" } },
    build = ":MasonUpdate",
    opts_extend = { "ensure_installed" },
    opts = {
      -- prefer system tools (e.g. Homebrew llvm's native clangd) and fall back to mason's
      PATH = "append",
      ensure_installed = {
        "stylua",
        "shfmt",
        "shellcheck", -- used by bashls for diagnostics
        "clang-format",
      },
    },
    ---@param opts MasonSettings | {ensure_installed: string[]}
    config = function(_, opts)
      require("mason").setup(opts)
      local mr = require("mason-registry")
      mr:on("package:install:success", function()
        vim.defer_fn(function()
          -- trigger FileType event to possibly load this newly installed LSP server
          require("lazy.core.handler.event").trigger({
            event = "FileType",
            buf = vim.api.nvim_get_current_buf(),
          })
        end, 100)
      end)

      mr.refresh(function()
        for _, tool in ipairs(opts.ensure_installed) do
          local p = mr.get_package(tool)
          if not p:is_installed() then
            p:install()
          end
        end
      end)
    end,
  },
}
