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
            MCursor = { bg = colors.mauve, fg = colors.crust, bold = true },
            MCursorVisual = { bg = colors.lavender, fg = colors.crust, bold = true },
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

  -- File explorer & fuzzy finder
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    opts = {
      explorer = {
        replace_netrw = true,
      },
      picker = {
        sources = {
          explorer = {
            hidden = true,
            ignored = true,
            actions = {
              focus_main = function(picker)
                if picker.main and vim.api.nvim_win_is_valid(picker.main) then
                  vim.api.nvim_set_current_win(picker.main)
                else
                  vim.cmd("wincmd p")
                end
              end,
            },
            win = {
              list = {
                keys = {
                  ["<Esc>"] = "focus_main",
                },
              },
              input = {
                keys = {
                  ["<Esc>"] = "focus_main",
                },
              },
            },
          },
          files = { hidden = true },
          smart = { hidden = true },
          grep = { hidden = true },
        },
      },
    },
  },

  -- Surround
  "tpope/vim-surround",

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

  -- Git diff & merge viewer (IntelliJ-style)
  {
    "CoreyKaylor/diffbandit.nvim",
    cmd = { "DiffBandit", "DiffBanditLaunch" },
    opts = {
      actions = {
        keys = {
          toggle_stage = "<CR>", -- avoid clashing with <Space> leader
        },
      },
      git = {
        log_keys = {
          focus_dock = "gl", -- avoid clashing with L ($)
        },
        panel = {
          keys = {
            toggle_stage = "s", -- avoid clashing with <Space> leader (<CR> focuses diff)
            toggle_amend = "A",
            scroll_diff_down = "<C-d>", -- avoid clashing with J (5j)
            scroll_diff_up = "<C-u>", -- avoid clashing with K (5k)
            open_log = "gl", -- avoid clashing with L ($)
          },
        },
      },
      folder = {
        keys = {
          toggle_expand = "<Tab>", -- avoid clashing with <Space> leader
        },
      },
    },
  },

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

  -- Language-specific configs (lua/lang/*.lua)
  { import = "lang" },

  -- Debugging (DAP + UI)
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "rcarriga/nvim-dap-ui",
      "nvim-neotest/nvim-nio",
    },
    keys = require("keymaps").dap,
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
