-- https://ewhauser.github.io/shuck/docs/lsp/
-- Installed via mise (`github:ewhauser/shuck`), not Mason. This override
-- excludes zsh and uses project-specific root markers.
--
-- Shuck's zsh dialect misparses some zsh-isms, so zsh files remain on `zsh -n`
-- (nvim-lint) until its zsh support improves.
--
-- No `ksh` entry: Neovim's shell detection always resolves korn scripts to
-- filetype `sh` and only records the dialect in `b:is_kornshell`.
--
-- otter.nvim lints embedded shell (mise `run` strings, …) in a hidden
-- `<file>.otter.sh` buffer that keeps the host file's line numbers, so the
-- shebang never sits on line 1. `shuck/shuck.toml` in this config directory maps
-- those buffers to bash and drops C075; `shuck server` ignores `--config`
-- overrides, so it is loaded as the user config through SHUCK_CONFIG_HOME, which
-- only this LSP client sets. A project's own shuck.toml still takes precedence.
return {
	cmd = { "shuck", "server" },
	cmd_env = { SHUCK_CONFIG_HOME = vim.fn.stdpath("config") .. "/shuck" },
	filetypes = { "sh", "bash" },
	root_markers = { ".shuck.toml", "shuck.toml", ".git" },
}
