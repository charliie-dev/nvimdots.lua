return function()
	local gen_spec = require("mini.ai").gen_spec
	require("modules.utils").load_plugin("mini.ai", {
		-- The af/if/ac/ic mappings (keymap/edit.lua) select Treesitter functions and classes. Typing
		-- `a`/`i` and the id slower than 'timeoutlen' lands here instead, so point f and c at the same
		-- nodes; mini.ai's function call moves to F.
		custom_textobjects = {
			f = gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
			c = gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
			F = gen_spec.function_call(),
		},

		mappings = {
			around = "a",
			inside = "i",

			-- Next/last textobjects. an/in stay Neovim's incremental selection (parent/child syntax
			-- node); search_method below already falls back to the next textobject.
			around_next = "",
			inside_next = "",
			around_last = "al",
			inside_last = "il",

			goto_left = "g[",
			goto_right = "g]",
		},

		n_lines = 50,

		search_method = "cover_or_next",

		silent = false,
	})
end
