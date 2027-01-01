-- .NET / C# language config: easy-dotnet (Roslyn LSP, test runner, DAP integration)

local keys = require("keymaps").keys
local dotnet_augroup = vim.api.nvim_create_augroup("UserLangDotnet", { clear = true })

local function refresh_roslyn_diagnostics(client, bufnr)
  if not vim.api.nvim_buf_is_valid(bufnr) or not vim.api.nvim_buf_is_loaded(bufnr) then
    return
  end
  if vim.bo[bufnr].buftype ~= "" then
    return
  end
  local method = vim.lsp.protocol.Methods.textDocument_diagnostic
  client:_provider_foreach(method, function(cap)
    client:request(method, {
      identifier = cap.identifier,
      textDocument = vim.lsp.util.make_text_document_params(bufnr),
    }, nil, bufnr)
  end)
end

vim.api.nvim_create_autocmd("FileType", {
  group = dotnet_augroup,
  pattern = "cs",
  callback = function(ev)
    vim.keymap.set("n", "<leader>tt", "<cmd>Dotnet testrunner<cr>", { buffer = ev.buf, desc = ".NET test runner" })
    vim.keymap.set("n", "<leader>dn", "<cmd>Dotnet<cr>", { buffer = ev.buf, desc = ".NET command picker" })
  end,
})

-- Re-pull Roslyn diagnostics across files (Neovim 0.13 only re-pulls the edited buffer)
vim.api.nvim_create_autocmd("BufEnter", {
  group = dotnet_augroup,
  pattern = "*.cs",
  callback = function(ev)
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = ev.buf, name = "easy_dotnet" })) do
      refresh_roslyn_diagnostics(client, ev.buf)
    end
  end,
})

vim.api.nvim_create_autocmd("BufWritePost", {
  group = dotnet_augroup,
  pattern = "*.cs",
  callback = function(ev)
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = ev.buf, name = "easy_dotnet" })) do
      for buf, _ in pairs(client.attached_buffers) do
        if buf ~= ev.buf then
          refresh_roslyn_diagnostics(client, buf)
        end
      end
    end
  end,
})

return {
  {
    "GustavEikaas/easy-dotnet.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "mfussenegger/nvim-dap",
      "folke/snacks.nvim",
    },
    config = function()
      require("easy-dotnet").setup({
        picker = "snacks",
        lsp = {
          restart_roslyn_on_branch_change = true,
        },
        auto_bootstrap_namespace = {
          type = "file_scoped",
          enabled = true,
        },
        test_runner = {
          mappings = {
            -- Inside .cs buffers
            run_test_from_buffer = { lhs = keys.test_run, desc = "Run test under cursor" },
            run_all_tests_from_buffer = { lhs = keys.test_all, desc = "Run all tests in file" },
            debug_test_from_buffer = { lhs = keys.test_debug, desc = "Debug test under cursor" },
            peek_stack_trace_from_buffer = { lhs = keys.test_peek, desc = "Peek test stack trace" },
            -- Inside the test runner window
            expand = { lhs = "l", desc = "Expand / toggle node" },
            collapse_all = { lhs = "h", desc = "Collapse node" },
            run = { lhs = "<CR>", desc = "Run selected test" },
            run_all = { lhs = keys.test_all, desc = "Run all tests" },
            debug_test = { lhs = keys.test_debug, desc = "Debug selected test" },
            peek_stacktrace = { lhs = keys.test_peek, desc = "Peek stack trace" },
            go_to_file = { lhs = "gd", desc = "Go to test file" },
          },
        },
      })
    end,
  },
}
