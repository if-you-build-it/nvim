-- --- LSP server configs (vim.lsp.config, Neovim 0.11+) ---

-- Extend LSP capabilities with completion support
local ok_cmp_lsp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
local capabilities = ok_cmp_lsp and cmp_lsp.default_capabilities() or nil

-- Rust (rust-analyzer)
-- Install: rustup component add rust-analyzer (or: brew install rust-analyzer)
vim.lsp.config("rust_analyzer", {
  cmd = { "rust-analyzer" },
  filetypes = { "rust" },
  root_markers = { "Cargo.toml", "rust-project.json", ".git" },
  capabilities = capabilities,
  settings = {
    ["rust-analyzer"] = {
      cargo = {
        allFeatures = true,
      },
      check = {
        command = "clippy",
      },
      procMacro = {
        enable = true,
      },
    },
  },
})

vim.lsp.enable("rust_analyzer")

-- TypeScript / JavaScript (ts_ls)
-- Install: npm install -g typescript typescript-language-server
vim.lsp.config("ts_ls", {
  cmd = { "typescript-language-server", "--stdio" },
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
  root_markers = { "tsconfig.json", "jsconfig.json", "package.json", ".git" },
  capabilities = capabilities,
})

vim.lsp.enable("ts_ls")

-- Hover popup & diagnostic settings
vim.o.winborder = "rounded"
vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
  float = { border = "rounded" },
})

-- --- LSP keymaps (set when a client attaches to a buffer) ---
local noise_patterns = { "/tests/", "_test%.rs$", "/benches/", "/mock_", "/mocks/", "/mock/" }

local function noise_filter(item)
  for _, pat in ipairs(noise_patterns) do
    if item.file and item.file:find(pat) then return false end
  end
  return item
end

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
  callback = function(ev)
    local map = function(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc })
    end

    map("gd", function() Snacks.picker.lsp_definitions() end, "LSP definitions")
    map("gO", function() Snacks.picker.lsp_symbols() end, "LSP document symbols")
    map("grr", function() Snacks.picker.lsp_references() end, "LSP references")
    map("gri", function() Snacks.picker.lsp_implementations() end, "LSP implementations")
    map("grt", function() Snacks.picker.lsp_type_definitions() end, "LSP type definitions")
    map("<leader>grr", function()
      Snacks.picker.lsp_references({ transform = noise_filter })
    end, "LSP references (no tests/mocks)")
    map("<leader>gri", function()
      Snacks.picker.lsp_implementations({ transform = noise_filter })
    end, "LSP implementations (no tests/mocks)")
    map("<leader>id", vim.lsp.buf.hover, "LSP hover")
    map("<leader>ie", vim.diagnostic.open_float, "Line diagnostics")
    map("<leader>ge", function() vim.diagnostic.jump({ count = 1, float = true }) end, "Next diagnostic")
  end,
})

-- --- Format on save (rustfmt via rust-analyzer) ---
vim.api.nvim_create_autocmd("BufWritePre", {
  group = vim.api.nvim_create_augroup("UserLspFormat", { clear = true }),
  pattern = "*.rs",
  callback = function(args)
    local client = vim.lsp.get_clients({ bufnr = args.buf, name = "rust_analyzer" })[1]
    if not client then return end
    vim.lsp.buf.format({ bufnr = args.buf, async = false })
  end,
})
