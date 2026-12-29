return {
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      local odoo = require("config.odoo")
      local odoo_root = odoo.find_odoo_root()

      local extra_paths = {}
      local python_path = "python3"

      if odoo_root then
        local addons = odoo.get_addons_path(odoo_root)
        for _, p in ipairs(addons) do
          extra_paths[#extra_paths + 1] = p
        end
        python_path = odoo.get_python(odoo_root)
        -- The Odoo framework source root (contains the `odoo/` package and
        -- the built-in `addons/`). Acts as a source fallback for anything the
        -- stubs don't cover (e.g. odoo.addons.base.*).
        if vim.fn.isdirectory(odoo_root .. "/odoo/odoo") == 1 then
          extra_paths[#extra_paths + 1] = odoo_root .. "/odoo"
        end
      end

      local function find_stub_path()
        local candidates = {}

        for _, value in ipairs({
          vim.env.ODOO_STUBS_PATH,
          vim.env.ODOO_STUBS_ROOT,
          vim.env.ODOO_STUBS_DIR,
        }) do
          if value and value ~= "" then
            candidates[#candidates + 1] = value
          end
        end

        for _, base in ipairs({
          vim.fn.stdpath("data") .. "/odoo-stubs",
          vim.fn.expand("~/.local/share/odoo-stubs"),
          vim.fn.expand("~/.local/share/odoo"),
          "/opt/odoo-stubs",
        }) do
          if vim.fn.isdirectory(base) == 1 then
            local entries = vim.fn.readdir(base)
            table.sort(entries)
            for _, entry in ipairs(entries) do
              local path = base .. "/" .. entry
              if vim.fn.isdirectory(path) == 1 then
                candidates[#candidates + 1] = path
              end
            end
          end
        end

        local seen = {}
        for _, dir in ipairs(candidates) do
          local candidate = dir
          if vim.fn.isdirectory(candidate .. "/stubs/odoo") == 1 then
            candidate = candidate .. "/stubs"
          elseif vim.fn.isdirectory(candidate .. "/odoo-stubs/odoo") == 1 then
            candidate = candidate .. "/odoo-stubs"
          end

          if vim.fn.isdirectory(candidate .. "/odoo") == 1 then
            if not seen[candidate] then
              seen[candidate] = true
              return candidate
            end
          end
        end

        return ""
      end

      local stub_path = find_stub_path()

      local settings = vim.deepcopy(opts.servers.basedpyright or {})
      settings.settings = settings.settings or {}
      local analysis = {
        extraPaths = extra_paths,
        useLibraryCodeForTypes = true,
        typeCheckingMode = "basic",
      }
      if stub_path ~= "" then
        analysis.stubPath = stub_path
      end
      settings.settings.basedpyright = vim.tbl_deep_extend("force", settings.settings.basedpyright or {}, {
        analysis = analysis,
      })
      settings.settings.python = vim.tbl_deep_extend("force", settings.settings.python or {}, {
        pythonPath = python_path,
      })

      opts.servers = opts.servers or {}
      opts.servers.basedpyright = settings

      return opts
    end,
  },
}