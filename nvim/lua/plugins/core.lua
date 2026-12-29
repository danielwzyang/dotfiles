return {
    {
        "ellisonleao/gruvbox.nvim",
        priority = 1000,
        config = function() vim.cmd("colorscheme gruvbox") end
    },
    {
        "nvim-lualine/lualine.nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" },
        opts = { options = { theme = "gruvbox" } },
    },
    { "tpope/vim-fugitive" },
    { "lewis6991/gitsigns.nvim", opts = {} },
    {
        "nvim-treesitter/nvim-treesitter",
        build = ":TSUpdate",
        lazy = false,
        config = function()
            require("nvim-treesitter").setup()

            require("nvim-treesitter").install({
                "c", "cpp", "go", "rust", "python", "lua", "vim", "vimdoc", "bash"
            })

            -- installing parsers doesn't turn highlighting on
            vim.api.nvim_create_autocmd("FileType", {
                pattern = { "c", "cpp", "go", "rust", "python", "vim", "sh", "bash" },
                callback = function(args) pcall(vim.treesitter.start, args.buf) end
            })
        end
    },
}
