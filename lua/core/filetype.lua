-- go.nvim's ftdetect (sourced by lazy.nvim during setup) runs `set filetype=` on BufRead for *.tmpl,
-- *.gotext, *.gohtml and *.mod. That overrides Neovim's own detection after the fact, so .env.tmpl
-- became a Go template and every *.mod file gomod. Drop those autocmds and register the Go template
-- extensions with vim.filetype.add instead: Neovim's patterns, such as `^%.env%.` -> env, are then
-- matched before extensions, and go.mod, go.sum, go.work and go.work.sum keep Neovim's detection.
-- Must run after require("core.pack"), once lazy.nvim has sourced the ftdetect files.
vim.api.nvim_clear_autocmds({
	group = "filetypedetect",
	event = { "BufRead", "BufNewFile" },
	pattern = { "*.go", "*.s", "*.tmpl", "*.gotext", "*.gohtml", "*.mod", "*.MOD", "go.sum", "go.work", "go.work.sum" },
})
vim.filetype.add({
	extension = {
		tmpl = "gotexttmpl",
		gotext = "gotexttmpl",
		gohtml = "gohtmltmpl",
	},
})
