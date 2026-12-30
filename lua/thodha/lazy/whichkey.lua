-- which-key.nvim: pops up available keymaps after a prefix, with the
-- labeled groups defined in the opts below.
return {
	"folke/which-key.nvim",
	event = "VeryLazy",
	opts = {
		spec = {
			{ "<leader>g", group = "[G]it" },
			{ "<leader>s", group = "[S]earch" },
			{ "<leader>f", group = "[F]ormat" },
			{ "<leader>d", group = "[D]ebug" },
			{ "<leader>h", group = "[H]arpoon" },
			{ "<leader>v", group = "[V]env" },
			{ "<leader>t", group = "[T]rouble/Toggle" },
			{ "<leader>e", group = "[E]rrors/Diagnostics" },
			-- neotest's <leader>r keys register under this prefix; on buffers
			-- with an LSP attached, <leader>rn (rename) shows in the same
			-- group — accepted mix.
			{ "<leader>r", group = "[R]un tests" },

			-- flash.nvim owns bare s/S (n/x/o); mini.surround owns the
			-- s-prefixed pairs; the [S] group label names the shared prefix.
			{ "s", group = "[S]urround/Flash", mode = { "n", "x", "o" } },
		},
	},
}
