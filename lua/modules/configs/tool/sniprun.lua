return function()
	require("modules.utils").load_plugin("sniprun", {
		borders = "single",
		inline_messages = 0,
		interpreter_options = {},
		display = {
			"Classic",
			-- Ok and error results as virtual text (multiline is shortened). Not "VirtualTextOk" plus
			-- "VirtualTextErr": sniprun sorts the modes and the error pass clears an OK result's text.
			"VirtualText",
			-- Multi-line results also in a floating window; one-line results only as virtual text
			"LongTempFloatingWindow",
		},
	})
end
