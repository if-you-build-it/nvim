-- --- Central keymaps & shared key conventions ---

local M = {}

-- Shared cross-language key conventions (consumed by lua/lang/*.lua)
M.keys = {
  test_run = "<leader>tr",
  test_all = "<leader>tR",
  test_debug = "<leader>td",
  test_peek = "<leader>tp",
}

-- --- Pure Vim mappings (from .ideavimrc) ---
vim.keymap.set("n", "U", "<C-r>")
vim.keymap.set({ "n", "x" }, "L", "$")
vim.keymap.set({ "n", "x" }, "H", "^")
vim.keymap.set({ "n", "x" }, "J", "5j")
vim.keymap.set({ "n", "x" }, "K", "5k")
vim.keymap.set({ "n", "x" }, "<leader>p", '"0p')
vim.keymap.set({ "n", "x" }, "<leader>P", '"0P')
vim.keymap.set("x", "y", "ygv<Esc>")
vim.keymap.set("x", "<leader>c", '"+y')

local function copy_path(modifier)
  local path = vim.fn.expand(modifier)
  if path == "" then return end
  vim.fn.setreg("+", path)
  vim.notify("Copied: " .. path)
end

vim.keymap.set("n", "<leader>cp", function() copy_path("%") end, { desc = "Copy relative file path" })
vim.keymap.set("n", "<leader>cP", function() copy_path("%:p") end, { desc = "Copy full file path" })

vim.keymap.set("n", "<Esc>", function()
  local closed = false
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.w[win].lsp_floating_bufnr ~= nil then
      pcall(vim.api.nvim_win_close, win, true)
      closed = true
    end
  end
  if not closed then
    vim.cmd("nohlsearch")
  end
end, { silent = true, desc = "Close LSP floats or clear search highlight" })

vim.keymap.set("n", "ZR", function()
  local had_tree = #Snacks.picker.get({ source = "explorer" }) > 0

  local file = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
  local pos = vim.api.nvim_win_get_cursor(0)
  local body = {
    ("vim.cmd.cd(%q)"):format(vim.fn.getcwd()),
    'if vim.bo.buftype ~= "" then for _, w in ipairs(vim.api.nvim_list_wins()) do if vim.bo[vim.api.nvim_win_get_buf(w)].buftype == "" then vim.api.nvim_set_current_win(w); break end end end',
  }
  if file ~= "" then
    table.insert(body, ("vim.cmd.edit(%q)"):format(file))
    table.insert(body, ("pcall(vim.api.nvim_win_set_cursor, 0, {%d, %d})"):format(pos[1], pos[2]))
  end
  if had_tree then
    table.insert(body, "pcall(function() Snacks.explorer.open({ enter = false }) end)")
  else
    table.insert(body, 'pcall(function() for _, p in ipairs(Snacks.picker.get({ source = "explorer" })) do p:close() end end)')
  end

  vim.cmd("silent! wall")
  vim.cmd("restart! +qall! lua vim.schedule(function() " .. table.concat(body, "; ") .. " end)")
end, { desc = "Restart Neovim on current file" })

-- --- Explorer & pickers (Snacks) ---
vim.keymap.set("n", "<leader>e", function()
  local explorer = Snacks.picker.get({ source = "explorer" })[1]
  if explorer and explorer:is_focused() then
    return
  end
  explorer = Snacks.explorer.reveal()
  if explorer then
    explorer:focus("list")
  end
end, { desc = "Reveal in explorer" })

local noise_excludes = {
  "**/test/**",
  "**/tests/**",
  "**/*Test/**",
  "**/*Tests/**",
  "**/*Test.*/**",
  "**/*Tests.*/**",
  "**/*_test.rs",
  "**/benches/**",
  "**/mock_*",
  "**/mocks/**",
  "**/mock/**",
}

vim.keymap.set("n", "<leader>ff", function()
  Snacks.picker.files({ matcher = { frecency = true, sort_empty = true } })
end, { desc = "Find files" })
vim.keymap.set("n", "<leader>fF", function()
  Snacks.picker.files({ exclude = noise_excludes, matcher = { frecency = true, sort_empty = true } })
end, { desc = "Find files (no tests/mocks)" })
vim.keymap.set("n", "<leader>fs", function()
  local alt = vim.fn.bufnr("#")
  Snacks.picker.buffers({
    current = false,
    finder = function(opts, ctx)
      local items = require("snacks.picker.source.buffers").buffers(opts, ctx)
      table.sort(items, function(a, b)
        if a.buf == b.buf then return false end
        if a.buf == alt then return true end
        if b.buf == alt then return false end
        if a.info.lastused ~= b.info.lastused then
          return a.info.lastused > b.info.lastused
        end
        return a.buf > b.buf
      end)
      return items
    end,
  })
end, { desc = "Find buffers" })
vim.keymap.set("n", "<leader>fg", function() Snacks.picker.grep() end, { desc = "Live grep" })
vim.keymap.set("n", "<leader>fG", function()
  Snacks.picker.grep({ exclude = noise_excludes })
end, { desc = "Live grep (no tests/mocks)" })

