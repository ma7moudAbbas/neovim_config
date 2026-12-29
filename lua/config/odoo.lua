local Path = require("plenary.path")

local M = {}

local function get_env(name, default)
  local value = vim.env[name]
  if value and value ~= "" then
    return value
  end
  return default
end

-- Track terminal buffers/jobs opened by the Odoo workflow.
-- Each entry: { bufnr = number, jobid = number }
local terms = {}

--------------------------------------------------------------------------------
-- Root / project resolution
--------------------------------------------------------------------------------

function M.find_odoo_root()
  -- 1. explicit override
  local override = get_env("ODOO_ROOT")
  if override then
    return override
  end

  -- 2. walk up from the CURRENT BUFFER's directory (not cwd)
  -- this makes it behave like VS Code: whichever project folder
  -- you have the file open in, that's the project used.
  local bufname = vim.api.nvim_buf_get_name(0)
  local start_dir = bufname ~= "" and vim.fn.fnamemodify(bufname, ":p:h") or vim.fn.getcwd()

  local dir = Path:new(start_dir)
  while true do
    if M.is_odoo_root(tostring(dir)) then
      return tostring(dir)
    end
    local parent = dir:parent()
    if not parent or tostring(parent) == tostring(dir) then
      break
    end
    dir = parent
  end

  -- 3. fallback: walk up from Neovim's cwd (covers :terminal / dashboard buffers
  -- with no file open yet)
  local cwd_dir = Path:new(vim.fn.getcwd())
  while true do
    if M.is_odoo_root(tostring(cwd_dir)) then
      return tostring(cwd_dir)
    end
    local parent = cwd_dir:parent()
    if not parent or tostring(parent) == tostring(cwd_dir) then
      break
    end
    cwd_dir = parent
  end

  return nil
end
function M.is_odoo_root(dir)
  local d = Path:new(dir)
  return d:joinpath("odoo-bin"):exists()
    or d:joinpath("odoo.conf"):exists()
    or d:joinpath("odoo"):joinpath("odoo-bin"):exists()
    or d:joinpath("odoo"):joinpath("odoo.conf"):exists()
end

--------------------------------------------------------------------------------
-- Venv / interpreter
--------------------------------------------------------------------------------

function M.find_venv_dir(odoo_root)
  local override = get_env("ODOO_VENV")
  if override and override ~= "" then
    local p = Path:new(override)
    if p:exists() and p:joinpath("bin/python"):exists() then
      return tostring(p)
    end
  end

  local env_venv = get_env("VIRTUAL_ENV")
  if env_venv and env_venv ~= "" then
    local p = Path:new(env_venv)
    if p:exists() and p:joinpath("bin/python"):exists() then
      return tostring(p)
    end
  end

  local candidates = { ".venv", "venv", "venv_15", "venv_16", "venv_17", "venv_18", "venv15", "venv16", "venv17", "venv18" }
  for _, name in ipairs(candidates) do
    local p = Path:new(odoo_root):joinpath(name)
    if p:exists() and p:joinpath("bin/python"):exists() then
      return tostring(p)
    end
  end
  for _, venv in ipairs(Path:new(odoo_root):iter()) do
    if venv:is_dir() and venv.filename:match("^venv") and venv:joinpath("bin/python"):exists() then
      return tostring(venv)
    end
  end
  return nil
end

function M.get_python(odoo_root)
  local venv = M.find_venv_dir(odoo_root)
  if venv then
    return venv .. "/bin/python"
  end
  return "python3"
end

--------------------------------------------------------------------------------
-- Odoo binaries / config
--------------------------------------------------------------------------------

function M.get_odoo_bin(odoo_root)
  local override = get_env("ODOO_BIN")
  if override and override ~= "" then
    return override
  end

  local d = Path:new(odoo_root)
  if d:joinpath("odoo-bin"):exists() then
    return odoo_root .. "/odoo-bin"
  end
  if d:joinpath("odoo"):joinpath("odoo-bin"):exists() then
    return odoo_root .. "/odoo/odoo-bin"
  end
  return odoo_root .. "/odoo-bin"
end

function M.get_odoo_version(odoo_root)
  local version = get_env("ODOO_VERSION")
  if version and version ~= "" then
    return version
  end

  if not odoo_root then
    return "17"
  end

  local conf = M.get_conf(odoo_root)
  if conf and Path:new(conf):exists() then
    for _, line in ipairs(vim.fn.readfile(conf)) do
      local key, value = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
      if key and key:lower() == "version" and value and value ~= "" then
        return tostring(value):gsub("%.%d+$", "")
      end
    end
  end

  return "17"
end

-- Deterministic: prefer odoo.conf, then any odoo*.conf (sorted).
function M.get_conf(odoo_root)
  local override = get_env("ODOO_CONF")
  if override and override ~= "" then
    return override
  end

  local d = Path:new(odoo_root)
  local exact = d:joinpath("odoo.conf")
  if exact:exists() then
    return tostring(exact)
  end
  local confs = vim.tbl_filter(function(fname)
    return fname:lower():match("^odoo.*%.conf$")
  end, vim.fn.readdir(odoo_root))
  table.sort(confs)
  if #confs > 0 then
    return odoo_root .. "/" .. confs[1]
  end
  return odoo_root .. "/odoo.conf" -- best effort
end

--------------------------------------------------------------------------------
-- addons_path (parsed from the odoo conf)
--------------------------------------------------------------------------------

