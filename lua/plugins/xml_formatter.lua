return {
  {
    "stevearc/conform.nvim",
    opts = function(_, opts)
      opts.formatters_by_ft = opts.formatters_by_ft or {}
      -- Use xmllint for XML: dependency-free, installed on every Linux box.
      -- (Prettier aggressively reflows Odoo view attributes; xmllint just
      --  pretty-prints and keeps Odoo's attribute layout intact.)
      opts.formatters_by_ft.xml = { "xmllint" }
      opts.formatters = opts.formatters or {}
      opts.formatters.xmllint = {
        command = "xmllint",
        args = { "--format", "-" },
        stdin = true,
      }
      return opts
    end,
  },
}