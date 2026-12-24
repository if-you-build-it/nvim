-- Rust-specific buffer config (auto-loaded by Neovim for Rust files)

local state = package.loaded._rust_test_state or {}
package.loaded._rust_test_state = state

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

local bufnr = vim.api.nvim_get_current_buf()

vim.keymap.set("n", "<leader>tr", function()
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

  if state.term then
    pcall(function() state.term:shutdown() end)
  end
  local Terminal = require("toggleterm.terminal").Terminal
  state.term = Terminal:new({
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
  state.term:open()
end, { buffer = bufnr, desc = "Run Rust test under cursor" })
