-- venv-selector.nvim: pick the Python virtualenv for LSP and debugging
-- with <leader>v. The LSP half is wired upstream: at the lazy-locked
-- version (cc4bb39) activation runs the plugin's default restart hook,
-- hooks.dynamic_python_lsp_hook (injected by ensure_default_hooks in its
-- config.lua). It restarts LSP clients with the new venv's VIRTUAL_ENV (or
-- CONDA_PREFIX for conda envs) and pythonPath. This file wires only the
-- debugging half. Failure signature: if a lockfile bump drops the injected
-- hook, venv switching silently stops restarting ty while debugging keeps
-- working; check the plugin still injects its default hook.
return {
	"linux-cultist/venv-selector.nvim",
	dependencies = {
		"neovim/nvim-lspconfig",
		"mfussenegger/nvim-dap",
		"mfussenegger/nvim-dap-python", -- required: re-setup on venv activation
		"nvim-telescope/telescope.nvim",
	},
	lazy = true,
	config = function()
		require("venv-selector").setup({
			options = {
				-- dap-python freezes the interpreter path when setup() runs, so
				-- switching the venv with <leader>v has to re-setup it or the
				-- debugger keeps using the old interpreter.
				on_venv_activate_callback = function()
					local python = require("venv-selector").python()
					if python then
						-- dap-python's setup() appends to dap.configurations.python
						-- on every call, so re-setup on each venv switch would stack
						-- another set of the four launch configs (4*(N+1) after N
						-- switches). Reset first: dap-python is the sole writer of
						-- this table (the nulled mason-nvim-dap python handler and
						-- the js handler's disjoint filetype keys leave setup() as
						-- the only writer of this table), so the reset converges
						-- every switch to the one canonical set.
						local dap = require("dap")
						dap.configurations.python = {}
						require("dap-python").setup(python)
					end
				end,
			},
		})
	end,
	keys = {
		{ "<leader>v", "<cmd>VenvSelect<cr>" },
	},
}
