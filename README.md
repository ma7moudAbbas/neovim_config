# Neovim for Odoo development

This Neovim setup is tailored for Odoo development with LazyVim, basedpyright, DAP support, and Odoo-specific commands for running the server, tests, logs, and scaffolding modules.

## Requirements

- Neovim 0.10+
- Git
- Python 3
- An Odoo project with one of these layouts:
  - `odoo-bin` at the project root
  - `odoo/odoo-bin`
  - `odoo.conf` or a project root with `odoo*.conf`

## Recommended project layout

Use a project root such as:

```bash
~/work/my-odoo/
  odoo-bin
  odoo.conf
  custom_addons/
  .venv/
```

## Environment overrides

These environment variables are supported:

```bash
export ODOO_ROOT=/path/to/project
export ODOO_CONF=/path/to/project/odoo.conf
export ODOO_BIN=/path/to/project/odoo-bin
export ODOO_VENV=/path/to/project/.venv
export ODOO_LOGFILE=/path/to/project/odoo.log
export ODOO_ADDONS_DIR=/path/to/project/custom_addons
export ODOO_VERSION=17
export ODOO_STUBS_PATH=/path/to/odoo-stubs
```

The config will prefer these overrides when present.

## Included features

- Odoo root detection from the current buffer or workspace
- Python interpreter detection from the project virtual environment
- `basedpyright` with Odoo addon and stub resolution
- Odoo commands:
  - `:OdooTest`
  - `:OdooShell`
  - `:OdooScaffold`
  - `:OdooLog`
  - `:OdooDebug`
- DAP configurations for Odoo server and module updates
- Keymaps for running Odoo server / update module / kill server

## Notes

- If you use custom Odoo stub locations, set `ODOO_STUBS_PATH` or place stubs under a directory that contains an `odoo/` package.
- If no project venv is found, the config falls back to `python3`.
- If no Odoo root is detected, many Odoo-specific commands will warn instead of running.

## Troubleshooting

If the project is not recognized:

1. Open a file inside the Odoo project directory
2. Ensure `odoo-bin` or `odoo.conf` exists in the project root
3. Set `ODOO_ROOT` explicitly if needed

If the type checker cannot resolve Odoo types:

1. Check the project venv is valid
2. Set `ODOO_STUBS_PATH` to the stubs directory
3. Ensure the stub tree contains an `odoo/` package

## How to use Neovim in Odoo Development

Start Neovim from your Odoo project directory so it detects the project and uses its config:

```bash
cd ~/workspace/Odoo_17
nvim
```

Open a Python or XML file in your addon, then use the project config for the server. The selected `odoo.conf` still controls `addons_path` and `db_port`; set `ODOO_CONF` before launching Neovim if you want a different config file.

Other useful commands:

- `:OdooTest [module]` runs tests, using the test class or method under the cursor when available.
- `:OdooShell` opens an Odoo shell.
- `:OdooScaffold [module]` scaffolds an addon.
- `:OdooLog [filter]` tails the configured log.
- `:OdooDebug [module]` starts a DAP test session.

The server workflow uses `<leader>ru` to update the current addon, `<leader>rua` to update all modules, and `<leader>rk` to stop the server terminal managed by Neovim.
