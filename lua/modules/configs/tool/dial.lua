return function()
	local augend = require("dial.augend")
	require("dial.config").augends:register_group({
		-- dial uses the `default` group when a mapping names no group
		default = {
			augend.integer.alias.decimal, -- a leading `-` is not read as a sign (decimal_int would)
			augend.integer.alias.hex,
			augend.date.new({
				pattern = "%Y-%m-%d",
				default_kind = "day",
				only_valid = true,
				word = false,
			}),
			augend.date.new({ pattern = "%Y/%m/%d", default_kind = "day", only_valid = true, word = false }),
			augend.constant.alias.bool,
			augend.constant.new({
				elements = { "&&", "||" },

				word = false,
				cyclic = true,
			}),
			augend.constant.new({
				elements = { "and", "or" },
				word = true, -- if false, "sand" is incremented into "sor", "doctor" into "doctand", etc.
				cyclic = true, -- "or" is incremented into "and".
			}),
		},
		visual = {
			augend.integer.alias.decimal,
			augend.integer.alias.hex,
			augend.date.new({
				pattern = "%Y-%m-%d",
				default_kind = "day",
				only_valid = true,
				word = false,
			}),
			augend.date.new({ pattern = "%Y/%m/%d", default_kind = "day", only_valid = true, word = false }),

			augend.constant.alias.alpha,
			augend.constant.alias.Alpha,
			augend.constant.alias.bool,
			augend.constant.new({
				elements = { "&&", "||" },

				word = false,
				cyclic = true,
			}),
			augend.constant.new({
				elements = { "and", "or" },
				word = true,
				cyclic = true,
			}),
		},
	})
end
