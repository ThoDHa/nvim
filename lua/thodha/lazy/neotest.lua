-- neotest.nvim: one test interface across the toolchains this config is
-- used with (C/C++ via CTest and GoogleTest, Python via pytest, Go,
-- JavaScript via Jest and Vitest, Lua via plenary), driven by the
-- <leader>r keys below and ]r / [r for failed-test navigation.
return {
	"nvim-neotest/neotest",
	lazy = true,
	keys = {
		{
			"<leader>rr",
			function()
				require("neotest").run.run()
			end,
			desc = "Run nearest test",
		},
		{
			"<leader>rd",
			function()
				-- neotest's dap strategy does an unguarded require("dap") at run
				-- time; the explicit load makes the debug keypress own that
				-- dependency instead of relying on lazy's require-based module
				-- load, an implementation detail a future lazy version or
				-- refactor could drop. <leader>rr stays light.
				require("lazy").load({ plugins = { "nvim-dap" } })
				require("neotest").run.run({ strategy = "dap" })
			end,
			desc = "Debug nearest test",
		},
		{
			"<leader>rf",
			function()
				require("neotest").run.run(vim.fn.expand("%"))
			end,
			desc = "Run test file",
		},
		{
			"<leader>rA",
			function()
				require("neotest").run.run({ suite = true })
			end,
			desc = "Run all tests",
		},
		{
			"<leader>rl",
			function()
				require("neotest").run.run_last()
			end,
			desc = "Rerun last test run",
		},
		{
			"<leader>ra",
			function()
				require("neotest").run.attach()
			end,
			desc = "Attach to running test",
		},
		{
			"<leader>ro",
			function()
				require("neotest").output.open({ enter = true })
			end,
			desc = "Show test output",
		},
		{
			"<leader>rs",
			function()
				require("neotest").summary.toggle()
			end,
			desc = "Show test summary",
		},
		{
			"<leader>rx",
			function()
				require("neotest").run.stop()
			end,
			desc = "Stop running tests",
		},
		{
			"]r",
			function()
				require("neotest").jump.next({ status = "failed" })
			end,
			desc = "Next failed test",
		},
		{
			"[r",
			function()
				require("neotest").jump.prev({ status = "failed" })
			end,
			desc = "Previous failed test",
		},
	},
	dependencies = {
		"nvim-lua/plenary.nvim",
		"nvim-treesitter/nvim-treesitter",
		"nvim-neotest/nvim-nio",
		"nvim-neotest/neotest-python",
		"fredrikaverpil/neotest-golang",
		"nvim-neotest/neotest-jest",
		"marilari88/neotest-vitest",
		"nvim-neotest/neotest-plenary",
		"orjangj/neotest-ctest",
		"alfaix/neotest-gtest",
	},
	config = function()
		local neotest = require("neotest")
		local jest_util = require("neotest-jest.jest-util")
		local warned_jest_is_test_file = false

		neotest.setup({
			adapters = {
				-- One adapter covers pytest AND unittest: the runner is picked
				-- per project (pytest when importable, unittest otherwise) and
				-- discovery reads both idioms from the syntax tree, so a
				-- second adapter would list every test twice. The interpreter
				-- resolution honors the venv picked with <leader>v: the
				-- session's VIRTUAL_ENV first, then a project-local .venv,
				-- then poetry/pipenv/uv, then system python.
				require("neotest-python")({
					dap = { justMyCode = false },
				}),
				-- The race detector needs a C toolchain; leave it off so a
				-- bare go install still runs tests.
				require("neotest-golang")({
					go_test_args = { "-v", "-count=1", "-timeout=60s" },
					testify_enabled = true,
				}),
				-- Jest and Vitest overlap on *.spec/*.test files, but each
				-- adapter already checks the enclosing package.json for its own
				-- runner (dependencies, devDependencies, jest's npm script) and
				-- declines files whose project does not use it, so a vitest
				-- project never gets jest duplicates or vice versa. Do not wrap
				-- is_test_file to narrow them further: discovery calls it in
				-- fast-event contexts where vim.fn file reads are refused.
				require("neotest-jest")({
					env = { CI = true },
					-- defaultIsTestFile falls back to reading package.json in
					-- the launch directory; when that file is absent it
					-- notifies, and in fast-event contexts (where discovery
					-- runs) notifying raises E5560 instead of declining the
					-- file. Same check, but a failed check is a plain "not a
					-- jest file". Remove once neotest-jest stops notifying
					-- inside is_test_file (observed at the lazy-locked
					-- versions installed for this change: neotest-jest
					-- 0e7979d).
					isTestFile = function(path)
						local ok, is_jest = pcall(jest_util.defaultIsTestFile, path)
						if not ok and not warned_jest_is_test_file then
							warned_jest_is_test_file = true
							vim.schedule(function()
								vim.notify(
									("neotest-jest isTestFile is failing; warning once per session (%s); see the workaround comment in neotest.lua"):format(
										tostring(is_jest)
									),
									vim.log.levels.WARN
								)
							end)
						end
						return ok and is_jest == true
					end,
				}),
				require("neotest-vitest")({
					env = { CI = true },
				}),
				require("neotest-plenary"),
				require("neotest-ctest").setup({}),
				require("neotest-gtest").setup({}),
			},
		})
	end,
}
