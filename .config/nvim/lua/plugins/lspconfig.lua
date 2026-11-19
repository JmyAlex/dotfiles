return {
  {
    -- LSP Configuration & Plugins
    'neovim/nvim-lspconfig',
    event = { "BufReadPost", "BufNewFile", "BufWritePre" },
    dependencies = {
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

          -- references of the word under the cursor are highlighted by snacks.words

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
        -- schemas are loaded in before_init, only when the server actually starts
        jsonls = {
          before_init = function(_, config)
            config.settings.json.schemas = require('schemastore').json.schemas()
          end,
          settings = {
            json = {
              validate = { enable = true },
            },
          },
        },
        yamlls = {
          before_init = function(_, config)
            config.settings.yaml.schemas = require('schemastore').yaml.schemas()
          end,
          settings = {
            yaml = {
              -- use SchemaStore.nvim's catalog instead of the built-in download
              schemaStore = { enable = false, url = "" },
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
      vim.lsp.enable(vim.tbl_keys(servers))

      -- Installing missing servers doesn't need to block opening the file
      vim.api.nvim_create_autocmd('User', {
        pattern = 'VeryLazy',
        once = true,
        callback = function()
          require('mason-lspconfig').setup {
            ensure_installed = vim.tbl_keys(servers),
            automatic_enable = false, -- enabled above
          }
        end,
      })
    end,
  },

  { "mason-org/mason-lspconfig.nvim", lazy = true, dependencies = { "mason.nvim" } },

  -- cmdline tools and lsp servers
  {

    "mason-org/mason.nvim",
    cmd = "Mason",
    keys = { { "<leader>cm", "<cmd>Mason<cr>", desc = "Mason" } },
    build = ":MasonUpdate",
    opts_extend = { "ensure_installed" },
    opts = {
      -- mason's bin dir is appended to PATH in options.lua, so tools resolve without loading mason
      PATH = "skip",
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
          -- start a newly installed LSP server in already open buffers
          vim.cmd.doautoall("nvim.lsp.enable FileType")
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
