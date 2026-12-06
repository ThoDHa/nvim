-- venv-selector.nvim: pick the Python virtualenv to use for LSP and
-- debugging with <leader>v.
return {
	"linux-cultist/venv-selector.nvim",
	dependencies = {
		"neovim/nvim-lspconfig",
		"mfussenegger/nvim-dap",
		"mfussenegger/nvim-dap-python", --optional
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
