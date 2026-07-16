return {
  {
    "stevearc/conform.nvim",
    opts = function(_, opts)
      -- Force conform to use xmlformatter or prettier for XML files
      opts.formatters_by_ft = opts.formatters_by_ft or {}

      -- Option A: If you installed xmlformatter in Mason
      opts.formatters_by_ft.xml = { "xmlformat" }

      -- Option B: If you prefer Prettier, uncomment the line below instead:
      -- opts.formatters_by_ft.xml = { "prettier" }
    end,
  },
}
