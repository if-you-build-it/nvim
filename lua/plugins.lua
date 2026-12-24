-- --- Bootstrap lazy.nvim ---
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  -- Colorscheme (variants: catppuccin-latte, catppuccin-frappe, catppuccin-macchiato, catppuccin-mocha)
  {
    "catppuccin/nvim",
    name = "catppuccin",
    lazy = false,
    priority = 1000,
    config = function()
      require("catppuccin").setup({
        custom_highlights = function(colors)
          return {
            Visual = { bg = colors.lavender, fg = colors.crust, bold = true },
            VisualNOS = { bg = colors.lavender, fg = colors.crust, bold = true },
            VM_Extend = { bg = colors.lavender, fg = colors.crust, bold = true },
            VM_Cursor = { bg = colors.mauve, fg = colors.crust, bold = true },
            VM_Insert = { bg = colors.lavender, fg = colors.crust },
            VM_Mono = { bg = colors.peach, fg = colors.crust, bold = true },
            MultiCursor = { link = "VM_Cursor" },
            DiagnosticUnderlineError = { undercurl = true, sp = colors.red },
            DiagnosticUnderlineWarn = { undercurl = true, sp = colors.yellow },
            DiagnosticUnderlineInfo = { undercurl = true, sp = colors.sky },
            DiagnosticUnderlineHint = { undercurl = true, sp = colors.teal },
          }
        end,
      })
      pcall(vim.cmd.colorscheme, "catppuccin-mocha")
    end,
  },

  -- File explorer
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },
    config = function()
      require("neo-tree").setup({
        filesystem = {
          follow_current_file = { enabled = true },
          use_libuv_file_watcher = true,
          hijack_netrw_behavior = "open_default",
          filtered_items = {
            visible = true,
            hide_dotfiles = false,
            hide_gitignored = false,
          },
        },
        window = {
          mappings = {
            ["l"] = "open",
            ["h"] = "close_node",
          },
        },
      })
    end,
  },

  -- Fuzzy finder
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    opts = {
      picker = {
        sources = {
          files = { hidden = true },
          smart = { hidden = true },
          grep = { hidden = true },
        },
      },
    },
  },

  -- Surround
  "tpope/vim-surround",

  -- Multiple cursors
  {
    "mg979/vim-visual-multi",
    init = function()
      vim.g.VM_show_warnings = 0
      vim.g.VM_maps = {
        ["Find Under"] = "mc",
        ["Find Subword Under"] = "mc",
        ["Find Operator"] = "",
        ["Skip Region"] = "mx",
        ["Remove Region"] = "mp",
      }
    end,
  },

  -- Treesitter (syntax highlighting, code folding, text objects)
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      if vim.fn.executable("tree-sitter") == 1 then
        require("nvim-treesitter").install({
          "rust", "toml", "c_sharp", "xml", "lua", "vim", "vimdoc",
          "typescript", "tsx", "javascript",
          "markdown", "markdown_inline",
        })
      end
    end,
  },

  -- Toggle terminal
  {
    "akinsho/toggleterm.nvim",
    config = function()
      require("toggleterm").setup({
        direction = "float",
        float_opts = { border = "rounded" },
        auto_scroll = false,
      })
    end,
  },

  -- LSP server configs
  "neovim/nvim-lspconfig",

  -- Auto-completion
  {
    "hrsh7th/nvim-cmp",
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
      "hrsh7th/cmp-buffer",
      "hrsh7th/cmp-path",
    },
    config = function()
      local cmp = require("cmp")
      cmp.setup({
        snippet = {
          expand = function(args)
            vim.snippet.expand(args.body)
          end,
        },
        mapping = cmp.mapping.preset.insert({
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<C-e>"] = cmp.mapping.abort(),
          ["<CR>"] = cmp.mapping.confirm({ select = true }),
          ["<Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.confirm({ select = true })
            elseif vim.snippet.active({ direction = 1 }) then
              vim.snippet.jump(1)
            else
              fallback()
            end
          end, { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_prev_item()
            elseif vim.snippet.active({ direction = -1 }) then
              vim.snippet.jump(-1)
            else
              fallback()
            end
          end, { "i", "s" }),
        }),
        sources = cmp.config.sources({
          { name = "nvim_lsp" },
        }, {
          { name = "buffer" },
          { name = "path" },
        }),
      })
    end,
  },

  -- Auto-pair brackets/quotes (must load after cmp to hook confirm_done)
  {
    "windwp/nvim-autopairs",
    dependencies = { "hrsh7th/nvim-cmp" },
    config = function()
      local autopairs = require("nvim-autopairs")
      autopairs.setup({ check_ts = true })
      local ok_cmp_ap, cmp_ap = pcall(require, "nvim-autopairs.completion.cmp")
      if ok_cmp_ap then
        local ok_cmp, cmp = pcall(require, "cmp")
        if ok_cmp then
          cmp.event:on("confirm_done", cmp_ap.on_confirm_done())
        end
      end
    end,
  },

  -- Git diff viewer
  "sindrets/diffview.nvim",

  -- Git signs in gutter
  {
    "lewis6991/gitsigns.nvim",
    config = function()
      require("gitsigns").setup()
    end,
  },

  -- LSP call hierarchy viewer (telescope is here only for telescope-hierarchy)
  {
    "nvim-telescope/telescope.nvim",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "jmacadie/telescope-hierarchy.nvim",
    },
    cmd = "Telescope",
    config = function()
      require("telescope").load_extension("hierarchy")
    end,
  },

  -- Statusline
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      require("lualine").setup({
        options = {
          theme = "catppuccin-nvim",
        },
        sections = {
          lualine_c = { { "filename", path = 2 } },
          lualine_z = { "%l/%L" },
        },
      })
    end,
  },

  -- Markdown rendering
  {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
    ft = { "markdown" },
    opts = {},
  },

  -- .NET (solution/project management, Roslyn LSP, test runner, DAP integration)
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
            run_test_from_buffer = { lhs = "<leader>tr", desc = "Run test under cursor" },
            run_all_tests_from_buffer = { lhs = "<leader>tR", desc = "Run all tests in file" },
            debug_test_from_buffer = { lhs = "<leader>td", desc = "Debug test under cursor" },
            peek_stack_trace_from_buffer = { lhs = "<leader>tp", desc = "Peek test stack trace" },
            -- Inside the test runner window
            expand = { lhs = "l", desc = "Expand / toggle node" },
            collapse_all = { lhs = "h", desc = "Collapse node" },
            run = { lhs = "<CR>", desc = "Run selected test" },
            run_all = { lhs = "<leader>tR", desc = "Run all tests" },
            debug_test = { lhs = "<leader>td", desc = "Debug selected test" },
            peek_stacktrace = { lhs = "<leader>tp", desc = "Peek stack trace" },
            go_to_file = { lhs = "gd", desc = "Go to test file" },
          },
        },
      })
    end,
  },

  -- Debugging (DAP + UI)
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "rcarriga/nvim-dap-ui",
      "nvim-neotest/nvim-nio",
    },
    keys = {
      { "<leader>b", function() require("dap").toggle_breakpoint() end, desc = "Toggle breakpoint" },
      { "<leader>dd", function() require("dap").continue() end, desc = "Debug start/continue" },
      { "<leader>5", function() require("dap").continue() end, desc = "Debug continue" },
      { "<leader>6", function() require("dap").step_over() end, desc = "Debug step over" },
      { "<leader>7", function() require("dap").step_into() end, desc = "Debug step into" },
      { "<leader>8", function() require("dap").step_out() end, desc = "Debug step out" },
      { "<leader>dq", function() require("dap").terminate() end, desc = "Debug terminate" },
      { "<leader>du", function() require("dapui").toggle() end, desc = "Toggle debug UI" },
    },
    config = function()
      local dap = require("dap")
      local dapui = require("dapui")
      dapui.setup()

      dap.listeners.after.event_initialized["dapui_config"] = function() dapui.open() end
      dap.listeners.before.event_terminated["dapui_config"] = function() dapui.close() end
      dap.listeners.before.event_exited["dapui_config"] = function() dapui.close() end
    end,
  },
})

