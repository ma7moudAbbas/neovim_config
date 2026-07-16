return {
  {
    "L3MON4D3/LuaSnip",
    opts = function(_, opts)
      -- Load standard VS Code style snippets from your custom folder
      require("luasnip.loaders.from_vscode").lazy_load({
        paths = { vim.fn.stdpath("config") .. "/snippets" },
      })
    end,
  },
}
