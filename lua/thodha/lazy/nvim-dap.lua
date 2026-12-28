-- nvim-dap: debug adapter protocol client for launching debug sessions
-- (<F5>), setting breakpoints, and stepping through code.
return {
	"mfussenegger/nvim-dap",
	-- Only load when debugging keymaps are pressed
	keys = {
		{
			"<F5>",
			function()
				local dap = require("dap")
				-- Already debugging: just continue.
				if dap.session() then
					dap.continue()
					return
				end
				-- No session: launch the current file directly instead of
				-- showing the configuration picker.
				local direct_launch = { "Launch file", "LLDB: Launch" }
				for _, cfg in ipairs(dap.configurations[vim.bo.filetype] or {}) do
					if vim.tbl_contains(direct_launch, cfg.name) then
						dap.run(cfg)
						return
					end
				end
				dap.continue()
			end,
			desc = "Debug: Launch file / Continue",
		},
		{
			"<F6>",
			function()
				require("dap").step_into()
			end,
			desc = "Debug: Step Into",
		},
		{
			"<F7>",
			function()
				require("dap").step_over()
			end,
			desc = "Debug: Step Over",
		},
		{
			"<F8>",
			function()
				require("dap").step_out()
			end,
			desc = "Debug: Step Out",
		},
		{
			"<leader>sb",
			function()
				require("dap").toggle_breakpoint()
			end,
			desc = "Debug: Toggle Breakpoint",
		},
		{
			"<leader>sB",
			function()
				require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
			end,
			desc = "Debug: Toggle Conditional Breakpoint",
		},
		{
			"<leader>sD",
			function()
				require("dapui").toggle()
			end,
			desc = "Debug: Toggle UI",
		},
		{
			"<leader>da",
			function()
				require("dap").attach()
			end,
			desc = "Debug: Attach",
		},
	},
	cmd = { "DapContinue", "DapToggleBreakpoint", "DapNew" },
	dependencies = {
		-- Creates a beautiful debugger UI
		"rcarriga/nvim-dap-ui",
		"nvim-neotest/nvim-nio",
		"theHamsta/nvim-dap-virtual-text",
		-- Mason package store; adapter installation itself lives with
		-- mason-tool-installer in lsp.lua
		"mason-org/mason.nvim",
		-- Wires Mason-installed adapters into nvim-dap
		"jay-babu/mason-nvim-dap.nvim",
		-- Python debugger
		"mfussenegger/nvim-dap-python",
	},
	config = function()
		local dap = require("dap")
		local dapui = require("dapui")

		-- Set log level for debugging
		dap.set_log_level("WARN")

		-- Resolve the python that has the project's deps installed: an active
		-- venv first, then a project-local .venv found by walking up from the
		-- current file. Mason's own debugpy python does NOT have your project
		-- modules, so launching with it fails to import them.
		local function get_python_path()
			local venv = os.getenv("VIRTUAL_ENV")
			if venv and venv ~= "" then
				return venv .. "/bin/python"
			end
			local root = vim.fs.root(0, { ".venv", "pyproject.toml", ".git" })
			if root then
				local candidate = root .. "/.venv/bin/python"
				if vim.fn.executable(candidate) == 1 then
					return candidate
				end
			end
			return "python3"
		end

		-- mason-tool-installer owns adapter installation. Everything routes
		-- through the plugin's default handler except the two entries below.
		-- The python entry nulls the default debugpy handler: the registry
		-- re-fires a source's handler whenever its own package installs, so
		-- this one re-fires on debugpy installs, and the default handler
		-- would rewrite dap.adapters.python with mason's python, which lacks
		-- the project's modules. dap-python below stays the sole writer of
		-- that adapter, and its include_configs keeps the python launch
		-- entries; every other source (cppdbg, codelldb, ...) keeps the
		-- default handler. The override also depends on 'python' remaining
		-- a valid nvim-dap source name in mason-nvim-dap: a lockfile bump
		-- that renames it makes mason warn "unknown dap source name" on
		-- first debug load while this override silently stops matching, so
		-- check that warning after bumping the lockfile. The js entry
		-- handles js-debug-adapter: mason-nvim-dap maps the js source
		-- name but ships no default js adapter wiring, so its default
		-- setup no-ops; this handler fires through that source mapping
		-- when js-debug-adapter is or becomes installed.
		require("mason-nvim-dap").setup({
			handlers = {
				python = function() end,
				js = function()
					-- Mason's wrapper runs `node js-debug/src/dapDebugServer.js
					-- <port>`; ${port} makes nvim-dap pass it a free port and
					-- connect to the same one. Fresh table per type: nvim-dap
					-- rewrites adapter.port in place on connect.
					local function server_adapter()
						return {
							type = "server",
							host = "127.0.0.1",
							port = "${port}",
							executable = {
								command = vim.fn.exepath("js-debug-adapter"),
								args = { "${port}" },
							},
						}
					end
					dap.adapters["pwa-node"] = server_adapter()
					dap.adapters["pwa-chrome"] = server_adapter()

					-- Chrome: Attach mirrors the retired chrome-debug-adapter
					-- capability: attach to a browser already listening on 9222.
					for _, filetype in ipairs({ "javascript", "typescript", "javascriptreact", "typescriptreact" }) do
						dap.configurations[filetype] = {
							{
								name = "Launch file",
								type = "pwa-node",
								request = "launch",
								program = "${file}",
								cwd = "${workspaceFolder}",
							},
							{
								name = "Attach to process",
								type = "pwa-node",
								request = "attach",
								processId = require("dap.utils").pick_process,
							},
							{
								name = "Chrome: Attach",
								type = "pwa-chrome",
								request = "attach",
								port = 9222,
								webRoot = "${workspaceFolder}",
							},
						}
					end
				end,
			},
		})

		-- Setup nvim-dap-virtual-text
		require("nvim-dap-virtual-text").setup({})

		-- Dap UI setup
		dapui.setup({
			icons = { expanded = "▾", collapsed = "▸", current_frame = "*" },
			controls = {
				icons = {
					pause = "⏸",
					play = "▶",
					step_into = "⏎",
					step_over = "⏭",
					step_out = "⏮",
					step_back = "b",
					run_last = "▶▶",
					terminate = "⏹",
				},
			},
			layouts = {
				{
					elements = {
						{ id = "scopes", size = 0.50 },
						{ id = "breakpoints", size = 0.30 },
						{ id = "stacks", size = 0.10 },
						{ id = "watches", size = 0.10 },
					},
					position = "right",
					size = 30,
				},
				{
					elements = { { id = "console", size = 0.5 } },
					position = "bottom",
					size = 20,
				},
			},
		})

		-- Launch the debugger with the project venv (the one that has your
		-- deps installed), not mason's debugpy python. Sole writer of
		-- dap.adapters.python: the null python handler above keeps late
		-- package installs from overwriting it. Select a different venv
		-- anytime with <leader>v (venv-selector).
		require("dap-python").setup(get_python_path())

		-- Auto open/close dapui with debug sessions
		dap.listeners.after.event_initialized["dapui_config"] = function()
			dapui.open()
			vim.api.nvim_echo({ { "DAP session started", "MoreMsg" } }, false, {})
		end
		dap.listeners.before.event_terminated["dapui_config"] = function()
			dapui.close()
			vim.api.nvim_echo({ { "DAP session terminated", "WarningMsg" } }, false, {})
		end
		dap.listeners.before.event_exited["dapui_config"] = function()
			dapui.close()
			vim.api.nvim_echo({ { "DAP session exited", "WarningMsg" } }, false, {})
		end
	end,
}
