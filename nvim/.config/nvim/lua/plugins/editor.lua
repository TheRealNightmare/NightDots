return {
    {
        "nvim-telescope/telescope.nvim",
        dependencies = { "nvim-lua/plenary.nvim" },
        keys = {
            { "<leader>ff", "<cmd>Telescope find_files<cr>", desc = "Find files" },
            { "<leader>fg", "<cmd>Telescope live_grep<cr>",  desc = "Grep" },
            { "<leader>fb", "<cmd>Telescope buffers<cr>",    desc = "Buffers" },
            { "<leader>fh", "<cmd>Telescope help_tags<cr>",  desc = "Help" },
        },
    },
    {
        "nvim-treesitter/nvim-treesitter",
        branch = "master", -- the "main" branch is a rewrite with a different setup API
        build = ":TSUpdate",
        main = "nvim-treesitter.configs",
        opts = {
            ensure_installed = {
                "lua", "bash", "c", "cpp", "python", "javascript", "typescript",
                "tsx", "json", "yaml", "toml", "markdown", "html", "css", "scss",
            },
            highlight = { enable = true },
            indent = { enable = true },
        },
    },
    { "windwp/nvim-autopairs", event = "InsertEnter", opts = {} },
    { "numToStr/Comment.nvim", opts = {} },
}
