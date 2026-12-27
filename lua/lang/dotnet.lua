-- .NET / C# language config: easy-dotnet (Roslyn LSP, test runner, DAP integration)

local keys = require("keymaps").keys
local dotnet_augroup = vim.api.nvim_create_augroup("UserLangDotnet", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
  group = dotnet_augroup,
  pattern = "cs",
  callback = function(ev)
    vim.keymap.set("n", "<leader>tt", "<cmd>Dotnet testrunner<cr>", { buffer = ev.buf, desc = ".NET test runner" })
    vim.keymap.set("n", "<leader>dn", "<cmd>Dotnet<cr>", { buffer = ev.buf, desc = ".NET command picker" })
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
