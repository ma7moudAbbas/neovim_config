local _close_odoo_term = function()
  if vim.g.odoo_term_buf and vim.api.nvim_buf_is_valid(vim.g.odoo_term_buf) then
    vim.api.nvim_buf_delete(vim.g.odoo_term_buf, { force = true })
    vim.g.odoo_term_buf = nil
  end
end

local _store_odoo_term = function()
  vim.g.odoo_term_buf = vim.api.nvim_get_current_buf()
end

return {
  {
    "mfussenegger/nvim-dap",
    optional = true,
    opts = function()
      local dap = require "dap"
      dap.adapters.python = {
        type = "executable",
        command = vim.fn.stdpath "data" .. "/mason/bin/debugpy-adapter",
        args = {},
      }
      dap.configurations.python = {
        {
          type = "python",
          request = "launch",
          name = "Launch current file",
          program = "${file}",
          console = "integratedTerminal",
        },
      }
    end,
  },
  {
    "LazyVim/LazyVim",
    keys = {
      {
        "<leader>ro",
        function()
          local dir = "/media/mahmoud/data1/odoo"
          _close_odoo_term()
          vim.cmd("botright split | term " .. dir .. "/.venv/bin/python " .. dir .. "/odoo-bin -c " .. dir .. "/odoo.conf")
          _store_odoo_term()
        end,
        desc = "Run Odoo server",
      },
      {
        "<leader>ru",
        function()
          local dir = "/media/mahmoud/data1/odoo"
          vim.fn.system "pkill -f 'odoo-bin' 2>/dev/null"
          _close_odoo_term()
          vim.defer_fn(function()
            vim.cmd("botright split | term " .. dir .. "/.venv/bin/python " .. dir .. "/odoo-bin -c " .. dir .. "/odoo.conf -u app_one")
            _store_odoo_term()
          end, 1000)
        end,
        desc = "Odoo Update module",
      },
      {
        "<leader>rk",
        function()
          vim.fn.system "pkill -f 'odoo-bin' 2>/dev/null"
          _close_odoo_term()
        end,
        desc = "Odoo Kill server",
      },
    },
  },
}
