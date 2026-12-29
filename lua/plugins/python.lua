return {
  {
    "mfussenegger/nvim-dap",
    opts = function(_, opts)
      local odoo = require("config.odoo")
      opts.configurations = opts.configurations or {}
      opts.configurations.python = opts.configurations.python or {}

      local odoo_root = odoo.find_odoo_root()
      local python_path = "python3"
      local odoo_bin = nil
      local conf = nil
      local db = "odoo"
      if odoo_root then
        python_path = odoo.get_python(odoo_root)
        odoo_bin = odoo.get_odoo_bin(odoo_root)
        conf = odoo.get_conf(odoo_root)
        db = odoo.get_db(odoo_root)
      end

      local function is_odoo_root()
        local root = require("config.odoo").find_odoo_root()
        return root ~= nil
      end

      table.insert(opts.configurations.python, {
        type = "python",
        request = "launch",
        name = "Odoo: Run server",
        pythonPath = python_path,
        program = odoo_bin,
        args = conf and { "-c", conf, "--logfile", "", "-d", db, "-u", "all" } or nil,
        cwd = odoo_root,
        env = { GEVENT_SUPPORT = "True" },
        console = "integratedTerminal",
        justMyCode = false,
        preconditionFailMessage = function()
          return odoo_root and "" or "Odoo root not found. Open the Odoo project first."
        end,
      })
      table.insert(opts.configurations.python, {
        type = "python",
        request = "launch",
        name = "Odoo: Update current module",
        pythonPath = python_path,
        program = odoo_bin,
        args = function()
          local module = require("config.odoo").get_current_module() or vim.fn.input("Module name: ")
          return { "-c", conf, "--logfile", "", "-d", db, "-u", module }
        end,
        cwd = odoo_root,
        env = { GEVENT_SUPPORT = "True" },
        console = "integratedTerminal",
        justMyCode = false,
      })
      table.insert(opts.configurations.python, {
        type = "python",
        request = "launch",
        name = "Debug: current file",
        pythonPath = python_path,
        program = "${file}",
        console = "integratedTerminal",
      })
      if is_odoo_root() then
        table.insert(opts.configurations.python, {
          type = "python",
          request = "attach",
          name = "Odoo: Attach (repro)",
          connect = { host = "127.0.0.1", port = 5678 },
          pathMappings = { { localRoot = odoo_root, remoteRoot = odoo_root } },
          justMyCode = false,
        })
      end

      -- Use the actual debugpy adapter from the venv when possible, else Mason's.
      local venv_debugpy = odoo_root
          and vim.fs.joinpath(odoo.get_python(odoo_root):gsub("bin/python$", ""), "bin/debugpy-adapter")
        or ""
      if vim.fn.filereadable(venv_debugpy) == 1 then
        opts.adapters = opts.adapters or {}
        opts.adapters.python = {
          type = "executable",
          command = venv_debugpy,
          args = {},
        }
      end
      return opts
    end,
    config = function(_, opts)
      local dap = require("dap")
      for name, adapter in pairs(opts.adapters or {}) do
        dap.adapters[name] = adapter
      end
      for lang, cfgs in pairs(opts.configurations or {}) do
        dap.configurations[lang] = cfgs
      end
    end,
  },
  {
    "LazyVim/LazyVim",
    keys = {
      {
        "<leader>rp",
        function()
          local file = vim.fn.expand("%")
          if file == "" then
            vim.notify("No file to run", vim.log.levels.WARN)
            return
          end
          vim.cmd("write")
          local odoo = require("config.odoo")
          local root = odoo.find_odoo_root()
          local python = root and odoo.get_python(root) or "python3"
          odoo.open_term("py", { python, file }, { bang = true })
        end,
        desc = "Save and run current Python file",
      },
      {
        "<leader>ro",
        function()
          local odoo = require("config.odoo")
          local root = odoo.find_odoo_root()
          if not root then
            vim.notify("Odoo root not found", vim.log.levels.ERROR)
            return
          end
          local python = odoo.get_python(root)
          local bin = odoo.get_odoo_bin(root)
          local conf = odoo.get_conf(root)
          odoo.open_term(
            "odoo",
            odoo.run_with_tee({ python, bin, "-c", conf, "--logfile", "" }, odoo.get_logfile(root)),
            { cwd = root, env = { GEVENT_SUPPORT = "True" } }
          )
        end,
        desc = "Run Odoo server",
      },
      {
        "<leader>ru",
        function()
          local odoo = require("config.odoo")
          local root = odoo.find_odoo_root()
          if not root then
            vim.notify("Odoo root not found", vim.log.levels.ERROR)
            return
          end
          local module = odoo.get_current_module() or vim.fn.input("Module name: ")
          if module == "" then
            return
          end
          local python = odoo.get_python(root)
          local bin = odoo.get_odoo_bin(root)
          local conf = odoo.get_conf(root)
          local db = odoo.get_db(root)
          odoo.open_term(
            "odoo",
            odoo.run_with_tee({ python, bin, "-c", conf, "--logfile", "", "-d", db, "-u", module }, odoo.get_logfile(root)),
            { cwd = root, env = { GEVENT_SUPPORT = "True" } }
          )
        end,
        desc = "Odoo Update current module (-u)",
      },
      {
        "<leader>rua",
        function()
          local odoo = require("config.odoo")
          local root = odoo.find_odoo_root()
          if not root then
            vim.notify("Odoo root not found", vim.log.levels.ERROR)
            return
          end
          local python = odoo.get_python(root)
          local bin = odoo.get_odoo_bin(root)
          local conf = odoo.get_conf(root)
          local db = odoo.get_db(root)
          odoo.open_term(
            "odoo",
            odoo.run_with_tee({ python, bin, "-c", conf, "--logfile", "", "-d", db, "-u", "all" }, odoo.get_logfile(root)),
            { cwd = root, env = { GEVENT_SUPPORT = "True" } }
          )
        end,
        desc = "Odoo Update all modules (-u all)",
      },
      {
        "<leader>rk",
        function()
          require("config.odoo").close_term("odoo")
          vim.notify("Odoo terminal closed", vim.log.levels.INFO)
        end,
        desc = "Odoo Kill server",
      },
      {
        "<leader>rj",
        function()
          local odoo = require("config.odoo")
          local root = odoo.find_odoo_root()
          if not root then
            vim.notify("Odoo root not found", vim.log.levels.ERROR)
            return
          end
          local word = vim.fn.expand("<cword>"):match("^['\"](.+)['\"]$") or vim.fn.expand("<cword>")
          -- Strip quotes if we grabbed name='sale.order'
          word = word:gsub("^['\"]", ""):gsub("['\"]$", "")
          if word == "" then
            vim.notify("No model under cursor", vim.log.levels.WARN)
            return
          end
          local pattern = string.format("['\"]?%s['\"]?", vim.fn.escape(word, "[]()*.+"))
          Snacks.picker.grep({
            pattern = "_name%s*=%s*" .. pattern,
            dirs = odoo.get_addons_path(root),
            title = "Model: " .. word,
          })
        end,
        desc = "Odoo: Jump to model definition",
      },
    },
  },
}