-- --- Plugin keymaps and config ---

vim.keymap.set("n", "<leader>e", function()
  require("neo-tree.command").execute({
    action = "focus",
    source = "filesystem",
    reveal = true,
    reveal_force_cwd = true,
  })
end, { desc = "Reveal in Neo-tree" })

-- Snacks picker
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

local function sync_project_root(filepath, force_open_neotree)
  if filepath == "" or filepath:sub(1, #projects_dir) ~= projects_dir then
    return
  end
  local root = find_project_root(filepath)
  if not root then return end

  local cwd = vim.fs.normalize(vim.fn.getcwd())
  local root_norm = vim.fs.normalize(root)
  if cwd == root_norm and not force_open_neotree then
    return
  end

  vim.cmd("cd " .. vim.fn.fnameescape(root_norm))
  vim.schedule(function()
    local neotree_open = false
    if package.loaded["neo-tree.sources.manager"] then
      local state = require("neo-tree.sources.manager").get_state("filesystem")
      neotree_open = state ~= nil and state.winid ~= nil and vim.api.nvim_win_is_valid(state.winid)
    end
    if force_open_neotree or neotree_open then
      require("neo-tree.command").execute({
        action = "show",
        source = "filesystem",
        dir = root_norm,
        reveal_file = filepath,
        reveal_force_cwd = true,
      })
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

vim.keymap.set("n", "<leader>ci", "<cmd>Telescope hierarchy incoming_calls<cr>", { desc = "Incoming calls" })
vim.keymap.set("n", "<leader>co", "<cmd>Telescope hierarchy outgoing_calls<cr>", { desc = "Outgoing calls" })

-- Enable treesitter highlighting for supported filetypes
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("UserTreesitter", { clear = true }),
  pattern = {
    "rust", "toml", "cs", "xml", "lua", "vim", "markdown",
    "typescript", "typescriptreact", "javascript", "javascriptreact",
  },
  callback = function(args)
    pcall(vim.treesitter.start, args.buf)
  end,
})
