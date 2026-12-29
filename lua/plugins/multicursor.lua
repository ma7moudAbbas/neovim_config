return {
  "mg979/vim-visual-multi",
  branch = "master",
  event = "VeryLazy",
  init = function()
    vim.g.VM_default_mappings = 1
    vim.g.VM_maps = {
      ["Add Cursor Down"] = "<C-S-Down>",
      ["Add Cursor Up"] = "<C-S-Up>",
    }
  end,
}
