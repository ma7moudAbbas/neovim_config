return {
  {
    "LazyVim/LazyVim",
    init = function()
      local Path = require "plenary.path"

      local function find_odoo_root()
        local candidates = {
          vim.fn.getcwd(),
          vim.fn.expand "~",
          "/media/mahmoud/data1/odoo",
        }
        for _, dir in ipairs(candidates) do
          local odoo_bin = Path:new(dir):joinpath("odoo-bin")
          if odoo_bin:exists() then return dir end
        end
        return nil
      end

      local function run_odoo_tests(opts)
        opts = opts or {}
        local root = find_odoo_root()
        if not root then
          vim.notify("Odoo root not found (no odoo-bin)", vim.log.levels.ERROR)
          return
        end
        local module = opts.module or vim.fn.input("Module name: ")
        if module == "" then return end
        local db = opts.db or "test_db"
        local extra = opts.extra or ""
        local cmd = string.format(
          "cd %s && python odoo-bin -c odoo.conf -d %s --test-tags /%s -i %s %s",
          root, db, module, module, extra
        )
        vim.cmd("terminal " .. cmd)
      end

      local function odoo_shell()
        local root = find_odoo_root()
        if not root then return vim.notify("Odoo root not found", vim.log.levels.ERROR) end
        vim.cmd("terminal cd " .. root .. " && python odoo-bin shell -c odoo.conf")
      end

      local function odoo_scaffold()
        local root = find_odoo_root()
        if not root then return vim.notify("Odoo root not found", vim.log.levels.ERROR) end
        local name = vim.fn.input("Module name: ")
        if name == "" then return end
        local dest = vim.fn.input("Destination (default: odoo/custom_addons): ")
        if dest == "" then dest = "odoo/custom_addons" end
        vim.cmd("terminal cd " .. root .. " && python odoo-bin scaffold " .. name .. " " .. dest)
      end

      vim.api.nvim_create_user_command("OdooTest", function(info)
        run_odoo_tests { module = info.args }
      end, { nargs = "?", desc = "Run Odoo tests" })
      vim.api.nvim_create_user_command("OdooShell", odoo_shell, { desc = "Open Odoo shell" })
      vim.api.nvim_create_user_command("OdooScaffold", odoo_scaffold, { desc = "Scaffold Odoo module" })

      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "python", "xml" },
        callback = function()
          vim.keymap.set("n", "<leader>ot", ":OdooTest<Space>", { buffer = true, desc = "Odoo: Run tests" })
          vim.keymap.set("n", "<leader>os", ":OdooShell<CR>", { buffer = true, desc = "Odoo: Shell" })
          vim.keymap.set("n", "<leader>oc", ":OdooScaffold<CR>", { buffer = true, desc = "Odoo: Scaffold" })
        end,
      })
    end,
  },
}
