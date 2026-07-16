-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
-- Stop double line when using Enter in insert mode
vim.opt.formatoptions:remove({ "r", "o" })
-- Disable minipairs_disable
vim.g.minipairs_disable = true
