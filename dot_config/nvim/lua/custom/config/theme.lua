vim.pack.add({ { src = "https://github.com/Shatur/neovim-ayu", name = "ayu_dark" } })

require("ayu").setup({
    theme = "dark",
})
vim.cmd.colorscheme("ayu")
vim.api.nvim_set_hl(0, "LineNr", { fg = "#5c6773" })
vim.api.nvim_set_hl(0, "LineNrAbove", { fg = "#5c6773" })
vim.api.nvim_set_hl(0, "LineNrBelow", { fg = "#5c6773" })
vim.api.nvim_set_hl(0, "CursorLineNr", { fg = "#e6b450", bold = true })
