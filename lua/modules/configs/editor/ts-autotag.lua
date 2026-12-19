return function()
	require("modules.utils").load_plugin("nvim-ts-autotag", {
		opts = {
			enable_close = true,
			enable_rename = true,
			enable_close_on_slash = false,
		},
		per_filetype = {
			-- The language server's linked editing renames html closing tags (core/event.lua)
			["html"] = {
				enable_close = true,
				enable_rename = false,
			},
		},
	})
end
