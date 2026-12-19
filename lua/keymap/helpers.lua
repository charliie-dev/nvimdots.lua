local M = {}

M.command_panel = function()
	require("snacks").picker.keymaps()
end

M.flash_esc_or_noh = function()
	local flash_active, state = pcall(function()
		return require("flash.plugins.char").state
	end)
	-- Mapped Esc reaches on_key as a Lua callback, so Flash has not hidden this state yet.
	if flash_active and state and state.visible then
		state:hide()
	else
		pcall(vim.cmd.noh)
	end
end

M.lsp_hover_or_dap = function()
	if _G._debugging then
		require("dapui").eval()
	else
		-- Native hover: Saga's hover_doc replaces the Markdown highlight query for every buffer.
		-- Size matches the Lspsaga hover settings (configs/completion/lspsaga.lua)
		vim.lsp.buf.hover({
			border = "single",
			max_width = math.floor(vim.o.columns * 0.45),
			max_height = math.floor(vim.o.lines * 0.7),
		})
	end
end

M.toggle_inlayhint = function()
	local is_enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = 0 })

	vim.lsp.inlay_hint.enable(not is_enabled, { bufnr = 0 })
	vim.notify(
		(is_enabled and "Inlay hint disabled successfully" or "Inlay hint enabled successfully"),
		vim.log.levels.INFO,
		{ title = "LSP Inlay Hint" }
	)
end

M.toggle_virtuallines = function()
	require("tiny-inline-diagnostic").toggle()
	vim.notify(
		"Virtual lines are now "
			.. (require("tiny-inline-diagnostic.state").user_toggle_state and "displayed" or "hidden"),
		vim.log.levels.INFO,
		{ title = "LSP Diagnostic" }
	)
end

---@param program string
local function not_found_notify(program)
	vim.notify(string.format("[%s] not found!", program), vim.log.levels.ERROR, { title = "Terminal" })
end

---Toggle a floating terminal running `cmd`.
---@param cmd string
---@param program string
M.toggle_float_term = function(cmd, program)
	if vim.fn.executable(program) == 1 then
		require("snacks").terminal.toggle(cmd, { win = { style = "float" } })
	else
		not_found_notify(program)
	end
end

return M
