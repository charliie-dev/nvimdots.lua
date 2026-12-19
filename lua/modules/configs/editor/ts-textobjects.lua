return function()
	require("modules.utils").load_plugin("nvim-treesitter-textobjects", {
		select = {
			lookahead = true,
			lookbehind = false,
			include_surrounding_whitespace = false,
			selection_modes = {
				["@parameter.outer"] = "v",
				["@function.outer"] = "V",
				["@class.outer"] = "<c-v>",
			},
		},
		move = {
			set_jumps = true,
		},
	})
end
