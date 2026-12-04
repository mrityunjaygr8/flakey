vim.pack.add({ "https://github.com/smart-splits-nvim/smart-splits.nvim" })
vim.pack.add({ "https://github.com/smart-splits-nvim/backend-kitty" })
vim.pack.add({ "https://github.com/smart-splits-nvim/backend-wezterm" })

local ssw = require("smart-splits-backend-wezterm")
local ss = require("smart-splits")

ssw.setup({})

-- Rex panes have no Neovim plugin, so ask the `rex` CLI to move focus when
-- Neovim hits its own edge. The WezTerm backend's detect() is false outside
-- WezTerm, so this one takes over inside Rex.
local rex = {
	name = "rex",
	protocol_version = "3.0.0",
	detect = function()
		return vim.env.REX_BLOCK ~= nil and #vim.env.REX_BLOCK > 0
	end,
	move = function(direction)
		local ok, result = pcall(function()
			return vim.system({ "rex", "focus", direction }, { text = true }):wait()
		end)
		return ok and result.code == 0
	end,
}

ss.setup({
	mux = {
		backend = { "smart-splits-backend-wezterm", rex },
	},
})

local map = vim.keymap.set

-- move between nvim windows / kitty splits
map("n", "<c-h>", ss.move_cursor_left, { desc = "Move to split left" })
map("n", "<c-j>", ss.move_cursor_down, { desc = "Move to split down" })
map("n", "<c-k>", ss.move_cursor_up, { desc = "Move to split up" })
map("n", "<c-l>", ss.move_cursor_right, { desc = "Move to split right" })
