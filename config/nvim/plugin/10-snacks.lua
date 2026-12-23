vim.pack.add({ "https://github.com/folke/snacks.nvim" })

local s = require("snacks")
s.setup({
	bigfile = { enabled = true },
	explorer = { enabled = true, replace_netrw = true },
	indent = { enabled = true, animate = { enabled = false } },
	input = { enabled = true },
	lazygit = { enabled = true },
	picker = { enabled = true },
	notifier = { enabled = true },
	quickfile = { enabled = true },
	scope = { enabled = true },
	statuscolumn = { enabled = true },
	words = { enabled = true },
})

-- Route vim.ui prompts through snacks (floating input / fuzzy picker).
vim.ui.select = s.picker.select
require("snacks.input").enable()

local wk = require("which-key")

wk.add({
	{
		"<leader>ee",
		function()
			s.explorer()
		end,
		desc = "Toggle Explorer",
	},
	{
		"<leader>lg",
		function()
			s.lazygit()
		end,
		desc = "Open [L]azy[G]it",
		group = "[L]azy[G]it",
	},
	{
		"<leader>sb",
		function()
			s.picker.buffers()
		end,
		desc = "Buffers",
	},
	{
		"<leader>sf",
		function()
			s.picker.files()
		end,
		desc = "Find Files",
	},
	{
		"<leader>ss",
		function()
			s.picker.grep()
		end,
		desc = "Grep",
	},
	{
		"<leader><space>",
		function()
			s.picker.smart()
		end,
		desc = "Smart Find Files",
	},
})
