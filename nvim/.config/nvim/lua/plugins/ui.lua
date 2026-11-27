return {
    {
        "catppuccin/nvim",
        name = "catppuccin",
        priority = 1000,
        config = function()
            local f = io.open(vim.fn.expand("~/.config/nightdots/theme"))
            local theme = f and f:read("*l") or "latte"
            if f then f:close() end
            require("catppuccin").setup({ flavour = theme == "mocha" and "mocha" or "latte" })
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
