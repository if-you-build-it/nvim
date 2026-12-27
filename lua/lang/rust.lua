-- Rust language config: rustaceanvim, codelldb debugging, format-on-save, and test runner

local test_state = package.loaded._rust_test_state or {}
package.loaded._rust_test_state = test_state

local function has_test_attr(fn_node, bufnr)
  local prev = fn_node:prev_named_sibling()
  while prev and (prev:type() == "attribute_item" or prev:type() == "line_comment" or prev:type() == "block_comment") do
    if prev:type() == "attribute_item" and vim.treesitter.get_node_text(prev, bufnr):find("test") then
      return true
    end
    prev = prev:prev_named_sibling()
  end
  return false
end

local function rust_test_target(bufnr)
  local node = vim.treesitter.get_node({ bufnr = bufnr })
  if not node then
    return nil
  end

  -- If cursor is on a #[test] attribute line, jump forward to its function_item
  local cur = node
  while cur and cur:type() ~= "attribute_item" and cur:type() ~= "function_item" and cur:type() ~= "mod_item" do
    cur = cur:parent()
  end
  if cur and cur:type() == "attribute_item" then
    local next_sib = cur:next_named_sibling()
    while next_sib and (next_sib:type() == "attribute_item" or next_sib:type() == "line_comment" or next_sib:type() == "block_comment") do
      next_sib = next_sib:next_named_sibling()
    end
    if next_sib and next_sib:type() == "function_item" then
      node = next_sib
    end
  end

  local fn_name
  local mods = {}
  while node do
    local t = node:type()
    if t == "function_item" and not fn_name and has_test_attr(node, bufnr) then
      local name_node = node:field("name")[1]
      if name_node then
        fn_name = vim.treesitter.get_node_text(name_node, bufnr)
      end
    elseif t == "mod_item" then
      local name_node = node:field("name")[1]
      if name_node then
        table.insert(mods, 1, vim.treesitter.get_node_text(name_node, bufnr))
      end
    end
    node = node:parent()
  end

  if fn_name then
    table.insert(mods, fn_name)
    return table.concat(mods, "::")
  elseif #mods > 0 then
    return table.concat(mods, "::") .. "::"
  end
  return nil
end

local function run_rust_test(bufnr)
  if vim.bo[bufnr].modified and vim.bo[bufnr].modifiable and not vim.bo[bufnr].readonly then
    vim.cmd("silent! write")
  end

  local filepath = vim.fs.normalize(vim.api.nvim_buf_get_name(bufnr))
  local cargo_toml = vim.fs.find("Cargo.toml", { path = vim.fs.dirname(filepath), upward = true })[1]
  local crate_dir = vim.fs.normalize(cargo_toml and vim.fs.dirname(cargo_toml) or vim.fn.getcwd())

  local parts = { "cargo", "test" }
  local rel = filepath:sub(#crate_dir + 2)
  local integ_name = rel:match("^tests/([^/]+)%.rs$")
  if integ_name then
    table.insert(parts, "--test")
    table.insert(parts, integ_name)
  end

  local target = rust_test_target(bufnr)
  if target then
    table.insert(parts, target)
  end

  table.insert(parts, "--")
  table.insert(parts, "--nocapture")
  local cmd = table.concat(parts, " ")

  if test_state.term then
    pcall(function() test_state.term:shutdown() end)
  end
  local Terminal = require("toggleterm.terminal").Terminal
  test_state.term = Terminal:new({
    cmd = cmd,
    dir = crate_dir,
    hidden = true,
    direction = "float",
    close_on_exit = false,
    auto_scroll = true,
    on_open = function(term)
      vim.keymap.set("n", "q", function() term:close() end, { buffer = term.bufnr, silent = true })
      vim.keymap.set("n", "<Esc>", function() term:close() end, { buffer = term.bufnr, silent = true })
    end,
    on_exit = function()
      vim.schedule(function()
        vim.cmd("stopinsert")
      end)
    end,
  })
  test_state.term:open()
end

local keys = require("keymaps").keys
local rust_augroup = vim.api.nvim_create_augroup("UserLangRust", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
  group = rust_augroup,
  pattern = "rust",
  callback = function(ev)
    vim.keymap.set("n", keys.test_run, function()
      run_rust_test(ev.buf)
    end, { buffer = ev.buf, desc = "Run Rust test under cursor" })
  end,
})

vim.api.nvim_create_autocmd("BufWritePre", {
  group = rust_augroup,
  pattern = "*.rs",
  callback = function(args)
    local client = vim.lsp.get_clients({ bufnr = args.buf, name = "rust-analyzer" })[1]
      or vim.lsp.get_clients({ bufnr = args.buf, name = "rust_analyzer" })[1]
    if not client then return end
    vim.lsp.buf.format({ bufnr = args.buf, async = false })
  end,
})

return {
  {
    "mrcjkb/rustaceanvim",
    version = "^9",
    lazy = false,
    init = function()
      vim.g.rustaceanvim = function()
        local cfg = require("rustaceanvim.config")
        local is_win = vim.fn.has("win32") == 1
        local is_mac = vim.fn.has("mac") == 1
        local codelldb_rel = is_win and "/adapter/codelldb.exe" or "/adapter/codelldb"
        local liblldb_rel = is_win and "/lldb/bin/liblldb.dll"
          or (is_mac and "/lldb/lib/liblldb.dylib" or "/lldb/lib/liblldb.so")

        local dap_cfg = {}
        for _, ext_path in ipairs({
          vim.fn.stdpath("data") .. "/codelldb/extension",
          vim.fn.expand("~/.local/share/codelldb/extension"),
        }) do
          local codelldb_path = vim.fs.normalize(ext_path .. codelldb_rel)
          local liblldb_path = vim.fs.normalize(ext_path .. liblldb_rel)
          if vim.uv.fs_stat(codelldb_path) and vim.uv.fs_stat(liblldb_path) then
            dap_cfg.adapter = cfg.get_codelldb_adapter(codelldb_path, liblldb_path)
            break
          end
        end

        local capabilities = require("rustaceanvim.config.server").create_client_capabilities()
        local ok_cmp_lsp, cmp_lsp = pcall(require, "cmp_nvim_lsp")
        if ok_cmp_lsp then
          capabilities = vim.tbl_deep_extend("force", capabilities, cmp_lsp.default_capabilities())
        end

        local executors = require("rustaceanvim.executors")

        return {
          tools = {
            executor = executors.toggleterm,
            test_executor = executors.toggleterm,
            crate_test_executor = executors.toggleterm,
          },
          server = {
            capabilities = capabilities,
            on_attach = function(_, bufnr)
              local map = function(lhs, rhs, desc)
                vim.keymap.set("n", lhs, rhs, { buffer = bufnr, desc = desc })
              end
              map(keys.test_all, function() vim.cmd.RustLsp("testables") end, "Rust testables")
              map(keys.test_debug, function() vim.cmd.RustLsp("debug") end, "Rust debug under cursor")
              map("<leader>re", function() vim.cmd.RustLsp("renderDiagnostic") end, "Rust render diagnostic")
              map("<leader>rx", function() vim.cmd.RustLsp("explainError") end, "Rust explain error")
              map("<leader>rm", function() vim.cmd.RustLsp("expandMacro") end, "Rust expand macro")
            end,
            default_settings = {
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
          },
          dap = dap_cfg,
        }
      end
    end,
  },
}
