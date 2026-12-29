-- bootstrap lazy.nvim, LazyVim and your plugins
require("config.lazy")

-- Some spaces
vim.opt.expandtab = true
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.shiftwidth = 2

-- Integrate AI Assistant
vim.o.exrc = true
require('dap-python').setup('python')