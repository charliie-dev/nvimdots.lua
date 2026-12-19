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
			uppercase = true,
			current = true,
			distance = true,
			-- Upstream default is off
			rainbow = {
				enabled = true,
				-- Tailwind shade / 100 (5 = 500); 1-9 map to palette entries
				shade = 5,
			},
		},
		modes = {
			search = { enabled = false },
			char = {
				enabled = true,
				autohide = false,
				-- Upstream default is off
				jump_labels = true,
				multi_line = true,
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
