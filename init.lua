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

local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")

local function auto_save(buf)
  if
    not vim.api.nvim_buf_is_valid(buf)
    or not vim.bo[buf].modified
    or not vim.bo[buf].modifiable
    or vim.bo[buf].readonly
    or #vim.api.nvim_buf_get_extmarks(buf, mc_ns, 0, -1, { limit = 1 }) > 0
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

-- --- Load modules ---
require("keymaps")
require("plugins")
require("lsp")
