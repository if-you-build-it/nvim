-- --- LSP server configs (vim.lsp.config + nvim-lspconfig, Neovim 0.13+) ---

-- Extend LSP capabilities with completion support
local ok_cmp_lsp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
if ok_cmp_lsp then
  vim.lsp.config("*", {
    capabilities = cmp_lsp.default_capabilities(),
  })
end

-- TypeScript / JavaScript (ts_ls)
-- Install: npm install -g typescript typescript-language-server
vim.lsp.enable("ts_ls")

-- Hover popup & diagnostic settings
vim.o.winborder = "rounded"
vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
  float = { border = "rounded" },
})