function M.get_addons_path(odoo_root)
  local conf = M.get_conf(odoo_root)
  if not conf or not Path:new(conf):exists() then
    return { odoo_root .. "/odoo/addons" }
  end
  local lines = vim.fn.readfile(conf)
  local paths = {}
  local value_parts = {} ---@type string[]
  local in_addons = false
  for _, line in ipairs(lines) do
    local key, value = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
    if key then
      in_addons = key:lower() == "addons_path"
      if in_addons then
        value_parts = { value }
      end
    elseif in_addons and line:match("^%s+") then
      -- Odoo continues multi-line values on indented lines
      value_parts[#value_parts + 1] = line:gsub("^%s+", ""):gsub("%s+$", "")
    end
  end
  if #value_parts > 0 then
    for _, p in ipairs(vim.split(table.concat(value_parts), ",")) do
      p = p:gsub("^%s+", ""):gsub("%s+$", "")
      p = p:gsub("^~/", vim.fn.expand("~") .. "/")
      if p ~= "" then
        paths[#paths + 1] = p
      end
    end
  end
  if #paths == 0 then
    paths = { odoo_root .. "/odoo/addons", odoo_root .. "/my_adds", odoo_root .. "/custom_addons" }
  end
  return paths
end

function M.get_db(odoo_root)
  local conf = M.get_conf(odoo_root)
  if conf and Path:new(conf):exists() then
    for _, line in ipairs(vim.fn.readfile(conf)) do
      local key, value = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
      if key and key:lower() == "db_name" and value and value ~= "False" then
        return value
      end
    end
  end
  return "odoo"
end

-- Log file the server writes to (parsed from conf, else a stable default).
function M.get_logfile(odoo_root)
  local override = get_env("ODOO_LOGFILE")
  if override and override ~= "" then
    return override
  end

  local conf = M.get_conf(odoo_root)
  if conf and Path:new(conf):exists() then
    for _, line in ipairs(vim.fn.readfile(conf)) do
      local k, v = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
      if k and k:lower() == "logfile" and v ~= "" then
        v = v:gsub("^~/", vim.fn.expand("~") .. "/")
        return v
      end
    end
  end

  local version = M.get_odoo_version(odoo_root)
  return odoo_root .. "/Odoo_" .. version .. ".log"
end

-- Directory where new/modified modules live (for scaffold / -u defaults).
function M.get_module_dir(odoo_root)
  local override = get_env("ODOO_ADDONS_DIR")
  if override and override ~= "" then
    return override
  end

  for _, name in ipairs({ "my_adds", "custom_addons", "addons" }) do
    local p = Path:new(odoo_root):joinpath(name)
    if p:is_dir() then
      return tostring(p)
    end
  end
  return odoo_root
end

--------------------------------------------------------------------------------
-- Context helpers
--------------------------------------------------------------------------------

-- Determine the Odoo module for the current buffer by walking up to
-- the nearest __manifest__.py.
function M.get_current_module()
  local buf = vim.api.nvim_get_current_buf()
  local file = vim.api.nvim_buf_get_name(buf)
  if file == "" then
    return nil
  end
  local dir = Path:new(file):parent()
  while true do
    if dir:joinpath("__manifest__.py"):exists() then
      return dir.filename
    end
    local parent = dir:parent()
    if not parent or tostring(parent) == tostring(dir) or tostring(parent) == "/" then
      break
    end
    dir = parent
  end
  return nil
end

-- Parse Odoo test class / method under the cursor: TestFoo -> TestFoo, test_foo
function M.get_test_at_cursor()
  local module = M.get_current_module()
  if not module then
    return nil
  end
  local line = vim.api.nvim_get_current_line()
  local class = line:match("class%s+(%w+)")
  local method = line:match("def%s+(test_%w+)")
  return { module = module, class = class, method = method }
end

--------------------------------------------------------------------------------
-- Terminal helpers (shared by run/server/log commands)
--------------------------------------------------------------------------------

local function kill_job(key)
  local t = terms[key]
  if t and t.jobid and vim.fn.jobstart ~= nil then
    pcall(vim.fn.jobstop, t.jobid)
  end
end

local function delete_buf(key)
  local t = terms[key]
  if t and t.bufnr and vim.api.nvim_buf_is_valid(t.bufnr) then
    pcall(vim.api.nvim_buf_delete, t.bufnr, { force = true })
  end
  terms[key] = nil
end

function M.close_term(key)
  kill_job(key)
  delete_buf(key)
end

-- open_term(key, argv)  argv is a table (argv list) to avoid shell escaping bugs
-- run_with_tee(argv, logfile) wraps a command so output goes to the terminal
-- AND is appended to logfile. Keyboard interrupt / exit status propagate.
function M.run_with_tee(argv, logfile)
  local cmd = table.concat(vim.tbl_map(vim.fn.shellescape, argv), " ")
  return {
    "bash",
    "-c",
    string.format("set -o pipefail; %s 2>&1 | tee -a %s", cmd, vim.fn.shellescape(logfile)),
  }
end

function M.open_term(key, argv, opts)
  opts = opts or {}
  M.close_term(key)
  vim.cmd("botright split | enew")
  local bufnr = vim.api.nvim_get_current_buf()
  local jobid = vim.fn.termopen(argv, {
    cwd = opts.cwd,
    env = opts.env,
    on_exit = function()
      terms[key] = nil
    end,
  })
  terms[key] = { bufnr = bufnr, jobid = jobid }
end

return M
