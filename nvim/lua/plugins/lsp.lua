return {
    {
        "saghen/blink.cmp",
        version = "1.*",
        opts = {
            keymap = {
                preset = "none",
                ["<Tab>"] = { "select_next", "fallback" },
                ["<S-Tab>"] = { "select_prev", "fallback" },
                ["<CR>"] = { "accept", "fallback" },
                ["<C-e>"] = { "hide", "fallback" },
                ["<C-Space>"] = { "show" }
            },
            completion = {
                menu = { auto_show = true }, -- false: only on <C-Space>
                list = { selection = { preselect = false } },
                documentation = { auto_show = true }
            },
            signature = { enabled = true },
        },
    },
    {
        "neovim/nvim-lspconfig",
        dependencies = {
            "saghen/blink.cmp",
            { "williamboman/mason.nvim", opts = {} },
            { "williamboman/mason-lspconfig.nvim", opts = {
                ensure_installed = {
                    "clangd",
                    "rust_analyzer",
                    "basedpyright",
                    "ruff",
                    "gopls",
                    "jsonls",
                    "texlab",
                    "marksman"
                },
                automatic_enable = false
            }},
        },
        config = function()
            -- capabilities
            local caps = require("blink.cmp").get_lsp_capabilities()
            caps.workspace = caps.workspace or {}
            caps.workspace.didChangeWatchedFiles = { dynamicRegistration = true } -- off on linux by default
            vim.lsp.config("*", { capabilities = caps })

            -- c
            vim.lsp.config("clangd", {
                cmd = {
                    "clangd",
                    "--background-index",
                    "--clang-tidy",
                    "--header-insertion=iwyu",
                    "--completion-style=detailed",
                    "--function-arg-placeholders=0"
                }
            })

            -- python
            vim.lsp.config("basedpyright", {
                settings = {
                    basedpyright = {
                        analysis = {
                            typeCheckingMode = "standard",
                            diagnosticMode = "workspace",
                            autoImportCompletions = true
                        }
                    }
                }
            })

            vim.lsp.enable({
                "clangd",
                "rust_analyzer",
                "basedpyright",
                "ruff",
                "gopls",
                "jsonls",
                "texlab",
                "marksman"
            })

            -- diagnostics
            vim.diagnostic.config({
                virtual_text = false,
                severity_sort = true,
                update_in_insert = false
            })

            -- keymaps
            vim.api.nvim_create_autocmd("LspAttach", {
                callback = function(args)
                    local opts = { buffer = args.buf }
                    local client = vim.lsp.get_client_by_id(args.data.client_id)
                    vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)
                    vim.keymap.set({ "n", "v" }, "<leader>a", vim.lsp.buf.code_action, opts)
                    vim.keymap.set("n", "<leader>f", vim.lsp.buf.format, opts)

                    if client and client.name == "clangd" then
                        vim.keymap.set("n", "<leader>o", ":LspClangdSwitchSourceHeader<CR>", opts)
                    end
                end
            })
        end,
    }
}
