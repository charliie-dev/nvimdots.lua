return function()
	require("modules.utils").load_plugin("neogen", {
		snippet_engine = "mini",
		enabled = true,
		input_after_comment = true,
		languages = {
			lua = {
				template = {
					annotation_convention = "emmylua",
				},
			},
			python = {
				template = {
					annotation_convention = "google_docstrings",
				},
			},
			rust = {
				template = {
					annotation_convention = "rustdoc",
				},
			},
			javascript = {
				template = {
					annotation_convention = "jsdoc",
				},
			},
			typescript = {
				template = {
					annotation_convention = "tsdoc",
				},
			},
			typescriptreact = {
				template = {
					annotation_convention = "tsdoc",
				},
			},
		},
	})
end
