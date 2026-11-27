-- Language servers via Mason + completion via blink.cmp
return {
    {
        "mason-org/mason-lspconfig.nvim",
        dependencies = {
            { "mason-org/mason.nvim", opts = {} },
            "neovim/nvim-lspconfig",
        },
        opts = {
            -- Servers installed automatically; add more with :Mason
            ensure_installed = { "lua_ls", "pyright", "ts_ls", "clangd", "bashls" },
        },
        config = function(_, opts)
            require("mason-lspconfig").setup(opts)
            vim.api.nvim_create_autocmd("LspAttach", {
                callback = function(ev)
                    local m = function(keys, fn, desc)
                        vim.keymap.set("n", keys, fn, { buffer = ev.buf, desc = desc })
                    end
                    m("gd", vim.lsp.buf.definition, "Go to definition")
                    m("gr", vim.lsp.buf.references, "References")
                    m("K", vim.lsp.buf.hover, "Hover")
                    m("<leader>rn", vim.lsp.buf.rename, "Rename")
                    m("<leader>ca", vim.lsp.buf.code_action, "Code action")
                    m("<leader>f", function() vim.lsp.buf.format({ async = true }) end, "Format")
                end,
            })
        end,
    },
    {
        "saghen/blink.cmp",
        version = "1.*",
        opts = {
            keymap = { preset = "default" },
            completion = { documentation = { auto_show = true } },
        },
    },
}
