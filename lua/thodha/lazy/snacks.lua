-- snacks.nvim: grab-bag of UI modules; this setup enables its input,
-- picker, and floating terminal. The picker runs with ui_select disabled:
-- telescope's ui-select extension owns vim.ui.select once telescope loads
-- (telescope.lua).
return {
	"folke/snacks.nvim",
	priority = 1000,
	lazy = false,
	---@type snacks.Config
	opts = {
		input = {},
		picker = {
			ui_select = false,
		},
		terminal = {},
	},
}
