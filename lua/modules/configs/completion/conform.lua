return function()
	local settings = require("core.settings")
	local disabled_workspaces = settings.format_disabled_dirs
	local format_on_save_enabled = settings.format_on_save
	local format_notify = settings.format_notify
	local format_modifications_only = settings.format_modifications_only
	local format_timeout = settings.format_timeout
	local block_list = settings.formatter_block_list
	local disabled_dir_cache = {}
	local function disabled_matcher(dir)
		local regex = disabled_dir_cache[dir]
		if not regex then
			regex = vim.regex(vim.fs.normalize(dir))
			disabled_dir_cache[dir] = regex
		end
		return regex
	end

	local clang_args_marker = {}
	local default_clang_style

	-- A user.configs.formatters.clang_format module replaces the default args. Only the default
	-- list gets the marker, so only it switches to -style=file next to a .clang-format file.
	local function clang_format_args()
		local ok, args = pcall(require, "user.configs.formatters.clang_format")
		if not ok then
			-- No user module is the normal case; report only a user module that fails to load
			if type(args) == "string" and not args:find("module .* not found") then
				vim.notify("[Conform] Error loading user clang_format config: " .. args, vim.log.levels.ERROR)
			end
			-- deepcopy preserves this marker without tagging explicit replacement lists.
			args = setmetatable(vim.deepcopy(require("completion.formatters.clang_format")), clang_args_marker)
			default_clang_style = args[1]
		end
		return args
	end

	---hclfmt keeps blank lines by design. Drop the ones just inside brackets and squeeze runs of
	---blank lines into one; heredoc bodies and block comments are content, so pass them through.
	---@param lines string[]
	---@return string[]
	local function hcl_blank_lines(lines)
		local out = {}
		local last_code ---@type string?
		local heredoc ---@type string?
		local in_comment, pending_blank = false, false
		for _, line in ipairs(lines) do
			if heredoc then
				out[#out + 1] = line
				if vim.trim(line) == heredoc then
					heredoc, last_code = nil, line
				end
			elseif in_comment then
				out[#out + 1] = line
				if line:find("*/", 1, true) then
					in_comment, last_code = false, line
				end
			elseif line:match("^%s*$") then
				pending_blank = true
			else
				-- Ignore string literals and line comments when looking for brackets, heredocs and /*.
				local code = line:gsub('"[^"]*"', '""'):gsub("%s*#.*$", ""):gsub("%s*//.*$", "")
				if pending_blank and last_code and not last_code:match("[{%[]%s*$") and not code:match("^%s*[}%]]") then
					out[#out + 1] = ""
				end
				pending_blank = false
				out[#out + 1] = line
				last_code = code
				heredoc = code:match("<<%-?([%w_]+)%s*$")
				in_comment = not heredoc and code:find("/*", 1, true) ~= nil and not code:find("*/", 1, true)
			end
		end
		return out
	end

	local function setup_conform(opts)
		local formatter = opts.formatters and opts.formatters["clang-format"]
		local prepend_args = type(formatter) == "table" and formatter.prepend_args
		-- Merge user list additions/mutators before turning the default list into a callback.
		if type(prepend_args) == "table" and getmetatable(prepend_args) == clang_args_marker then
			formatter.prepend_args = function(_, ctx)
				local args = vim.deepcopy(prepend_args)
				-- clang-format's fallback-style accepts presets, not the LLVM/4 inline style.
				if args[1] == default_clang_style then
					local config = vim.fs.find({ ".clang-format", "_clang-format" }, {
						path = ctx.dirname,
						upward = true,
						type = "file",
					})[1]
					if config then
						args[1] = "-style=file"
					end
				end
				return args
			end
		end
		require("conform").setup(opts)
	end

	---format_disabled_dirs entries are unanchored Vim regexes matched against the buffer's
	---directory, so an entry also disables its subdirectories.
	---@param bufnr integer
	---@return boolean
	local function is_disabled_workspace(bufnr)
		local filedir = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":h")
		for _, dir in ipairs(disabled_workspaces) do
			if disabled_matcher(dir):match_str(filedir) ~= nil then
				if format_notify then
					vim.notify(
						string.format("[Conform] Formatting disabled for files under [%s].", vim.fs.normalize(dir)),
						vim.log.levels.WARN,
						{ title = "Conform" }
					)
				end
				return true
			end
		end
		return false
	end

	---Format only git-modified lines using gitsigns hunks + conform range format
	---@param bufnr integer
	---@return boolean @true if modifications were formatted
	local function format_modifications(bufnr)
		local ok, gitsigns = pcall(require, "gitsigns")
		if not ok then
			vim.notify("[Conform] gitsigns unavailable, falling back to full-buffer format", vim.log.levels.WARN)
			return false
		end

		local hunks = gitsigns.get_hunks(bufnr)
		if not hunks or #hunks == 0 then
			return false
		end

		-- Format hunks in reverse to avoid line offset issues
		local conform = require("conform")
		local attempted = false
		local has_error = false
		for i = #hunks, 1, -1 do
			local hunk = hunks[i]
			if hunk.added and hunk.added.count > 0 then
				local start_line = hunk.added.start
				local end_line = start_line + hunk.added.count - 1
				-- End the range at the last line's byte length, not math.huge: conform adds
				-- this column to nvim_buf_get_offset() verbatim (no clamping), so math.huge
				-- yields an `inf` offset that range-capable formatters (prettier, stylua,
				-- clang-format) silently no-op on. Byte length matches conform's byte-based
				-- offsets; conform then hands those bytes to prettier, which counts
				-- characters, so a hunk preceded by non-ASCII text can pull in one adjacent
				-- node — an upstream mismatch no column choice here can fix.
				local last_line = vim.api.nvim_buf_get_lines(bufnr, end_line - 1, end_line, false)[1] or ""
				local format_error
				local call_ok, did_attempt = pcall(conform.format, {
					bufnr = bufnr,
					range = {
						start = { start_line, 0 },
						["end"] = { end_line, #last_line },
					},
					quiet = true,
				}, function(err)
					format_error = err
				end)
				if not call_ok then
					has_error = true
					format_error = did_attempt
				elseif format_error then
					has_error = true
				elseif not did_attempt then
					has_error = true
					format_error = "no formatter was available"
				else
					attempted = true
				end
				if format_error then
					vim.notify(
						string.format("[Conform] Failed to format hunk at line %d: %s", start_line, format_error),
						vim.log.levels.WARN,
						{ title = "Conform" }
					)
				end
			end
		end

		if format_notify and attempted and not has_error then
			vim.notify("[Conform] Formatted changed lines successfully!", vim.log.levels.INFO, { title = "Conform" })
		end
		return attempted and not has_error
	end

	---Decide whether and how to format a buffer on save
	---@param bufnr integer
	---@return table? @Format options, or nil to skip the buffer
	local function format_on_save(bufnr)
		-- :FormatterToggleFt flips these entries; false means the filetype was turned back on
		if block_list[vim.bo[bufnr].filetype] == true then
			return
		end

		if is_disabled_workspace(bufnr) then
			return
		end

		-- :FormatToggle sets only the global flag; set vim.b.disable_autoformat to skip one buffer
		if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
			return
		end

		-- Returning nil after the hunks were formatted stops conform from formatting the whole buffer
		if format_modifications_only then
			if format_modifications(bufnr) then
				return
			end
			-- Fall through to full format when gitsigns is missing, there are no hunks, or a hunk failed
		end

		return {}
	end

	require("modules.utils").load_plugin("conform", {
		default_format_opts = {
			timeout_ms = format_timeout,
			lsp_format = "fallback",
		},
		formatters_by_ft = {
			c = { "clang-format" },
			cmake = { "cmake_format" },
			cpp = { "clang-format" },
			cs = { "clang-format" },
			css = { "prettier" },
			go = { "goimports", "gofumpt" },
			cuda = { "clang-format" },
			graphql = { "prettier" },
			hcl = { "hcl", "hcl_blank_lines" },
			html = { "superhtml" },
			javascript = { "prettier" },
			javascriptreact = { "prettier" },
			json = { "fixjson", "prettier" },
			jsonc = { "prettier" }, -- not fixjson: it strips comments
			lua = { "stylua" },
			markdown = { "mdsf" },
			nix = { "nixfmt", "statix" },
			objc = { "clang-format" },
			objcpp = { "clang-format" },
			pkl = { "pkl" },
			proto = { "clang-format" },
			-- shellharden quotes, then shfmt lays out. zsh stays on beautysh: shfmt cannot parse some zsh forms.
			sh = { "shellharden", "shfmt" },
			bats = { "shfmt" }, -- not shellharden: it does not know @test blocks
			-- terraform fmt (what hk's builtin terraform step runs; this repo's hk.pkl doesn't enable it)
			-- so saving doesn't wait on terraform-ls; hcl_blank_lines then trims the blank lines
			-- terraform fmt keeps.
			terraform = { "terraform_fmt", "hcl_blank_lines" },
			["terraform-vars"] = { "terraform_fmt", "hcl_blank_lines" },
			angular = { "prettier" },
			handlebars = { "prettier" },
			less = { "prettier" },
			scss = { "prettier" },
			typescript = { "prettier" },
			typescriptreact = { "prettier" },
			vue = { "prettier" },
			yaml = { "prettier" },
			zsh = { "beautysh" },
		},
		formatters = {
			["clang-format"] = {
				prepend_args = clang_format_args(),
			},
			hcl_blank_lines = {
				meta = { description = "Trim blank lines just inside HCL brackets and squeeze blank runs." },
				format = function(_, _, lines, callback)
					callback(nil, hcl_blank_lines(lines))
				end,
			},
			-- Never pass -i: the stock args add it from shiftwidth when no .editorconfig exists, which
			-- turns shfmt's default tabs into spaces. Without printer flags shfmt reads .editorconfig.
			shfmt = {
				args = { "-filename", "$FILENAME" },
			},
			statix = {
				command = "statix",
				args = { "fix", "--stdin" },
				stdin = true,
			},
		},
		format_on_save = format_on_save_enabled and format_on_save or false,
	}, false, setup_conform)

	-- Conform's format-on-save skips every buffer with a buftype. vim-suda fires BufWritePre itself
	-- before writing a suda:// buffer, so format file-backed acwrite buffers here with the same
	-- gates. Formatters that work through a temporary file are skipped: beside a SOPS file that
	-- file would hold the plaintext.
	if format_on_save_enabled then
		vim.api.nvim_create_autocmd("BufWritePre", {
			group = vim.api.nvim_create_augroup("ConformAcwrite", { clear = true }),
			desc = "Format acwrite buffers on save",
			callback = function(args)
				local bufnr = args.buf
				local name = vim.api.nvim_buf_get_name(bufnr)
				if
					vim.bo[bufnr].buftype ~= "acwrite"
					or (name:find("^%a[%w+.-]*://") and not vim.startswith(name, "suda://"))
				then
					return
				end
				local conform = require("conform")
				for _, formatter in ipairs((conform.list_formatters_to_run(bufnr))) do
					local config = conform.get_formatter_config(formatter.name, bufnr)
					if config and not config.stdin then
						if format_notify then
							vim.notify(
								string.format(
									"[Conform] Skipped %s: it formats through a temporary file.",
									formatter.name
								),
								vim.log.levels.WARN,
								{ title = "Conform" }
							)
						end
						return
					end
				end
				local opts = format_on_save(bufnr)
				if not opts then
					return
				end
				-- vim-suda writes the '[,'] range set before this event; keep it covering the whole buffer
				local whole = vim.api.nvim_buf_get_mark(bufnr, "[")[1] <= 1
					and vim.api.nvim_buf_get_mark(bufnr, "]")[1] >= vim.api.nvim_buf_line_count(bufnr)
				conform.format(vim.tbl_extend("force", opts, { bufnr = bufnr, async = false }))
				if whole then
					vim.api.nvim_buf_set_mark(bufnr, "[", 1, 0, {})
					vim.api.nvim_buf_set_mark(bufnr, "]", vim.api.nvim_buf_line_count(bufnr), 0, {})
				end
			end,
		})
	end

	vim.api.nvim_create_user_command("Format", function(args)
		local range = nil
		if args.count ~= -1 then
			local end_line = vim.api.nvim_buf_get_lines(0, args.line2 - 1, args.line2, true)[1]
			range = {
				start = { args.line1, 0 },
				["end"] = { args.line2, end_line:len() },
			}
		end
		require("conform").format({
			async = true,
			range = range,
		}, function(err)
			if not err and format_notify then
				vim.notify("[Conform] Format successfully!", vim.log.levels.INFO, { title = "Conform" })
			elseif err then
				vim.notify(
					string.format("[Conform] Format error: %s", err),
					vim.log.levels.ERROR,
					{ title = "Conform" }
				)
			end
		end)
	end, { range = true })

	vim.api.nvim_create_user_command("FormatToggle", function()
		if vim.g.disable_autoformat then
			vim.g.disable_autoformat = false
			vim.notify("Format-on-save enabled", vim.log.levels.INFO, { title = "Conform" })
		else
			vim.g.disable_autoformat = true
			vim.notify("Format-on-save disabled", vim.log.levels.WARN, { title = "Conform" })
		end
	end, {})

	vim.api.nvim_create_user_command("FormatterToggleFt", function(opts)
		if block_list[opts.args] == nil then
			vim.notify(
				string.format("[Conform] Formatter for [%s] recorded and disabled.", opts.args),
				vim.log.levels.WARN,
				{ title = "Conform" }
			)
			block_list[opts.args] = true
		else
			block_list[opts.args] = not block_list[opts.args]
			vim.notify(
				string.format(
					"[Conform] Formatter for [%s] %s.",
					opts.args,
					not block_list[opts.args] and "enabled" or "disabled"
				),
				not block_list[opts.args] and vim.log.levels.INFO or vim.log.levels.WARN,
				{ title = "Conform" }
			)
		end
	end, { nargs = 1, complete = "filetype" })
end
