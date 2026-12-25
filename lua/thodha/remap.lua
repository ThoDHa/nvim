-- vim.keymap.set("n", "<leader>-", vim.cmd.Ex, { desc = 'Open up Explorer'})

-- Remap <C-c> to Escape
vim.keymap.set("i", "<C-c>", "<Esc>")
vim.keymap.set("n", "<C-w>b", "<C-w>s", { desc = "Split window" })

vim.keymap.set("v", "J", ":m '>+0<CR>gv=gv")
vim.keymap.set("v", "K", ":m '<-3<CR>gv=gv")

vim.keymap.set("n", "J", "mzJ`z")
vim.keymap.set("n", "<C-d>", "<C-d>zz")
vim.keymap.set("n", "<C-u>", "<C-u>zz")

vim.keymap.set("n", "n", "nzzzv")
vim.keymap.set("n", "N", "Nzzzv")

-- greatest remap ever
-- Paste but don't put the current text into register
vim.keymap.set("n", "<leader>d", '"_d', { desc = "Delete and don't yank to register" })
vim.keymap.set("v", "<leader>d", '"_d', { desc = "Delete and don't yank to register" })

vim.keymap.set("n", "Q", "<nop>")
vim.keymap.set("n", "<C-f>", "<cmd>silent !tmux neww tmux-sessionizer<CR>", { desc = "Create new tmux silent quietly" })

vim.keymap.set("n", "<leader>k", "<cmd>cnext<CR>zz", { desc = "Quickfix next" })
vim.keymap.set("n", "<leader>j", "<cmd>cprev<CR>zz", { desc = "Quickfix prev" })
vim.keymap.set("n", "<leader>L", "<cmd>lnext<CR>zz", { desc = "Location list next" })
vim.keymap.set("n", "<leader>l", "<cmd>lprev<CR>zz", { desc = "Location list prev" })

vim.keymap.set("n", "<leader>x", "<cmd>!chmod +x %<CR>", { silent = true })

vim.keymap.set("n", "<leader>u", "<cmd>packadd nvim.undotree | Undotree<CR>", { desc = "Undo Tree" })

vim.keymap.set("n", "<C-w>Z", "<c-w>_<c-w>|", { desc = "Maximize current window" })
vim.keymap.set("n", "<C-w>z", "<c-w>=", { desc = "Change all windows to same size" })

vim.keymap.set("n", "[d", function()
	vim.diagnostic.jump({ count = -1 })
end, { desc = "Go to previous [D]iagnostic message" })
vim.keymap.set("n", "]d", function()
	vim.diagnostic.jump({ count = 1 })
end, { desc = "Go to next [D]iagnostic message" })
vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, { desc = "Show diagnostic [E]rror messages" })
vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Open diagnostic [Q]uickfix list" })

vim.keymap.set("n", "<S-A-h>", "<C-w>>:redraw!<CR>", { desc = "Decrease window width" })
vim.keymap.set("n", "<S-A-l>", "<C-w><:redraw!<CR>", { desc = "Increase window width" })
vim.keymap.set("n", "<S-A-j>", "<C-w>+:redraw!<CR>", { desc = "Decrease window height" })
vim.keymap.set("n", "<S-A-k>", "<C-w>-:redraw!<CR>", { desc = "Increase window height" })

-- Set cwd to current file's directory
vim.keymap.set("n", "<leader>cd", function()
	vim.cmd.cd(vim.fn.expand("%:p:h"))
	vim.notify("cwd: " .. vim.fn.getcwd())
end, { desc = "Set cwd to current file's directory" })

-- Set cwd to current file's directory, recursively (root of the git project)
vim.keymap.set("n", "<leader>cD", function()
	local file_dir = vim.fn.expand("%:p:h")
	local git_root = vim.fn.systemlist("git -C " .. vim.fn.shellescape(file_dir) .. " rev-parse --show-toplevel")[1]
	if git_root and git_root ~= "" then
		vim.cmd.cd(git_root)
		vim.notify("cwd: " .. git_root .. " (project root)")
	else
		vim.cmd.cd(file_dir)
		vim.notify("cwd: " .. file_dir .. " (no git root, file's directory)")
	end
end, { desc = "Set cwd to project root (git) or file's directory" })

-- Go up one directory from cwd
vim.keymap.set("n", "<leader>cu", function()
	vim.cmd.cd("..")
	vim.notify("cwd: " .. vim.fn.getcwd())
end, { desc = "Go up one directory" })
