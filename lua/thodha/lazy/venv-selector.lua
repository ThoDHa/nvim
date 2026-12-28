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
