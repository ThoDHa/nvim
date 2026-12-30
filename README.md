# Neovim Configuration

This repository holds a personal Neovim configuration written in Lua and managed by lazy.nvim, documented here as the owner's reference. All code lives under the `lua/thodha` module; `init.lua` is the single entry point that requires it.

## Layout

| File | Role |
| --- | --- |
| `init.lua` | Entry point; `require("thodha")` and nothing else |
| `lua/thodha/init.lua` | Module entry; loads `set`, then `remap`, then `lazy_init`, then adds two global autocmds: a CursorHoldI hook that refreshes `undolevels` so insert-mode undo stays granular, and yank highlighting via `vim.hl.on_yank()` |
| `lua/thodha/set.lua` | Options and globals: leader is Space, tabs are 4 columns expanded to spaces, persistent undo under `stdpath("data")/undodir`, system clipboard integration, splits open right/below, `python3_host_prog` pinned to the data-area venv, Ruby and Perl providers disabled |
| `lua/thodha/remap.lua` | Core editor keymaps (motion, window, quickfix, diagnostics), documented below |
| `lua/thodha/lazy_init.lua` | lazy.nvim bootstrap; clones the manager on first start and loads the specs from the `thodha.lazy` module directory |
| `lua/thodha/lazy/*.lua` | One spec file per plugin, except `colorscheme.lua`, which carries the active and secondary colorscheme: 30 plugin entries across 29 spec files; `lua/thodha/lazy/init.lua` is the 30th file, an empty placeholder that lets the module path resolve |

## Requirements and bootstrap

The version floor is derived from what the config uses, not asserted: it depends on the 0.11+ native LSP API (`vim.lsp.config`/`vim.lsp.enable`), `vim.hl` (yank highlighting), `vim.diagnostic.jump`, and the dist nvim.undotree plugin that `<leader>u` packadds; 0.13 is the version the config is developed and tested against.

Nothing is checked in under the plugin directory: on the first start `lua/thodha/lazy_init.lua` clones lazy.nvim (stable branch) into `stdpath("data")/lazy/lazy.nvim` if it is missing, prepends it to the runtimepath, and installs every spec in `lua/thodha/lazy/` at the versions pinned by `lazy-lock.json`.

The Mason stack auto-installs the tool set: `mason-tool-installer` in `lua/thodha/lazy/lsp.lua` installs the configured LSP servers (`clangd`, `ty`, `helm_ls`, `lua_ls`) plus `bash-language-server`, `black`, `clang-format`, `js-debug-adapter`, `codelldb`, `debugpy`, `djlint`, `eslint-lsp`, `eslint_d`, `harper-ls`, `isort`, `jdtls`, `jq`, `kube-linter`, `markdownlint`, `marksman`, `ruff`, and `stylua`, so servers, formatters, linters, and debug adapters appear without manual setup.

Two external tools matter: `git` (the lazy.nvim bootstrap and plugin updates) and `make` (builds telescope-fzf-native; the spec is `cond`-guarded and skips the plugin entirely when `make` is absent, leaving telescope on its built-in sorter).

## Keymap reference

The leader key is Space. which-key.nvim pops up the available maps after any prefix, with these group labels from `lua/thodha/lazy/whichkey.lua`: `<leader>g` [G]it, `<leader>s` [S]earch, `<leader>f` [F]ormat, `<leader>d` [D]ebug, `<leader>h` [H]arpoon, `<leader>v` [V]env, `<leader>t` [T]rouble/Toggle, `<leader>e` [E]rrors/Diagnostics, `<leader>r` [R]un tests, and bare `s` [S]urround/Flash (n/x/o).

Descriptions in the tables below are the `desc` value from the mapping's source, followed by a short annotation of the mapped action. Mappings defined without a `desc` are described by behavior and marked (no desc). The LSP maps are buffer-local and exist only while a language server is attached. Most section titles name the spec file that defines the maps in parentheses; files outside `lua/thodha/lazy/` are named by full path, the multi-source Search section names its sources in the intro prose instead of the title, and sections that draw on several plugins without a single spec file (such as Colorscheme, sessions, and file manager) annotate the source per row. When a mapping's `desc` changes in the config, the README row changes in the same commit; the verbatim contract is maintained by hand.

