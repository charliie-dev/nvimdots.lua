local is_mise_config = require("modules.utils.mise").is_config

-- Treesitter predicate for the `run` injections in after/queries/toml/injections.scm: a mise config
-- file, or any TOML file under a .mise/ directory (task files included from there)
require("vim.treesitter.query").add_predicate("is-mise?", function(_, _, bufnr, _)
	local filepath = vim.api.nvim_buf_get_name(tonumber(bufnr) or 0)
	return is_mise_config(filepath) or filepath:find("/.mise/", 1, true) ~= nil
end, { force = true, all = false })
