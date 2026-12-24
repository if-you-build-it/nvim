-- --- LSP server configs (vim.lsp.config + nvim-lspconfig, Neovim 0.13+) ---

-- Extend LSP capabilities with completion support
local ok_cmp_lsp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
if ok_cmp_lsp then
  vim.lsp.config("*", {
    capabilities = cmp_lsp.default_capabilities(),
  })
end

-- Rust (rust-analyzer)
-- Install: rustup component add rust-analyzer (or: brew install rust-analyzer)
vim.lsp.config("rust_analyzer", {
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
vim.lsp.enable("ts_ls")

-- Hover popup & diagnostic settings
vim.o.winborder = "rounded"
vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
  float = { border = "rounded" },
})

-- --- LSP keymaps (set when a client attaches to a buffer) ---
local noise_patterns = { "/tests?/", "Tests?/", "Tests?%.[^/]*/", "_test%.rs$", "/benches/", "/mock_", "/mocks/", "/mock/" }

local function noise_filter(item)
  if not item.file then return item end
  local path = item.file:gsub("\\", "/")
  for _, pat in ipairs(noise_patterns) do
    if path:find(pat) then return false end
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
    map("grR", function()
      Snacks.picker.lsp_references({ transform = noise_filter })
    end, "LSP references (no tests/mocks)")
    map("grI", function()
      Snacks.picker.lsp_implementations({ transform = noise_filter })
    end, "LSP implementations (no tests/mocks)")
    map("<leader>id", vim.lsp.buf.hover, "LSP hover")
    map("<leader>ie", vim.diagnostic.open_float, "Line diagnostics")
    map("<leader>ge", function()
      vim.diagnostic.jump({
        count = 1,
        on_jump = function(_, bufnr)
          vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
        end,
      })
    end, "Next diagnostic")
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
