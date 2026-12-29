return {
  {
    "monkoose/neocodeium",
    event = "VeryLazy",
    opts = {},
    config = function(_, opts)
      local neocodeium = require("neocodeium")

      neocodeium.setup(opts)

      -- Accept suggestion
      vim.keymap.set("i", "<A-f>", function()
        neocodeium.accept()
      end)

      -- Accept one word
      vim.keymap.set("i", "<A-w>", function()
        neocodeium.accept_word()
      end)

      -- Accept one line
      vim.keymap.set("i", "<A-a>", function()
        neocodeium.accept_line()
      end)

      -- Show/cycle suggestions
      vim.keymap.set("i", "<A-e>", function()
        neocodeium.cycle_or_complete()
      end)

      -- Previous suggestion
      vim.keymap.set("i", "<A-r>", function()
        neocodeium.cycle_or_complete(-1)
      end)

      -- Clear suggestion
      vim.keymap.set("i", "<A-c>", function()
        neocodeium.clear()
      end)
    end,
  },
}