### Core maps, quickfix, and diagnostics (`lua/thodha/remap.lua`)

| Keys | Mode | Action |
| --- | --- | --- |
| `<leader>d` | n, v | Delete and don't yank to register (deletes into the blackhole register `"_"`) |
| `<leader>k` | n | Quickfix next (`:cnext`, cursor re-centered) |
| `<leader>j` | n | Quickfix prev (`:cprev`, cursor re-centered) |
| `<leader>L` | n | Location list next (`:lnext`, cursor re-centered) |
| `<leader>l` | n | Location list prev (`:lprev`, cursor re-centered) |
| `<leader>x` | n | (no desc) runs `chmod +x` on the current file; the mapping is silent (`{ silent = true }`, no command-line echo), but the `:!` shell output and its Press ENTER prompt still display |
| `<leader>u` | n | Undo Tree (`:packadd nvim.undotree` then `:Undotree`; undotree ships with Neovim) |
| `<leader>e` | n | Show diagnostic [E]rror messages (opens the diagnostic float) |
| `<leader>q` | n | Open diagnostic [Q]uickfix list (calls `vim.diagnostic.setloclist`, which fills the window's location list) |
| `[d` | n | Go to previous [D]iagnostic message |
| `]d` | n | Go to next [D]iagnostic message |
| `<C-f>` | n | Create new tmux silent quietly (opens a new tmux window running tmux-sessionizer) |

### Motion and editing (`lua/thodha/remap.lua`)

| Keys | Mode | Action |
| --- | --- | --- |
| `J` | n | Joins the next line, keeping the cursor column (``mzJ`z``; no desc) |
| `n` / `N` | n | Next/previous search match with the match centered (`nzzzv` / `Nzzzv`; no desc) |
| `<C-d>` / `<C-u>` | n | Half-page down/up with the cursor re-centered (`zz`; no desc) |
| `J` / `K` | v | Moves the selected lines down/up (`:m '>+0` / `:m '<-3`, reselect and reindent; no desc) |
| `<C-c>` | i | Acts as Escape (no desc) |
| `Q` | n | Disabled via `<nop>` (no desc) |

### Window management (`lua/thodha/remap.lua`, `lua/thodha/lazy/vim_tmux_navigator.lua`)

| Keys | Mode | Action |
| --- | --- | --- |
| `<C-w>b` | n | Split window (horizontal split via `<C-w>s`) |
| `<C-w>Z` | n | Maximize current window (`<c-w>_<c-w>\|`) |
| `<C-w>z` | n | Change all windows to same size (`<c-w>=`) |
| `<S-A-h>` | n | Decrease window width (sends `<C-w>>`) |
| `<S-A-l>` | n | Increase window width (sends `<C-w><`) |
| `<S-A-j>` | n | Decrease window height (sends `<C-w>+`) |
| `<S-A-k>` | n | Increase window height (sends `<C-w>-`) |
| `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` | n | Moves to the Neovim split or tmux pane in that direction (vim-tmux-navigator; no desc) |
| `<C-\>` | n | Moves to the previously visited split or tmux pane (vim-tmux-navigator; no desc) |

The four `<S-A>` resize descs quote the source verbatim. The commands they send widen (`>`), narrow (`<`), grow taller (`+`), and shrink (`-`), so each desc reads opposite to the behavior of the command it names; the descs are kept as written here; correcting them in `remap.lua` is a pending config change that must also update this note.

### Search: `<leader>s`, `<leader>S`, `<leader>/`, `<leader><leader>`

telescope.nvim provides the search pickers:

| Keys | Mode | Action |
| --- | --- | --- |
| `<leader>sh` | n | [S]earch [H]elp (help tags) |
| `<leader>sk` | n | [S]earch [K]eymaps |
| `<leader>sf` | n | [S]earch [F]iles |
| `<leader>ss` | n | [S]earch [S]elect Telescope (lists the pickers themselves) |
| `<leader>sw` | n | [S]earch current [W]ord (grep the word under the cursor) |
| `<leader>sg` | n | [S]earch by [G]rep (live grep) |
| `<leader>sG` | n | [S]earch by [G]rep in file's directory (recursive) |
| `<leader>sd` | n | [S]earch [D]iagnostics |
| `<leader>sr` | n | [S]earch [R]esume (reopens the last picker) |
| `<leader>s.` | n | [S]earch Recent Files ("." for repeat) |
| `<leader>s/` | n | [S]earch [/] in Open Files (live grep restricted to open buffers) |
| `<leader>sn` | n | [S]earch [N]eovim files (find_files inside this config directory) |
| `<leader><leader>` | n | [ ] Find and delete buffers (buffer picker; `<C-d>` in the prompt deletes the selected buffer) |
| `<leader>/` | n | [/] Fuzzily search in current buffer (dropdown, no previewer) |

grug-far.nvim extends the prefix for search-and-replace:

| Keys | Mode | Action |
| --- | --- | --- |
| `<leader>S` | n, v | Search and Replace (opens the grug-far workspace) |
| `<leader>spw` | n | Search current word (prefills the search with the word under the cursor) |
| `<leader>spw` | v | Search selection (prefills the visual selection) |
| `<leader>spp` | n | Search current file (prefills the path with `%`) |

nvim-dap keeps three debug maps under the same prefix:

| Keys | Mode | Action |
| --- | --- | --- |
| `<leader>sb` | n | Debug: Toggle Breakpoint |
| `<leader>sB` | n | Debug: Toggle Conditional Breakpoint (prompts for the condition) |
| `<leader>sD` | n | Debug: Toggle UI (nvim-dap-ui) |

### Tests: `<leader>r` and `[r` / `]r` (`neotest.lua`)

| Keys | Mode | Action |
| --- | --- | --- |
| `<leader>rr` | n | Run nearest test |
| `<leader>rd` | n | Debug nearest test (runs under nvim-dap) |
| `<leader>rf` | n | Run test file |
| `<leader>rA` | n | Run all tests (one suite per language with discovered tests) |
| `<leader>rl` | n | Rerun last test run |
| `<leader>ra` | n | Attach to running test |
| `<leader>ro` | n | Show test output |
| `<leader>rs` | n | Show test summary |
| `<leader>rp` | n | Toggle test output panel |
| `<leader>rx` | n | Stop running tests |
| `]r` | n | Next failed test |
| `[r` | n | Previous failed test |

The two C/C++ adapters are partitioned by CMake root: files under a `CMakeLists.txt` directory run through CTest (which needs a configured CMake build for `ctest -N` to know the tests), and the same filename patterns in standalone projects run through the GoogleTest adapter against its configured or discovered test executables. Jest and Vitest claim `.spec`/`.test` files by the nearest `package.json`: a package naming both runners is handled by both, and a package naming neither inherits the git root's runner. The Python interpreter is re-resolved on every run, so switching the venv with `<leader>v` applies to the next test run without restarting Neovim. Debugging works out of the box for Python (debugpy) and JavaScript (`js-debug-adapter`) via Mason; CTest debugging uses Mason's codelldb; debugging Go tests additionally requires installing leoluz/nvim-dap-go and Delve, which this config deliberately does not bundle so machines without Go development keep a clean error instead of a missing-toolchain requirement.

### Python venv: `<leader>v` (`venv-selector.lua`)

| Keys | Mode | Action |
| --- | --- | --- |
| `<leader>v` | n | Runs `:VenvSelect` (no desc in source; the which-key group labels the prefix [V]env) |

### Trouble: `<leader>t` and `[t` / `]t` (`trouble.lua`)

| Keys | Mode | Action |
| --- | --- | --- |
| `<leader>tt` | n | Trouble (toggles the diagnostics sidebar) |
| `]t` | n | Trouble next (jump, skipping groups) |
| `[t` | n | Trouble previous (jump, skipping groups) |

### Format: `<leader>f` (`conform.lua`)

| Keys | Mode | Action |
| --- | --- | --- |
| `<leader>f` | all modes | [F]ormat buffer (async conform.nvim run with LSP fallback; formatting also runs on save with a 5 s timeout) |

### Git: `<leader>gs` and `<leader>dv` (`fugitive.lua`, `diffview.lua`)

| Keys | Mode | Action |
| --- | --- | --- |
| `<leader>gs` | n | Git status (vim-fugitive `:Git`) |
| `<leader>dv` | n | Toggle DiffView (opens the diffview tab, or closes it when one is open) |

### Harpoon (`harpoon.lua`)

| Keys | Mode | Action |
| --- | --- | --- |
| `<leader>H` | n | Harpoon File (adds the current file to the list) |
| `<leader>h` | n | Harpoon Quick Menu (toggles the list menu, which saves on toggle) |
| `<leader>1` .. `<leader>5` | n | Selects harpoon slot 1–5; the desc is the literal `which_key_ignore`, which hides the slots from which-key |

### Debug adapter: `<F5>`–`<F8>` and `<leader>da` (`nvim-dap.lua`)

| Keys | Mode | Action |
| --- | --- | --- |
| `<F5>` | n | Debug: Launch file / Continue (with a live session it continues; without one it launches the current file directly when a "Launch file" or "LLDB: Launch" config exists for the filetype, otherwise it shows the configuration picker) |
| `<F6>` | n | Debug: Step Into |
| `<F7>` | n | Debug: Step Over |
| `<F8>` | n | Debug: Step Out |
| `<leader>da` | n | Debug: Attach |

### Markview: `<leader>m` (`markview.lua`)

| Keys | Mode | Action |
| --- | --- | --- |
| `<leader>ms` | n | Markview split toggle |
| `<leader>mt` | n | Markview toggle |

### Colorscheme, sessions, and file manager

| Keys | Mode | Action |
| --- | --- | --- |
| `<leader>cs` | n | [ ] Change Color Scheme (telescope colorscheme picker; defined in the tokyonight spec) |
| `<leader>Ss` | n | [S]ession [s]earch (auto-session lens over saved sessions) |
| `<leader>-` | n | Open parent directory (canola.nvim floating oil buffer) |

### opencode: `<leader>p` (`opencode.lua`)

| Keys | Mode | Action |
| --- | --- | --- |
| `<leader>pa` | n, x | Ask opencode (sends `@this:` and submits) |
| `<leader>px` | n, x | Execute opencode action… (opens the action picker) |
| `<leader>pt` | n, t | Toggle opencode (terminal) |
| `<leader>pr` | n, x | Add range to opencode (operator form, `expr`) |
| `<leader>pl` | n | Add line to opencode (operator form, `expr`) |
| `<leader>pu` | n | opencode half page up |
| `<leader>pd` | n | opencode half page down |

### LSP buffer maps (`lsp.lua`, on LspAttach)

Every desc below carries the prefix `LSP: ` in source; the prefix is kept here verbatim.

| Keys | Mode | Action |
| --- | --- | --- |
| `gd` | n | LSP: [G]oto [D]efinition (telescope) |
| `gD` | n | LSP: [G]oto [D]eclaration |
| `grr` | n | LSP: [G]oto [R]eferences (telescope; replaces the native global default while an LSP is attached) |
| `gI` | n | LSP: [G]oto [I]mplementation (telescope) |
| `K` | n | LSP: Hover Documentation |
| `<leader>ca` | n | LSP: [C]ode [A]ction (filtered to quickfix, refactor, and source kinds) |
| `<leader>D` | n | LSP: Type [D]efinition (telescope) |
| `<leader>ds` | n | LSP: [D]ocument [S]ymbols (telescope) |
| `<leader>ws` | n | LSP: [W]orkspace [S]ymbols (telescope) |
| `<leader>K` | n | LSP: Signature Documentation |
| `<leader>wa` | n | LSP: [W]orkspace [A]dd Folder |
| `<leader>wr` | n | LSP: [W]orkspace [R]emove Folder |
| `<leader>wl` | n | LSP: [W]orkspace [L]ist Folders (prints the folder list) |
| `<leader>th` | n | LSP: [T]oggle Inlay [H]ints (defined only when the attached server provides inlay hints) |
| `<leader>tv` | n | LSP: [T]oggle [V]irtual Text (toggles diagnostic virtual text and underline) |

The native defaults from `:h lsp-defaults` stay reachable on attached buffers: the global gr-family (`grn` rename, `gra` code action, `gri` implementation, `grt` type definition, `grx` codelens run, `gO` document symbols) is intact, insert-mode `CTRL-S` gives signature help, and bare `gr` maps nothing, so the family carries no timeout overlap. `grr` is the one family member this config replaces, buffer-locally with the Telescope references picker above. Rename has no custom mapping: the former `<leader>rn` was a strict duplicate of the native `grn` and was removed; the native global default is the rename key.

### Flash motion (`flash.lua`)

| Keys | Mode | Action |
| --- | --- | --- |
| `s` | n, x, o | Flash (labeled jump to any visible text) |
| `S` | n, x, o | Flash Treesitter (selects around a treesitter node) |
| `r` | o | Remote Flash (operator applies at the jumped position) |
| `R` | o, x | Treesitter Search |
| `<C-s>` | c | Toggle Flash Search (inside command-line searching) |

### Surround: mini.surround defaults (`mini.lua`)

mini.surround is enabled with defaults (`require("mini.surround").setup()`), so these maps belong to the plugin rather than to lines in this repo:

| Keys | Mode | Action |
| --- | --- | --- |
| `sa` | n, x | Add a surround around a textobject (prompts for the pair) |
| `sd` | n, x | Delete an existing surround (prompts for the pair) |
| `sr` | n, x | Replace a surround (prompts for old and new pair) |
| `sf` | n, x | Find the nearest surround to the right |
| `sF` | n, x | Find the nearest surround to the left |
| `sh` | n, x | Highlight surrounding pairs temporarily |
| `sn` | n, x | Update `MiniSurround.config.n_lines` |

### Completion insert maps (`blink.lua` opts)

blink.cmp uses the `default` keymap preset plus three overrides, active in insert mode while completion is open:

| Keys | Mode | Action |
| --- | --- | --- |
| `<C-f>` | i | Accepts the selected completion (`select_and_accept`, falling back to the built-in behavior) |
| `<C-u>` | i | Scrolls the documentation window up (`scroll_documentation_up`) |
| `<C-d>` | i | Scrolls the documentation window down (`scroll_documentation_down`) |

## Plugin overview

The table summarizes what each spec under `lua/thodha/lazy/` provides.

| Plugin (spec file) | Provides |
| --- | --- |
| telescope.nvim (`telescope.lua`) | Fuzzy finder over files, buffers, help tags, grep results, diagnostics, and LSP symbols; fzf-native sorting (built with make when available), ui-select integration, and a near-fullscreen vertical layout |
| nvim-lspconfig + Mason (`lsp.lua`) | Language server attachment on buffer open with Mason-managed auto-install of servers and tools; fidget shows LSP progress; lazydev types the Neovim API inside config Lua |
| blink.cmp (`blink.lua`) | Autocompletion engine drawing from LSP, path, snippet (friendly-snippets), and buffer sources, with signature help and the insert-mode maps above |
| conform.nvim (`conform.lua`) | Per-filetype formatting (clang-format, stylua, black + isort, djlint, jq, markdownlint) run asynchronously with LSP formatting as fallback |
| nvim-lint (`lint.lua`) | Per-filetype linting (markdownlint, djlint, ruff, eslint_d, kube-linter) on BufEnter, BufWritePost, and InsertLeave |
| neotest (`neotest.lua`) | One test interface over pytest/unittest, Go (with testify), Jest, Vitest, plenary-busted, CTest, and GoogleTest |
| nvim-dap (`nvim-dap.lua`) | Debug Adapter Protocol client with dap-ui (scopes, breakpoints, stacks, watches, console), virtual text, Mason-wired adapters (codelldb, js-debug-adapter, debugpy), and the Python interpreter shield described below |
| trouble.nvim (`trouble.lua`) | Sidebar listing diagnostics, opened with `<leader>tt` and navigated with `[t` / `]t` |
| todo-comments.nvim (`todo_comments.lua`) | Highlights TODO/FIXME-style keywords in loaded buffers |
| flash.nvim (`flash.lua`) | Labeled-jump motion to any visible text, treesitter node selection, and a search-integrated toggle |
| mini.nvim (`mini.lua`) | mini.surround (surround pair editing), mini.pairs (auto-closing brackets), and mini.ai (extended textobjects with a 500-line search range) |
| harpoon (`harpoon.lua`) | Bookmarks a handful of files and jumps to slot 1–5 instantly; the menu saves on toggle |
| grug-far.nvim (`grug-far.lua`) | Interactive global search-and-replace with prefills for the current word, selection, and file |
| diffview.nvim (`diffview.lua`) | Tabbed Git status, file history, and merge views |
| vim-fugitive (`fugitive.lua`) | The `:Git` command family (status, diffsplit, read/write, grep, move/delete, browse) inside Neovim |
| gitsigns.nvim (`gitsigns.lua`) | Added/changed/removed line marks in the sign column (`+`, `~`, `_`, `‾`) |
| canola.nvim (`canola.lua`) | oil.nvim-based floating file manager that edits the filesystem like a normal buffer, hidden files shown |
| snacks.nvim (`snacks.lua`) | Input, picker, and floating terminal modules; `ui_select` is disabled so telescope's ui-select keeps `vim.ui.select` once telescope loads |
| opencode.nvim (`opencode.lua`) | Sends prompts, files, and selections to the OpenCode coding agent from inside Neovim, using snacks for its UI |
| auto-session (`autosession.lua`) | Saves and restores a session per working directory automatically; pager input is detected through a StdinReadPre handler so `MANPAGER`-style use does not trigger a restore |
| venv-selector.nvim (`venv-selector.lua`) | Telescope picker over Python virtualenvs that rewires LSP and debugging on switch |
| vim-tmux-navigator (`vim_tmux_navigator.lua`) | `<C-hjkl>` moves seamlessly across Neovim splits and tmux panes |
| which-key.nvim (`whichkey.lua`) | Keymap discovery popups with the labeled groups listed at the top of the keymap reference |
| rose-pine (`colorscheme.lua`) | The active colorscheme (dark main variant, foam comments), applied before the first draw |
| tokyonight (`colorscheme.lua`) | Secondary colorscheme (moon style) that also provides the `<leader>cs` picker entry |
| lualine.nvim (`lualine.lua`) | Statusline showing mode, buffer info, and diagnostics |
| indent-blankline.nvim (`indent_blankline.lua`) | Indentation guide lines |
| vim-sleuth (`sleuth.lua`) | Detects shiftwidth and expandtab from neighboring buffers |
| nvim-treesitter (`treesitter.lua`, main branch) | Installs 16 parsers on demand (vim, vimdoc, gitcommit, bash, markdown, html, js/ts/tsx, python, go, c/cpp, htmldjango, lua, markdown_inline) and starts highlighting plus indentexpr per filetype |
| markview.nvim (`markview.lua`) | Renders markdown buffers with preview-like styling for headings, lists, code blocks, and links |

## Python venv, testing, and debugging integration

`<leader>v` opens venv-selector's Telescope picker over discovered virtualenvs (active environment, project-local `.venv`, and tool-managed environments).

On activation two things happen. The plugin's default hook restarts LSP clients against the new interpreter, so completion and diagnostics follow the switch. This repo's `on_venv_activate_callback` then empties `dap.configurations.python` and calls `require("dap-python").setup(python)` with the chosen interpreter; the reset matters because every dap-python `setup()` call appends another full set of launch configs, so without it each switch would stack duplicates.

When the debugger starts without a prior `<leader>v` pick, the Python shield in `nvim-dap.lua` resolves the interpreter: the session's `$VIRTUAL_ENV` first, then a project-local `.venv/bin/python` found by walking up from the current file, then plain `python3`. Mason's own debugpy Python is deliberately bypassed because it lacks the project's packages, and a nulled `python` handler in mason-nvim-dap keeps later Mason installs from rewriting `dap.adapters.python` with it.

neotest's Python adapter resolves the interpreter the same way (session `VIRTUAL_ENV`, project-local `.venv`, then poetry/pipenv/uv, then system Python), so `<leader>rr` and `<leader>rf` run pytest or unittest under the same environment the debugger uses.

`<leader>rd` (debug nearest test) explicitly loads nvim-dap before handing the run to neotest's `dap` strategy, because that strategy does an unguarded `require("dap")` at run time and the debug keypress should own that dependency load.

The composition, in short: one `<leader>v` switch moves the interpreter for LSP completion and diagnostics, for neotest runs, and for `<F5>` debug sessions, with `<leader>sD` toggling the debug UI and `<leader>rd` debugging a single test under the selected venv.
