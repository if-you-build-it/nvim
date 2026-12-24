-- --- Leader keys (must be set before keymaps and plugins) ---
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.keymap.set("n", "<Space>", "<Nop>", { silent = true })

-- --- General settings ---
vim.o.showmode = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.number = true
vim.o.cursorline = true
vim.o.signcolumn = "yes"
vim.o.scrolloff = 5
vim.o.autoread = true
vim.o.undofile = true
vim.o.expandtab = true
vim.o.shiftwidth = 4
vim.o.tabstop = 4
vim.o.softtabstop = 4

vim.o.title = true
vim.o.titlestring = "%{fnamemodify(getcwd(), ':t')}"

local user_augroup = vim.api.nvim_create_augroup("UserConfig", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
  group = user_augroup,
  pattern = { "typescript", "typescriptreact", "javascript", "javascriptreact", "lua" },
  callback = function()
    vim.bo.expandtab = true
    vim.bo.shiftwidth = 2
    vim.bo.tabstop = 2
    vim.bo.softtabstop = 2
  end,
})

local function auto_save(buf)
  if
    not vim.api.nvim_buf_is_valid(buf)
    or not vim.bo[buf].modified
    or not vim.bo[buf].modifiable
    or vim.bo[buf].readonly
    or vim.b[buf].visual_multi
    or vim.bo[buf].buftype ~= ""
    or vim.tbl_contains({ "gitcommit", "gitrebase" }, vim.bo[buf].filetype)
    or vim.api.nvim_buf_get_name(buf) == ""
  then
    return
  end
  vim.api.nvim_buf_call(buf, function()
    vim.cmd("silent! write")
  end)
end

local save_timer = vim.uv.new_timer()

vim.api.nvim_create_autocmd({ "InsertLeave", "TextChanged" }, {
  group = user_augroup,
  callback = function(ev)
    local buf = ev.buf
    save_timer:stop()
    save_timer:start(500, 0, vim.schedule_wrap(function()
      if vim.fn.mode() == "n" then
        auto_save(buf)
      end
    end))
  end,
})

vim.api.nvim_create_autocmd({ "BufLeave", "FocusLost" }, {
  group = user_augroup,
  nested = true,
  callback = function(ev)
    save_timer:stop()
    auto_save(ev.buf)
  end,
})

vim.api.nvim_create_autocmd("FileChangedShell", {
  group = user_augroup,
  callback = function(ev)
    if vim.v.fcs_reason == "deleted" and not vim.bo[ev.buf].modified then
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(ev.buf) and not vim.bo[ev.buf].modified
          and not vim.uv.fs_stat(vim.api.nvim_buf_get_name(ev.buf)) then
          Snacks.bufdelete(ev.buf)
        end
      end)
    else
      vim.v.fcs_choice = "ask"
    end
  end,
})

vim.api.nvim_create_autocmd("TextYankPost", {
  group = user_augroup,
  callback = function()
    vim.hl.hl_op({ timeout = 100 })
  end,
})

-- --- Pure vim mappings (from .ideavimrc) ---
vim.keymap.set("n", "U", "<C-r>")
vim.keymap.set({ "n", "x" }, "L", "$")
vim.keymap.set({ "n", "x" }, "H", "^")
vim.keymap.set({ "n", "x" }, "J", "5j")
vim.keymap.set({ "n", "x" }, "K", "5k")
vim.keymap.set({ "n", "x" }, "<leader>p", '"0p')
vim.keymap.set({ "n", "x" }, "<leader>P", '"0P')
vim.keymap.set("x", "y", "ygv<Esc>")
vim.keymap.set("x", "<leader>c", '"+y')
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
  local had_tree = false
  if package.loaded["neo-tree.sources.manager"] then
    local state = require("neo-tree.sources.manager").get_state("filesystem")
    had_tree = state ~= nil and state.winid ~= nil and vim.api.nvim_win_is_valid(state.winid)
  end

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
  table.insert(body, had_tree and 'pcall(vim.cmd, "Neotree show")' or 'pcall(vim.cmd, "Neotree close")')

  vim.cmd("silent! wall")
  vim.cmd("restart! +qall! lua vim.schedule(function() " .. table.concat(body, "; ") .. " end)")
end, { desc = "Restart Neovim on current file" })

-- --- Diffview ---
vim.keymap.set("n", "<leader>dv", "<cmd>DiffviewOpen<cr>", { desc = "Diffview open" })
vim.keymap.set("n", "<leader>dc", "<cmd>DiffviewClose<cr>", { desc = "Diffview close" })
vim.keymap.set("n", "<leader>dh", "<cmd>DiffviewFileHistory %<cr>", { desc = "Diffview file history" })

-- --- LSP mappings (set on attach, see lua/lsp.lua) ---

-- --- Terminal ---
vim.keymap.set({ "n", "t" }, "<leader>gt", "<cmd>ToggleTerm<cr>", { desc = "Toggle terminal" })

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

-- --- Load modules ---
require("plugins")
require("lsp")
