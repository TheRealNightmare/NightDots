return {
    {
        "catppuccin/nvim",
        name = "catppuccin",
        priority = 1000,
        config = function()
            require("catppuccin").setup({ flavour = "latte", transparent_background = false })
            vim.cmd.colorscheme("catppuccin")
        end,
    },
    {
        "nvim-lualine/lualine.nvim",
        dependencies = { "nvim-tree/nvim-web-devicons" },
        opts = { options = { theme = "catppuccin", globalstatus = true } },
    },
    { "folke/which-key.nvim", event = "VeryLazy", opts = {} },
    { "lewis6991/gitsigns.nvim", opts = {} },
    {
        "stevearc/oil.nvim",
        opts = {},
        keys = { { "-", "<cmd>Oil<cr>", desc = "File explorer" } },
    },
}