local function is_sln_marker(name)
  return name:match("%.slnx?$") ~= nil
end

local project_fallback_markers = {
  ["Cargo.toml"] = true,
  ["package.json"] = true,
  ["tsconfig.json"] = true,
  ["jsconfig.json"] = true,
}

local function is_project_fallback_marker(name)
  return project_fallback_markers[name] or name:match("%.csproj$") ~= nil
end

local function find_project_root(filepath)
  return vim.fs.root(filepath, ".git")
    or vim.fs.root(filepath, is_sln_marker)
    or vim.fs.root(filepath, is_project_fallback_marker)
end

local projects_dir = vim.fs.normalize(vim.fn.expand("~/Projects")) .. "/"

local function sync_project_root(filepath, force_open_explorer)
  if filepath == "" or filepath:sub(1, #projects_dir) ~= projects_dir then
    return
  end
  local root = find_project_root(filepath)
  if not root then return end

  local cwd = vim.fs.normalize(vim.fn.getcwd())
  local root_norm = vim.fs.normalize(root)
  if cwd == root_norm and not force_open_explorer then
    return
  end

  vim.cmd("cd " .. vim.fn.fnameescape(root_norm))
  vim.schedule(function()
    local explorer = Snacks.picker.get({ source = "explorer" })[1]
    if explorer then
      if explorer:cwd() ~= root_norm then
        explorer:set_cwd(root_norm)
      end
      Snacks.explorer.reveal({ file = filepath })
    elseif force_open_explorer then
      Snacks.explorer.open({ cwd = root_norm, enter = false })
    end
  end)
end

vim.api.nvim_create_autocmd("BufEnter", {
  group = vim.api.nvim_create_augroup("UserProjectRoot", { clear = true }),
  callback = function(ev)
    if vim.bo[ev.buf].buftype ~= "" then return end
    local filepath = vim.fs.normalize(vim.api.nvim_buf_get_name(ev.buf))
    sync_project_root(filepath, false)
  end,
})

local function find_in_projects(opts)
  opts = opts or {}
  opts.cwd = vim.fn.expand("~/Projects")
  opts.confirm = function(picker, item)
    picker:close()
    if not item then return end
    local filepath = vim.fs.normalize(opts.cwd .. "/" .. item.file)
    vim.cmd("edit " .. vim.fn.fnameescape(filepath))
    sync_project_root(filepath, true)
  end
  Snacks.picker.files(opts)
end

vim.keymap.set("n", "<leader>fp", function() find_in_projects() end, { desc = "Find in ~/Projects" })
vim.keymap.set("n", "<leader>fP", function()
  find_in_projects({ exclude = noise_excludes })
end, { desc = "Find in ~/Projects (no tests/mocks)" })

-- --- LSP mappings (set on attach) ---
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

vim.keymap.set("n", "<leader>ci", "<cmd>Telescope hierarchy incoming_calls<cr>", { desc = "Incoming calls" })
vim.keymap.set("n", "<leader>co", "<cmd>Telescope hierarchy outgoing_calls<cr>", { desc = "Outgoing calls" })

-- --- Git & Diffview ---
vim.keymap.set("n", "<leader>dv", "<cmd>DiffviewOpen<cr>", { desc = "Diffview open" })
vim.keymap.set("n", "<leader>dc", "<cmd>DiffviewClose<cr>", { desc = "Diffview close" })
vim.keymap.set("n", "<leader>dh", "<cmd>DiffviewFileHistory %<cr>", { desc = "Diffview file history" })

local lazygit_term
vim.keymap.set("n", "<leader>gg", function()
  if not lazygit_term then
    local Terminal = require("toggleterm.terminal").Terminal
    lazygit_term = Terminal:new({
      cmd = "lazygit",
      hidden = true,
      direction = "float",
      float_opts = {
        width = function() return vim.o.columns end,
        height = function() return vim.o.lines end,
        border = "none",
      },
    })
  end
  lazygit_term:toggle()
end, { desc = "LazyGit" })

-- --- Terminal ---
vim.keymap.set({ "n", "t" }, "<leader>gt", "<cmd>ToggleTerm<cr>", { desc = "Toggle terminal" })

-- --- Debugging (lazy.nvim keys spec for nvim-dap) ---
M.dap = {
  { "<leader>b", function() require("dap").toggle_breakpoint() end, desc = "Toggle breakpoint" },
  { "<leader>dd", function() require("dap").continue() end, desc = "Debug start/continue" },
  { "<leader>5", function() require("dap").continue() end, desc = "Debug continue" },
  { "<leader>6", function() require("dap").step_over() end, desc = "Debug step over" },
  { "<leader>7", function() require("dap").step_into() end, desc = "Debug step into" },
  { "<leader>8", function() require("dap").step_out() end, desc = "Debug step out" },
  { "<leader>dq", function() require("dap").terminate() end, desc = "Debug terminate" },
  { "<leader>du", function() require("dapui").toggle() end, desc = "Toggle debug UI" },
}

return M
