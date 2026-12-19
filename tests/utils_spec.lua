local root = vim.fn.getcwd()
package.path = table.concat({
	root .. "/lua/?.lua",
	root .. "/lua/?/init.lua",
	package.path,
}, ";")

local utils = require("modules.utils")
local failures = {}
local tests_run = 0

local function test(name, callback)
	tests_run = tests_run + 1
	local ok, err = xpcall(callback, debug.traceback)
	if ok then
		print("PASS " .. name)
	else
		failures[#failures + 1] = name .. ": " .. err
		print("FAIL " .. name)
	end
end

local function reset_module(name)
	package.loaded[name] = nil
	package.preload[name] = nil
end

local function assert_contains(value, expected)
	assert(type(value) == "string", "expected a string error")
	assert(value:find(expected, 1, true), string.format("expected %q to contain %q", value, expected))
end

test("extend_config ignores an absent optional module", function()
	local module = "audit.absent.settings"
	reset_module(module)
	local defaults = { enabled = true }
	assert(utils.extend_config(defaults, module) == defaults, "expected an absent override to preserve defaults")
end)

test("extend_config loads an override from the runtime path", function()
	local module = "audit.runtime_path.settings"
	local runtime = vim.fn.tempname()
	vim.fn.mkdir(runtime .. "/lua/audit/runtime_path", "p")
	vim.fn.writefile({ "return { enabled = false }" }, runtime .. "/lua/audit/runtime_path/settings.lua")
	vim.opt.runtimepath:prepend(runtime)
	reset_module(module)

	local ok, config = pcall(utils.extend_config, { enabled = true }, module)
	reset_module(module)
	vim.opt.runtimepath:remove(runtime)
	vim.fn.delete(runtime, "rf")
	assert(ok, config)
	assert(config.enabled == false, "expected the runtime-path override to load")
end)

test("extend_config propagates a missing transitive dependency", function()
	local module = "audit.transitive.settings"
	reset_module(module)
	package.preload[module] = function()
		require("audit.missing.transitive")
	end

	local ok, err = pcall(utils.extend_config, {}, module)
	reset_module(module)
	assert(not ok, "expected the transitive require error to propagate")
	assert_contains(err, "audit.missing.transitive")
end)

test("extend_config propagates a target-like runtime error", function()
	local module = "audit.runtime.target_like"
	reset_module(module)
	package.preload[module] = function()
		error("module '" .. module .. "' not found:\n\toverride exploded", 0)
	end

	local ok, err = pcall(utils.extend_config, {}, module)
	reset_module(module)
	assert(not ok, "expected the target-like runtime error to propagate")
	assert_contains(err, "override exploded")
end)

test("load_plugin falls back only when its override is absent", function()
	local module = "user.configs.utils_spec"
	reset_module(module)
	local opts = { enabled = true }
	local received

	utils.load_plugin("audit-plugin", opts, false, function(value)
		received = value
	end)

	assert(received == opts, "expected default setup when no override exists")
end)

test("load_plugin propagates a missing transitive dependency", function()
	local module = "user.configs.utils_spec"
	reset_module(module)
	package.preload[module] = function()
		require("audit.missing.plugin_dependency")
	end
	local setup_calls = 0

	local ok, err = pcall(function()
		utils.load_plugin("audit-plugin", {}, false, function()
			setup_calls = setup_calls + 1
		end)
	end)
	reset_module(module)
	assert(not ok, "expected the transitive require error to propagate")
	assert(setup_calls == 0, "default setup must not run after an override load error")
	assert_contains(err, "audit.missing.plugin_dependency")
end)

test("load_plugin propagates a target-like runtime error", function()
	local module = "user.configs.utils_spec"
	reset_module(module)
	package.preload[module] = function()
		error("module '" .. module .. "' not found:\n\toverride exploded", 0)
	end
	local setup_calls = 0

	local ok, err = pcall(function()
		utils.load_plugin("audit-plugin", {}, false, function()
			setup_calls = setup_calls + 1
		end)
	end)
	reset_module(module)
	assert(not ok, "expected the target-like runtime error to propagate")
	assert(setup_calls == 0, "default setup must not run after an override load error")
	assert_contains(err, "override exploded")
end)

test("LSP progress tracks each client task separately", function()
	local progress = require("modules.utils.lsp_progress")
	local get_client, running = vim.lsp.get_client_by_id, { [1] = true, [2] = true }
	vim.lsp.get_client_by_id = function(id)
		return running[id] and {
			is_stopped = function()
				return false
			end,
		} or nil
	end
	local function event(client_id, token, value)
		progress.update({ client_id = client_id, params = { token = token, value = value } })
	end
	local function shows(expected)
		local text = progress.text()
		assert(text:find(expected, 1, true), string.format("expected %q in %q", expected, text))
	end
	local ok, err = pcall(function()
		event(1, "a", { kind = "begin", title = "Indexing", percentage = 10 })
		shows(" 10%% Indexing")
		event(2, "b", { kind = "begin", title = "Loading", percentage = 50 })
		shows(" 50%% Loading")
		event(1, "a", { kind = "end" })
		shows(" 50%% Loading")
		-- `report` without a title keeps the task's title and shows the done/total count
		event(2, "b", { kind = "report", percentage = 70, message = "3/7 files" })
		shows(" 70%% Loading 3/7")
		-- the same token on two clients is two tasks: ending one keeps the other
		event(1, "x", { kind = "begin", title = "Checking", percentage = 20 })
		event(2, "x", { kind = "begin", title = "Linting", percentage = 30 })
		event(2, "x", { kind = "end" })
		shows(" 20%% Checking")
		-- two tokens on one client are two tasks as well
		event(1, "y", { kind = "begin", title = "Building", percentage = 40 })
		event(1, "x", { kind = "end" })
		shows(" 40%% Building")
		event(1, "y", { kind = "end" })
		-- a client that exits without ending its task stops showing
		running[2] = nil
		assert(progress.text() == "", "stopped client still shows progress: " .. progress.text())
	end)
	vim.lsp.get_client_by_id = get_client
	assert(ok, err)
end)

if #failures > 0 then
	vim.api.nvim_err_writeln(table.concat(failures, "\n"))
	vim.cmd.cquit(1)
end

print(string.format("utils_spec: %d tests passed", tests_run))
