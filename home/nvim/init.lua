-- nixCats 只负责把插件和 LSP 放进 runtimepath / PATH；
-- 这里就是普通的 Neovim Lua 配置。

vim.g.mapleader = " "
vim.g.maplocalleader = " "

local opt = vim.opt
opt.number = true
opt.relativenumber = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.softtabstop = 2
opt.expandtab = true
opt.smartindent = true
opt.termguicolors = true
opt.mouse = "a"
opt.clipboard = "unnamedplus"
opt.undofile = true
opt.ignorecase = true
opt.smartcase = true
opt.signcolumn = "yes"
opt.updatetime = 250
opt.splitright = true
opt.splitbelow = true
opt.scrolloff = 8
opt.wrap = false
opt.list = true
opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

-- 关闭 netrw，交给 oil.nvim。
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- 配色
local ok_catppuccin, catppuccin = pcall(require, "catppuccin")
if ok_catppuccin then
  catppuccin.setup({ flavour = "mocha" })
  vim.cmd.colorscheme("catppuccin")
end

-- 状态栏
local ok_lualine, lualine = pcall(require, "lualine")
if ok_lualine then
  lualine.setup({ options = { theme = "catppuccin" } })
end

-- treesitter：不同版本 API 略有差异，失败时不影响启动。
pcall(function()
  require("nvim-treesitter.configs").setup({
    highlight = { enable = true },
    indent = { enable = true },
  })
end)

-- 文件搜索
local ok_telescope, telescope = pcall(require, "telescope")
if ok_telescope then
  telescope.setup({})
  local map = vim.keymap.set
  map("n", "<leader>ff", "<cmd>Telescope find_files<cr>", { desc = "Find files" })
  map("n", "<leader>fg", "<cmd>Telescope live_grep<cr>", { desc = "Live grep" })
  map("n", "<leader>fb", "<cmd>Telescope buffers<cr>", { desc = "Buffers" })
  map("n", "<leader>fh", "<cmd>Telescope help_tags<cr>", { desc = "Help" })
end

-- 文件管理
local ok_oil, oil = pcall(require, "oil")
if ok_oil then
  oil.setup({})
  vim.keymap.set("n", "-", "<cmd>Oil<cr>", { desc = "Open parent directory" })
end

-- Git 标记
local ok_gitsigns, gitsigns = pcall(require, "gitsigns")
if ok_gitsigns then
  gitsigns.setup({})
  vim.keymap.set("n", "]h", gitsigns.next_hunk, { desc = "Next hunk" })
  vim.keymap.set("n", "[h", gitsigns.prev_hunk, { desc = "Previous hunk" })
end

-- 其他界面插件
pcall(function() require("which-key").setup({}) end)
pcall(function() require("ibl").setup({}) end)
pcall(function() require("Comment").setup() end)
pcall(function() require("nvim-autopairs").setup({}) end)

-- 补全
local ok_blink, blink = pcall(require, "blink.cmp")
if ok_blink then
  blink.setup({ keymap = { preset = "default" } })
end

-- LSP
local capabilities = vim.lsp.protocol.make_client_capabilities()
if ok_blink and blink.get_lsp_capabilities then
  capabilities = blink.get_lsp_capabilities(capabilities)
end

-- Neovim 0.11+ 的原生 LSP 配置接口；nvim-lspconfig 只提供 server 定义。
local servers = {
  nixd = {},
  lua_ls = {
    settings = {
      Lua = {
        workspace = { checkThirdParty = false },
        telemetry = { enable = false },
      },
    },
  },
  bashls = {},
}

for name, config in pairs(servers) do
  config.capabilities = capabilities
  vim.lsp.config(name, config)
end
vim.lsp.enable({ "nixd", "lua_ls", "bashls" })

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(event)
    local map = function(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = event.buf, desc = desc })
    end
    map("n", "gd", vim.lsp.buf.definition, "Go to definition")
    map("n", "gr", vim.lsp.buf.references, "References")
    map("n", "K", vim.lsp.buf.hover, "Hover")
    map("n", "<leader>rn", vim.lsp.buf.rename, "Rename")
    map("n", "<leader>ca", vim.lsp.buf.code_action, "Code action")
    map("n", "[d", vim.diagnostic.goto_prev, "Previous diagnostic")
    map("n", "]d", vim.diagnostic.goto_next, "Next diagnostic")
  end,
})

vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
})

-- 复制时短暂高亮
vim.api.nvim_create_autocmd("TextYankPost", {
  callback = function()
    vim.highlight.on_yank({ higroup = "IncSearch", timeout = 120 })
  end,
})
