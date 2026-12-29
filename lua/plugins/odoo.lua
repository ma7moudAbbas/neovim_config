return {
  {
    "LazyVim/LazyVim",
    keys = {
      { "<leader>od", "<cmd>OdooDebug<CR>", ft = { "python", "xml" }, desc = "Odoo: Debug test under cursor" },
      { "<leader>ot", "<cmd>OdooTest<CR>", ft = { "python", "xml" }, desc = "Odoo: Run tests" },
      { "<leader>os", "<cmd>OdooShell<CR>", ft = { "python", "xml" }, desc = "Odoo: Shell" },
      { "<leader>oc", "<cmd>OdooScaffold<CR>", ft = { "python", "xml" }, desc = "Odoo: Scaffold" },
      { "<leader>ol", "<cmd>OdooLog<CR>", ft = { "python", "xml" }, desc = "Odoo: Tail log" },
    },
    init = function()
      local odoo = require "config.odoo"

      vim.api.nvim_create_user_command("OdooTest", function(info)
        local args = vim.split(info.args or "", "%s+", { trimempty = true })
        local root = odoo.find_odoo_root()
        if not root then
          vim.notify("Odoo root not found (no odoo-bin)", vim.log.levels.ERROR)
          return
        end

        local python = odoo.get_python(root)
        local bin = odoo.get_odoo_bin(root)
        local conf = odoo.get_conf(root)
        local db = odoo.get_db(root)

        -- Prefer an explicit module, then the module of the buffer under cursor
        local module = args[1] or odoo.get_current_module()
        if not module then
          module = vim.fn.input("Module name: ")
        end
        if module == "" then
          return
        end

        local test_at_cursor = odoo.get_test_at_cursor()
        local tags = "/" .. module
        if test_at_cursor and test_at_cursor.class then
          tags = tags .. ":" .. test_at_cursor.class
          if test_at_cursor.method then
            tags = tags .. "." .. test_at_cursor.method
          end
        end

        odoo.open_term("odoo_test", {
          python, bin, "-c", conf, "-d", db,
          "--logfile", "",
          "--test-tags", tags, "-u", module,
          "--stop-after-init",
        })
      end, { nargs = "*", desc = "Run Odoo tests (optionally <module>)" })

      vim.api.nvim_create_user_command("OdooShell", function()
        local root = odoo.find_odoo_root()
        if not root then
          return vim.notify("Odoo root not found", vim.log.levels.ERROR)
        end
        local python = odoo.get_python(root)
        local bin = odoo.get_odoo_bin(root)
        local conf = odoo.get_conf(root)
        odoo.open_term("odoo_shell", { python, bin, "shell", "-c", conf, "--logfile", "" })
      end, { desc = "Open Odoo shell" })

      vim.api.nvim_create_user_command("OdooScaffold", function(info)
        local root = odoo.find_odoo_root()
        if not root then
          return vim.notify("Odoo root not found", vim.log.levels.ERROR)
        end
        local name = vim.trim(info.args or "")
        if name == "" then
          name = vim.fn.input("Module name: ")
        end
        if name == "" then
          return
        end
        local dest = odoo.get_module_dir(root)
        local python = odoo.get_python(root)
        local bin = odoo.get_odoo_bin(root)
        odoo.open_term("odoo_scaffold", { python, bin, "scaffold", name, dest })
      end, { nargs = "?", desc = "Scaffold Odoo module into custom addons dir" })

      vim.api.nvim_create_user_command("OdooLog", function(info)
        local root = odoo.find_odoo_root()
        if not root then
          return vim.notify("Odoo root not found", vim.log.levels.ERROR)
        end
        local logfile = vim.g.odoo_log_file
        if not logfile or logfile == "" then
          logfile = odoo.get_logfile(root)
        end
        -- Allow a grep filter: :OdooLog <pattern>
        local filter = vim.trim(info.args or "")
        local cmd = { "tail", "-f", "-n", "200", logfile }
        if filter ~= "" then
          cmd = {
            "bash",
            "-c",
            string.format(
              "tail -f -n 200 %s | grep --line-buffered %s",
              vim.fn.shellescape(logfile),
              vim.fn.shellescape(filter)
            ),
          }
        end
        odoo.open_term("odoo_log", cmd)
      end, { nargs = "?", desc = "Tail Odoo log (optional grep filter)", complete = "file" })

      -- Debug an Odoo test (needs nvim-dap + debugpy from the lang.python/dap extras)
      vim.api.nvim_create_user_command("OdooDebug", function(info)
        local dap = require "dap"
        local args = vim.split(info.args or "", "%s+", { trimempty = true })
        local root = odoo.find_odoo_root()
        if not root then
          return vim.notify("Odoo root not found", vim.log.levels.ERROR)
        end
        local module = args[1] or odoo.get_current_module()
        if not module then
          module = vim.fn.input("Module name: ")
        end
        if module == "" then
          return
        end

        local test_at_cursor = odoo.get_test_at_cursor()
        local tags = "/" .. module
        if test_at_cursor and test_at_cursor.class then
          tags = tags .. ":" .. test_at_cursor.class
          if test_at_cursor.method then
            tags = tags .. "." .. test_at_cursor.method
          end
        end

        if not dap.adapters.python then
          vim.notify("Python debug adapter not configured. Run :Lazy to install DAP extras.", vim.log.levels.WARN)
          return
        end
        dap.run({
          type = "python",
          request = "launch",
          name = "Odoo: Debug Test " .. module,
          pythonPath = odoo.get_python(root),
          program = odoo.get_odoo_bin(root),
          args = {
            "-c", odoo.get_conf(root),
            "-d", odoo.get_db(root),
            "--logfile", "",
            "--test-tags", tags,
            "-u", module,
            "--stop-after-init",
          },
          cwd = root,
          env = { GEVENT_SUPPORT = "True" },
          console = "integratedTerminal",
          justMyCode = false,
        })
      end, { nargs = "*", desc = "Debug Odoo test under cursor (optionally <module>)" })
    end,
  },
}