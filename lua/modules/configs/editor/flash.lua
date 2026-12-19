return function()
	local function set_label_hl()
		vim.api.nvim_set_hl(
			0,
			"FlashLabel",
			{ underline = true, bold = true, fg = "Orange", bg = "NONE", ctermfg = "Red", ctermbg = "NONE" }
		)
	end
	set_label_hl()

	require("modules.utils").load_plugin("flash", {
		labels = "asdfghjklqwertyuiopzxcvbnm",
		label = {
			-- allow uppercase labels
			uppercase = true,
			-- add a label for the first match in the current window.
			-- you can always jump to the first match with `<CR>`
			current = true,
			-- for the current window, label targets closer to the cursor first
			distance = true,
			-- Enable this to use rainbow colors to highlight labels
			-- Can be useful for visualizing Treesitter ranges.
			rainbow = {
				enabled = true,
				-- number between 1 and 9
				shade = 5,
			},
		},
		modes = {
			search = { enabled = false },
			-- options used when flash is activated through
			-- `f`, `F`, `t`, `T` motions
			char = {
				enabled = true,
				-- hide after jump when not using jump labels
				autohide = false,
				-- show jump labels
				jump_labels = true,
				-- set to `false` to use the current line only
				multi_line = true,
				-- When using jump labels, don't use these keys
				-- This allows using those keys directly after the motion
				label = { exclude = "hjkliardc" },
				-- Remove `;` and `,` to let treesitter-textobjects handle repeat
				keys = { "f", "F", "t", "T" },
			},
		},
	})

	-- A theme change clears FlashLabel and flash only restores its default link; reapply the override
	vim.api.nvim_create_autocmd("ColorScheme", {
		group = vim.api.nvim_create_augroup("FlashLabelHl", { clear = true }),
		callback = set_label_hl,
	})
end
