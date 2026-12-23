vim.api.nvim_create_autocmd("PackChanged", {
	callback = function(ev)
		local name, kind = ev.data.spec.name, ev.data.kind
		if name == "nvim-treesitter" and kind == "update" then
			if not ev.data.active then
				vim.cmd.packadd("nvim-treesitter")
			end
			vim.cmd("TSUpdate")
		end
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = "*",
	callback = function()
		-- No-op for filetypes without an installed parser; only then set indentexpr.
		if not pcall(vim.treesitter.start) then
			return
		end
		-- Leave builtin indent scripts (lua, python, ...) in charge when present.
		if vim.bo.indentexpr == "" then
			vim.bo.indentexpr = require("nvim-treesitter").indentexpr
		end
	end,
})

vim.pack.add({ { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" } })

require("nvim-treesitter").install({
	"lua",
	"vim",
	"python",
	"go",
	"typescript",
	"tsx",
	"yaml",
	"html",
	"css",
	"markdown",
	"markdown_inline",
	"bash",
	"dockerfile",
	"gitignore",
	"rust",
	"sql",
	"csv",
	"fish",
	"json",
	"json5",
	"nix",
	"toml",
	"typst",
	"helm",
})

-- local tsc = require("nvim-treesitter.config")
-- tsc.setup({
-- 			sync_install = true,
-- 			auto_install = true,
-- 			ignore_install = {},
-- 			modules = {},
-- 			highlight = {
-- 				enable = true,
-- 			},
-- 			indent = {
-- 				enable = true,
-- 			},
-- 			autotag = {
-- 				enable = true,
-- 			},
-- 			ensure_installed = {
-- 				"lua",
-- 				"vim",
-- 				"python",
-- 				"go",
-- 				"typescript",
-- 				"tsx",
-- 				"yaml",
-- 				"html",
-- 				"css",
-- 				"markdown",
-- 				"markdown_inline",
-- 				"bash",
-- 				"dockerfile",
-- 				"gitignore",
-- 				"rust",
-- 				"sql",
-- 				"csv",
-- 				"fish",
-- 				"json",
-- 				"json5",
-- 				"jsonc",
-- 				"nix",
-- 				"toml",
--       }
-- })
