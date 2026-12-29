return {
  {
    "odoo/odoo-neovim",
    ft = { "python", "xml", "csv" },
    cmd = "OdooLs",
    opts = {
      cmd = { vim.fn.expand("~/.local/share/nvim/odoo/odoo_ls_server") },
      profile = "default",
    },
  },
}
