return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        basedpyright = {
          settings = {
            pyright = {
              extraPaths = {
                "~/odoo/17.0",
                "~/odoo/17.0/addons",
                "./custom_addons",
              },
            },
          },
        },
      },
    },
  },
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      vim.list_extend(opts.ensure_installed, {
        "ruff",
        "debugpy",
      })
    end,
  },
}
