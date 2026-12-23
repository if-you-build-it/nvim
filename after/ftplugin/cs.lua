-- C#-specific buffer config (auto-loaded by Neovim for .cs files)
local bufnr = vim.api.nvim_get_current_buf()

vim.keymap.set("n", "<leader>tt", "<cmd>Dotnet testrunner<cr>", { buffer = bufnr, desc = ".NET test runner" })
vim.keymap.set("n", "<leader>dn", "<cmd>Dotnet<cr>", { buffer = bufnr, desc = ".NET command picker" })
