return function()
	require("modules.utils").load_plugin("smart-splits", {
		resize = {
			amount = 3,
		},
		ignored_buftypes = {
			"nofile",
			"quickfix",
			"prompt",
		},
		ignored_filetypes = { "oil" },
	})
end
