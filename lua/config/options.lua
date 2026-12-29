-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
-- Stop double line when using Enter in insert mode
vim.opt.formatoptions:remove({ "r", "o" })
-- Use basedpyright instead of pyright (set before the python extra loads)
vim.g.lazyvim_python_lsp = "basedpyright"

-- Desaple swap file
vim.opt.swapfile = false
