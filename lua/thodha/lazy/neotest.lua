-- neotest.nvim: one test interface across the toolchains this config is
-- used with (C/C++ via CTest and GoogleTest, Python via pytest, Go,
-- JavaScript via Jest and Vitest, Lua via plenary), driven by the
-- <leader>r keys below and ]r / [r for failed-test navigation. CTest and
-- GoogleTest are partitioned by CMake root so a file is never claimed
-- twice; see the ownership comment in the config function.

-- <leader>rA: neotest's own suite run (run.run({ suite = true })) pins to
-- the FIRST registered adapter when no adapter is given, so with seven
-- adapters only the python suite ever ran. This walks the configured
-- adapters, keeps the ones with a root over the cwd, and runs each
-- adapter's suite only when discovery has actually found tests under it,
-- so projects without a language's toolchain stay silent. The adapter id
-- format is the one neotest registers internally (name:root); an adapter
-- whose own root markers are absent but whose test file is open gets
-- registered under the plain cwd, so both ids are tried.
-- get_tree_from_args is @package @nodoc at the pinned neotest (internal
-- surface shared with its own first-party consumers, not documented
-- public API); after a neotest lockfile bump, re-check the name:root id
-- format and the get_tree_from_args signature. Selection runs
-- in its own nio task because probing discovery is async, but the run
-- calls go back through the keymap context once it finishes: run.run
-- spawned from mid-coroutine leaves an adapter's build_spec resuming in
-- a fast event, where its vim.fn reads raise E5560. The running_all
-- guard drops a second press while a first selection is in flight.
local running_all = false
local function run_all_suites()
	if running_all then
		return
	end
	running_all = true
	local run = require("neotest").run
	local nio = require("nio")
	local selection = { done = false, suites = {} }
	nio.run(function()
		for _, adapter in ipairs(require("neotest.config").adapters) do
			if type(adapter.root) == "function" then
				local ok, root = pcall(adapter.root, vim.uv.cwd())
				local primary = ok and root and ("%s:%s"):format(adapter.name, root) or nil
				local fallback = ("%s:%s"):format(adapter.name, vim.uv.cwd())
				local ids = {}
				if primary then
					ids[1] = primary
					if primary ~= fallback then
						ids[2] = fallback
					end
				else
					ids[1] = fallback
				end
				for _, adapter_id in ipairs(ids) do
					local tree_ok, tree = pcall(run.get_tree_from_args, { suite = true, adapter = adapter_id }, false)
					if tree_ok and tree and #tree:children() > 0 then
						selection.suites[#selection.suites + 1] = adapter_id
						break
					end
				end
			end
		end
		selection.done = true
	end)
	if not vim.wait(15000, function()
		return selection.done
	end, 50) then
		running_all = false
		vim.notify("Test discovery is still running; press <leader>rA again", vim.log.levels.INFO)
		return
	end
	for _, adapter_id in ipairs(selection.suites) do
		run.run({ suite = true, adapter = adapter_id })
	end
	running_all = false
	if #selection.suites == 0 then
		vim.notify("No test suites discovered for " .. vim.uv.cwd(), vim.log.levels.INFO)
	end
end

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
			run_all_suites,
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
			"<leader>rp",
			function()
				require("neotest").output_panel.toggle()
			end,
			desc = "Toggle test output panel",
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

		-- Upward walk for a marker file, cached per directory so repeated
		-- discovery calls become table lookups: a hit is valid for every
		-- directory under the found one, a miss for every directory
		-- visited. Exists in fast-event-safe calls only (fs_stat), because
		-- discovery invokes is_test_file in contexts where vim.fn is
		-- refused.
		local function walk_up_cached(path, marker, cache)
			local visited = {}
			local dir = path:match("^(.*)/[^/]+$")
			while dir ~= nil and dir ~= "" do
				local cached = cache[dir]
				if cached ~= nil then
					return cached or nil
				end
				visited[#visited + 1] = dir
				local candidate = dir .. "/" .. marker
				if vim.uv.fs_stat(candidate) then
					for _, d in ipairs(visited) do
						cache[d] = dir
					end
					return dir
				end
				dir = dir:match("^(.*)/[^/]+$")
			end
			for _, d in ipairs(visited) do
				cache[d] = false
			end
			return nil
		end

		-- C/C++ ownership partition (neotest-ctest vs neotest-gtest): at the
		-- pinned versions both adapters' is_test_file are filename-only, so a
		-- *_test.cpp file is claimed by both in every project — duplicated
		-- summary trees, and the run adapter depends on neotest's unordered
		-- adapter scan. Partition on the CMake root instead: ctest can only
		-- run inside a CMake project (it shells out to ctest, which needs a
		-- CMake test registry), so ctest owns files under a CMakeLists.txt
		-- root and gtest takes the standalone projects.
		local ctest_is_test_file_default = require("neotest-ctest.config").get_default().is_test_file
		local gtest_is_test_file_default = require("neotest-gtest.config").get_config().is_test_file
		local cmake_root_cache = {}
		local function has_cmake_root(file_path)
			return walk_up_cached(file_path, "CMakeLists.txt", cmake_root_cache) ~= nil
		end
		local function ctest_is_test_file(path)
			return ctest_is_test_file_default(path) and has_cmake_root(path)
		end
		local function gtest_is_test_file(path)
			return gtest_is_test_file_default(path) and not has_cmake_root(path)
		end

		-- JavaScript/TypeScript runner resolution (neotest-jest vs
		-- neotest-vitest): both adapters pattern-match .spec/.test files and
		-- both look for their own runner in package.json, so a package
		-- listing both runners — or a vitest workspace under a git root
		-- listing jest — gets claimed twice. Resolve the runner per file at
		-- the NEAREST package.json: it names jest → jest alone, vitest →
		-- vitest alone, both → both (a genuinely mixed package keeps both
		-- adapters); a package naming neither inherits from the git root's
		-- package.json so a monorepo keeps its runner. jest's own fallback
		-- freezes uv.cwd() at require time and vitest's adds a cwd check,
		-- so this replaces those fallbacks with the git-root walk. Reads use
		-- fs_stat and cached parses, so discovery stays fast-event safe.
		local jest_matcher = require("neotest-jest.util").defaultTestFileMatcher
		local pkg_runner_cache = {}
		local nearest_pkg_cache = {}
		local git_root_cache = {}
		local function package_json_runner_info(pj_path)
			local cached = pkg_runner_cache[pj_path]
			if cached ~= nil then
				return cached
			end
			local info = { jest = false, vitest = false }
			local fh = io.open(pj_path, "r")
			if fh then
				local content = fh:read("*a")
				fh:close()
				local ok, decoded = pcall(vim.json.decode, content)
				if ok and type(decoded) == "table" then
					for _, field in ipairs({ "dependencies", "devDependencies" }) do
						local deps = decoded[field]
						if type(deps) == "table" then
							if deps["jest"] then
								info.jest = true
							end
							if deps["vitest"] or deps["@vitest/ui"] or deps["@vitest/coverage-v8"] then
								info.vitest = true
							end
						end
					end
					local scripts = decoded["scripts"]
					if type(scripts) == "table" then
						for _, value in pairs(scripts) do
							if value == "jest" then
								info.jest = true
							end
						end
					end
				end
			end
			pkg_runner_cache[pj_path] = info
			return info
		end
		local function nearest_package_json(path)
			return walk_up_cached(path, "package.json", nearest_pkg_cache)
		end
		local function nearest_git_dir(path)
			return walk_up_cached(path, ".git", git_root_cache)
		end
		local function js_runner(path)
			if not path then
				return nil
			end
			local nearest = nearest_package_json(path)
			local info = nearest and package_json_runner_info(nearest .. "/package.json")
			if info and (info.jest or info.vitest) then
				if info.jest and info.vitest then
					return "both"
				end
				return info.jest and "jest" or "vitest"
			end
			local git_dir = nearest_git_dir(path)
			if git_dir then
				local root_info = package_json_runner_info(git_dir .. "/package.json")
				if root_info.jest and root_info.vitest then
					return "both"
				end
				if root_info.jest then
					return "jest"
				end
				if root_info.vitest then
					return "vitest"
				end
			end
			return nil
		end
		local function jest_is_test_file(path)
			local runner = js_runner(path)
			return jest_matcher(path) and (runner == "jest" or runner == "both")
		end
		local function vitest_test_match(path)
			if path and path:find("__tests__", 1, true) then
				return true
			end
			for _, x in ipairs({ "e2e", "spec", "test" }) do
				for _, ext in ipairs({ "js", "jsx", "coffee", "ts", "tsx" }) do
					if path and path:match("%." .. x .. "%." .. ext .. "$") then
						return true
					end
				end
			end
			return false
		end
		local function vitest_is_test_file(path)
			local runner = js_runner(path)
			return vitest_test_match(path) and (runner == "vitest" or runner == "both")
		end

		-- Python interpreter re-resolution: neotest-python's default resolver
		-- caches the interpreter per project root in a module-local table for
		-- the whole session, so switching the venv with <leader>v (which only
		-- updates VIRTUAL_ENV) has no effect on test runs after the first
		-- resolution. Its public `python = fun(root)` hook replaces that
		-- resolver wholesale and is called on every discovery and run, which
		-- is the sanctioned bypass. This mirrors the adapter's own precedence
		-- minus the permanent cache: VIRTUAL_ENV, then a project venv
		-- (pyvenv.cfg one level under the root), then pipenv/poetry/uv, then
		-- system python. The cache key includes VIRTUAL_ENV so a switch
		-- re-resolves while discovery still avoids a subprocess per file.
		local venv_bin_dir = vim.uv.os_uname().sysname:match("Windows") and "Scripts" or "bin"
		local python_command_cache = {}
		local function resolve_python_command(root)
			local venv = vim.env.VIRTUAL_ENV
			local cache_key = tostring(root) .. "|" .. tostring(venv)
			if python_command_cache[cache_key] then
				return python_command_cache[cache_key]
			end
			local command
			if venv and venv ~= "" then
				-- uv-type activations unset VIRTUAL_ENV (venv-selector at the pinned
				-- cc4bb39 does this by design), so a non-colocated uv venv picked with
				-- <leader>v is not the neotest interpreter; colocated uv venvs still
				-- resolve via the pyvenv.cfg glob below.
				command = { vim.fs.joinpath(venv, venv_bin_dir, "python") }
			else
				local nio_fn = require("nio").fn
				local base = root or nio_fn.getcwd()
				local function root_has(marker)
					return vim.uv.fs_stat(vim.fs.joinpath(base, marker)) ~= nil
				end
				for _, pattern in ipairs({ "*", ".*" }) do
					local match = nio_fn.glob(vim.fs.joinpath(base, pattern, "pyvenv.cfg"))
					if match ~= "" then
						command = { vim.fs.joinpath(vim.fs.dirname(match), venv_bin_dir, "python") }
						break
					end
				end
				if not command and root_has("Pipfile") then
					local process = require("neotest.lib").process
					local ok, exit_code, data = pcall(process.run, { "pipenv", "--py" }, { stdout = true })
					if ok and exit_code == 0 and data.stdout ~= "" then
						command = { (data.stdout:gsub("\r?\n", "")) }
					end
				end
				if not command and root_has("pyproject.toml") then
					local process = require("neotest.lib").process
					local ok, exit_code, data = pcall(process.run, { "poetry", "env", "info", "-p" }, { stdout = true })
					if ok and exit_code == 0 and data.stdout ~= "" then
						command = { vim.fs.joinpath((data.stdout:gsub("\r?\n", "")), venv_bin_dir, "python") }
					end
				end
				if not command and root_has("uv.lock") then
					local process = require("neotest.lib").process
					local ok, exit_code, data = pcall(
						process.run,
						{ "uv", "run", "python", "-c", "import sys; print(sys.executable)" },
						{ stdout = true }
					)
					if ok and exit_code == 0 and data.stdout ~= "" then
						command = { (data.stdout:gsub("[\r\n]", "")) }
					end
				end
				if not command then
					command = { nio_fn.exepath("python3") or nio_fn.exepath("python") or "python" }
				end
			end
			python_command_cache[cache_key] = command
			return command
		end

		-- The walk caches above live for the whole session, but their marker
		-- files can be created, edited, or removed mid-session, which flips
		-- adapter ownership (a new CMakeLists.txt moves files from gtest to
		-- ctest, an edited package.json moves them between jest and vitest);
		-- a save clears the caches so the next discovery re-walks.
		vim.api.nvim_create_autocmd("BufWritePost", {
			group = vim.api.nvim_create_augroup("thodha-neotest-cache", { clear = true }),
			pattern = { "package.json", "CMakeLists.txt" },
			callback = function()
				cmake_root_cache = {}
				pkg_runner_cache = {}
				nearest_pkg_cache = {}
				git_root_cache = {}
			end,
		})

		neotest.setup({
			adapters = {
				-- One adapter covers pytest AND unittest: the runner is picked
				-- per project (pytest when importable, unittest otherwise) and
				-- discovery reads both idioms from the syntax tree, so a
				-- second adapter would list every test twice. The interpreter
				-- resolves per run via the python hook above, so switching the
				-- venv with <leader>v takes effect without restarting Neovim.
				require("neotest-python")({
					dap = { justMyCode = false },
					python = resolve_python_command,
				}),
				-- The race detector needs a C toolchain; leave it off so a
				-- bare go install still runs tests.
				require("neotest-golang")({
					go_test_args = { "-v", "-count=1", "-timeout=60s" },
					testify_enabled = true,
				}),
				-- The runner gate above decides which of the two adapters
				-- claims a file; jest's isTestFile option replaces its default
				-- outright. This gate never notifies: its reads go through
				-- fs_stat and io.open with pcall-decode only, so it stays
				-- fast-event safe in discovery contexts where notifications
				-- raise E5560.
				require("neotest-jest")({
					env = { CI = true },
					isTestFile = jest_is_test_file,
				}),
				-- vitest ANDs a user is_test_file with its own package.json
				-- check, so the filename matcher lives in the wrapper.
				require("neotest-vitest")({
					env = { CI = true },
					is_test_file = vitest_is_test_file,
				}),
				require("neotest-plenary"),
				require("neotest-ctest").setup({
					is_test_file = ctest_is_test_file,
					-- The DAP strategy refuses to run without this; codelldb is
					-- the mason-installed adapter the default mason-nvim-dap
					-- handler registers once this package installs it.
					dap_adapter = "codelldb",
				}),
				require("neotest-gtest").setup({
					is_test_file = gtest_is_test_file,
				}),
			},
		})
	end,
}
