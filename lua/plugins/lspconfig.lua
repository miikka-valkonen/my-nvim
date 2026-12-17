-- LSP Plugins
return {
  {
    -- `lazydev` configures Lua LSP for your Neovim config, runtime and plugins
    -- used for completion, annotations and signatures of Neovim apis
    'folke/lazydev.nvim',
    ft = 'lua',
    opts = {
      library = {
        -- Load luvit types when the `vim.uv` word is found
        { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
      },
    },
  },
  {
    -- Main LSP Configuration
    'neovim/nvim-lspconfig',
    dependencies = {
      -- Automatically install LSPs and related tools to stdpath for Neovim
      -- Mason must be loaded before its dependents so we need to set it up here.
      -- NOTE: `opts = {}` is the same as calling `require('mason').setup({})`
      { 'mason-org/mason.nvim', opts = {} },
      'mason-org/mason-lspconfig.nvim',

      -- Useful status updates for LSP.
      { 'j-hui/fidget.nvim', opts = { notification = { override_vim_notify = true } } },

      -- Allows extra capabilities provided by blink.cmp
      'saghen/blink.cmp',
    },
    config = function()
      -- Brief aside: **What is LSP?**
      --
      -- LSP is an initialism you've probably heard, but might not understand what it is.
      --
      -- LSP stands for Language Server Protocol. It's a protocol that helps editors
      -- and language tooling communicate in a standardized fashion.
      --
      -- In general, you have a "server" which is some tool built to understand a particular
      -- language (such as `gopls`, `lua_ls`, `rust_analyzer`, etc.). These Language Servers
      -- (sometimes called LSP servers, but that's kind of like ATM Machine) are standalone
      -- processes that communicate with some "client" - in this case, Neovim!
      --
      -- LSP provides Neovim with features like:
      --  - Go to definition
      --  - Find references
      --  - Autocompletion
      --  - Symbol Search
      --  - and more!
      --
      -- Thus, Language Servers are external tools that must be installed separately from
      -- Neovim. This is where `mason` and related plugins come into play.
      --
      -- If you're wondering about lsp vs treesitter, you can check out the wonderfully
      -- and elegantly composed help section, `:help lsp-vs-treesitter`

      --  This function gets run when an LSP attaches to a particular buffer.
      --    That is to say, every time a new file is opened that is associated with
      --    an lsp (for example, opening `main.rs` is associated with `rust_analyzer`) this
      --    function will be executed to configure the current buffer
      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
        callback = function(event)
          -- NOTE: Remember that Lua is a real programming language, and as such it is possible
          -- to define small helper and utility functions so you don't have to repeat yourself.
          --
          -- In this case, we create a function that lets us more easily define mappings specific
          -- for LSP related items. It sets the mode, buffer and description for us each time.
          local map = function(keys, func, desc, mode)
            mode = mode or 'n'
            vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
          end

          -- Disable disgusting, unpopular, suboptimal defaults
          pcall(vim.keymap.del, 'n', 'gra')
          pcall(vim.keymap.del, 'n', 'gri')
          pcall(vim.keymap.del, 'n', 'grn')
          pcall(vim.keymap.del, 'n', 'grr')
          pcall(vim.keymap.del, 'n', 'grt')
          pcall(vim.keymap.del, 'n', 'grx')

          -- Rename the variable under your cursor.
          --  Most Language Servers support renaming across files, etc.
          map('<leader>cr', vim.lsp.buf.rename, '[R]ename')

          -- Execute a code action, usually your cursor needs to be on top of an error
          -- or a suggestion from your LSP for this to activate.
          map('<leader>ca', vim.lsp.buf.code_action, '[A]ction', { 'n', 'x' })

          -- Find references for the word under your cursor.
          map('gr', require('telescope.builtin').lsp_references, '[G]oto [R]eferences')

          -- Jump to the implementation of the word under your cursor.
          --  Useful when your language has ways of declaring types without an actual implementation.
          map('gi', require('telescope.builtin').lsp_implementations, '[G]oto [I]mplementation')

          -- Jump to the definition of the word under your cursor.
          --  This is where a variable was first declared, or where a function is defined, etc.
          --  To jump back, press <C-t>.
          map('gd', require('telescope.builtin').lsp_definitions, '[G]oto [D]efinition')

          -- Jump to the type of the word under your cursor.
          --  Useful when you're not sure what type a variable is and you want to see
          --  the definition of its *type*, not where it was *defined*.
          map('gD', require('telescope.builtin').lsp_type_definitions, '[G]oto type [D]efinition')

          -- WARN: This is not Goto Definition, this is Goto Declaration.
          --  For example, in C this would take you to the header.
          -- map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')

          -- Fuzzy find all the symbols in your current document.
          --  Symbols are things like variables, functions, types, etc.
          map('gO', require('telescope.builtin').lsp_document_symbols, 'Open Document Symbols')

          -- Fuzzy find all the symbols in your current workspace.
          --  Similar to document symbols, except searches over your entire project.
          map('gW', require('telescope.builtin').lsp_dynamic_workspace_symbols, 'Open Workspace Symbols')

          ---@param client vim.lsp.Client
          ---@param method vim.lsp.protocol.Method
          ---@param bufnr? integer some lsp support methods only in specific files
          ---@return boolean
          local function client_supports_method(client, method, bufnr)
            return client:supports_method(method, bufnr)
          end

          -- The following two autocommands are used to highlight references of the
          -- word under your cursor when your cursor rests there for a little while.
          --    See `:help CursorHold` for information about when this is executed
          --
          -- When you move your cursor, the highlights will be cleared (the second autocommand).
          local client = vim.lsp.get_client_by_id(event.data.client_id)
          if client and client_supports_method(client, vim.lsp.protocol.Methods.textDocument_documentHighlight, event.buf) then
            local highlight_augroup = vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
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
              group = vim.api.nvim_create_augroup('kickstart-lsp-detach', { clear = true }),
              callback = function(event2)
                vim.lsp.buf.clear_references()
                vim.api.nvim_clear_autocmds { group = 'kickstart-lsp-highlight', buffer = event2.buf }
              end,
            })
          end

          -- The following code creates a keymap to toggle inlay hints in your
          -- code, if the language server you are using supports them
          --
          -- This may be unwanted, since they displace some of your code
          if client and client_supports_method(client, vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
            map('<leader>ct', function()
              vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf })
            end, '[T]oggle Inlay hints')
          end
        end,
      })

      -- Diagnostic Config
      -- See :help vim.diagnostic.Opts
      vim.diagnostic.config {
        severity_sort = true,
        float = { border = 'rounded', source = 'if_many' },
        underline = { severity = vim.diagnostic.severity.ERROR },
        signs = vim.g.have_nerd_font and {
          text = {
            [vim.diagnostic.severity.ERROR] = '󰅚 ',
            [vim.diagnostic.severity.WARN] = '󰀪 ',
            [vim.diagnostic.severity.INFO] = '󰋽 ',
            [vim.diagnostic.severity.HINT] = '󰌶 ',
          },
        } or {},
        virtual_text = {
          source = 'if_many',
          spacing = 2,
          format = function(diagnostic)
            local diagnostic_message = {
              [vim.diagnostic.severity.ERROR] = diagnostic.message,
              [vim.diagnostic.severity.WARN] = diagnostic.message,
              [vim.diagnostic.severity.INFO] = diagnostic.message,
              [vim.diagnostic.severity.HINT] = diagnostic.message,
            }
            return diagnostic_message[diagnostic.severity]
          end,
        },
      }

      -- Share Blink's completion capabilities with all configured language servers.
      local capabilities = require('blink.cmp').get_lsp_capabilities()

      -- Neovim's built-in LSP configuration API loads server definitions from
      -- nvim-lspconfig while keeping capabilities and server settings here.
      vim.lsp.config('*', { capabilities = capabilities })

      vim.lsp.config('lua_ls', {
        settings = {
          Lua = {
            completion = {
              callSnippet = 'Replace',
            },
            -- You can toggle below to ignore Lua_LS's noisy `missing-fields` warnings
            -- diagnostics = { disable = { 'missing-fields' } },
          },
        },
      })

      require('mason-lspconfig').setup {
        ensure_installed = {},
        automatic_enable = true,
      }

      vim.lsp.config('ionide', {
        cmd = { 'fsautocomplete' },
        filetypes = { 'fsharp' },
        init_options = { UnnecessaryParenthesesAnalyzer = false },
        on_attach = function(client, _)
          client.server_capabilities.semanticTokensProvider = nil
        end,
      })

      -- Enable only the language servers configured above. mason-lspconfig enables the rest.
      -- formatters such as stylua are configured through Conform.
      vim.lsp.enable { 'lua_ls', 'ionide' }

      -- vim.lsp.buf.hover override with cleaner print on K keypress
      local ms = vim.lsp.protocol.Methods

      local function make_position_request_params(extra_params)
        local win = vim.api.nvim_get_current_win()
        return function(client)
          local params = vim.lsp.util.make_position_params(win, client.offset_encoding)
          if extra_params then
            params = vim.tbl_extend('force', params, extra_params)
          end
          return params
        end
      end

      local function sanitize_hover_lines(lines)
        local out = {}
        for _, line in ipairs(lines) do
          local trimmed = vim.trim(line)
          local is_link = trimmed:match '^<a%s+href='
          if trimmed ~= '' and not is_link then
            out[#out + 1] = line
          end
        end
        return out
      end

      local function notify_no_hover_info(config)
        if config.silent ~= true then
          vim.notify('No information available', vim.log.levels.INFO)
        end
      end

      local function collect_hover_results(results)
        local out = {}
        for client_id, resp in pairs(results) do
          if resp and resp.result and resp.result.contents then
            out[client_id] = resp.result
          end
        end
        return out
      end

      local function markdown_block_from_hover_result(result, multiple_clients)
        local block

        if type(result.contents) == 'table' and result.contents.kind == 'plaintext' then
          block = vim.split(result.contents.value or '', '\n', { trimempty = true })
          if multiple_clients then
            table.insert(block, 1, '```')
            block[#block + 1] = '```'
          end
        else
          block = vim.lsp.util.convert_input_to_markdown_lines(result.contents)
        end

        return sanitize_hover_lines(block)
      end

      local function build_hover_contents(non_empty_results)
        local contents = {}
        local client_ids = vim.tbl_keys(non_empty_results)
        table.sort(client_ids) -- deterministic order
        local multiple_clients = #client_ids > 1

        for _, client_id in ipairs(client_ids) do
          local result = non_empty_results[client_id]
          local client = vim.lsp.get_client_by_id(client_id)
          local block = markdown_block_from_hover_result(result, multiple_clients)

          if #block > 0 then
            if multiple_clients and client then
              contents[#contents + 1] = string.format('# %s', client.name)
            end
            vim.list_extend(contents, block)
            contents[#contents + 1] = '---'
          end
        end

        if #contents > 0 and contents[#contents] == '---' then
          contents[#contents] = nil
        end

        return contents
      end

      ---@diagnostic disable-next-line: duplicate-set-field
      vim.lsp.buf.hover = function(config)
        config = config or {}
        config.focus_id = ms.textDocument_hover
        config.border = 'single'

        vim.lsp.buf_request_all(0, ms.textDocument_hover, make_position_request_params(), function(results, ctx)
          if vim.api.nvim_get_current_buf() ~= ctx.bufnr then
            return
          end

          local non_empty_results = collect_hover_results(results)
          if vim.tbl_isempty(non_empty_results) then
            notify_no_hover_info(config)
            return
          end

          local contents = build_hover_contents(non_empty_results)
          if vim.tbl_isempty(contents) then
            notify_no_hover_info(config)
            return
          end

          vim.lsp.util.open_floating_preview(contents, 'markdown', config)
        end)
      end
    end,
  },
}
