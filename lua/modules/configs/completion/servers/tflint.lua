-- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/tflint.lua
-- `tflint --langserver` loads its config once at startup from the process cwd (falling back to
-- ~/.tflint.hcl). Neovim starts a table cmd in root_dir, so list .tflint.hcl first to make the
-- nearest .tflint.hcl both the root and the config that gets loaded.
return {
	cmd = { "tflint", "--langserver" },
	root_markers = { ".tflint.hcl", ".terraform", ".git" },
}
