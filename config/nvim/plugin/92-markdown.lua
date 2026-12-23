-- No latex parser/utftex/latex2text installed; skip LaTeX math rendering.
vim.g.render_markdown_config = {
	latex = { enabled = false },
}

vim.pack.add({ "https://github.com/MeanderingProgrammer/render-markdown.nvim" })
