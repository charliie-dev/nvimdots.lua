return function()
	local icons = {
		diagnostics = require("modules.utils.icons").get("diagnostics"),
		documents = require("modules.utils.icons").get("documents", true),
		git = require("modules.utils.icons").get("git", true),
		ui = require("modules.utils.icons").get("ui", true),
		misc = require("modules.utils.icons").get("misc", true),
	}

	require("modules.utils").load_plugin("snacks", {
		bigfile = { enabled = true },
		dashboard = {
			enabled = true,
			preset = {
				header = table.concat(require("core.settings").dashboard_image, "\n"),
				keys = {
					{
						icon = icons.documents.Files,
						key = "f",
						desc = "Find file",
						action = ":lua require('snacks').picker.files()",
					},
					{ icon = icons.ui.NewFile, key = "e", desc = "New file", action = ":ene" },
					{
						icon = icons.git.Repo,
						key = "p",
						desc = "Find project",
						action = ":lua require('snacks').picker.projects()",
					},
					{
						icon = icons.ui.Sort,
						key = "y",
						desc = "File frecency",
						action = ":lua require('snacks').picker.smart()",
					},
					{
						icon = icons.ui.History,
						key = "r",
						desc = "Recent files",
						action = ":lua require('snacks').picker.recent()",
					},
					{
						icon = icons.ui.List,
						key = "t",
						desc = "Find text",
						action = ":lua require('snacks').picker.grep()",
					},
					{
						icon = icons.ui.CloudDownload,
						key = "u",
						desc = "Update",
						action = ":Lazy sync",
					},
					{ icon = icons.ui.SignOut, key = "q", desc = "Quit", action = ":qa" },
				},
			},
			sections = {
				{ section = "header", hl = "SnacksDashboardHeader" },
				{ section = "keys", gap = 1, padding = 1 },
				{ section = "startup" },
			},
		},
		indent = {
			enabled = true,
			indent = {
				char = "│",
				only_scope = false,
			},
			animate = {
				enabled = true,
				style = "out",
				easing = "linear",
				duration = { step = 20, total = 300 },
			},
			scope = {
				enabled = true,
				char = "┃",
				underline = false,
			},
			chunk = { enabled = false },
			---@param buf number
			---@param _ number window id (unused)
			filter = function(buf, _)
				local excluded_ft = {
					[""] = true,
					checkhealth = true,
					["dap-repl"] = true,
					diff = true,
					fugitive = true,
					fugitiveblame = true,
					git = true,
					gitcommit = true,
					help = true,
					log = true,
					markdown = true,
					Outline = true,
					qf = true,
					snacks_dashboard = true,
					text = true,
					undotree = true,
					vimwiki = true,
				}
				return vim.g.snacks_indent ~= false
					and vim.b[buf].snacks_indent ~= false
					and vim.bo[buf].buftype == ""
					and not excluded_ft[vim.bo[buf].filetype]
			end,
		},
		notifier = {
			enabled = true,
			timeout = 2000,
			icons = {
				error = icons.diagnostics.Error,
				warn = icons.diagnostics.Warning,
				info = icons.diagnostics.Information,
				debug = icons.ui.Bug,
				trace = icons.ui.Pencil,
			},
			style = "compact",
		},
		scroll = {
			enabled = true,
			animate = {
				duration = { step = 15, total = 150 },
			},
			animate_repeat = {
				delay = 100,
				duration = { step = 5, total = 50 },
				easing = "linear",
			},
		},
		quickfile = { enabled = true },
		picker = {
			enabled = true,
			sources = {
				smart = { matcher = { frecency = true } },
			},
			win = {
				input = {
					keys = {
						["<a-s>"] = { "flash", mode = { "n", "i" } },
						["s"] = { "flash" },
					},
				},
			},
			actions = {
				flash = function(picker)
					require("flash").jump({
						pattern = "^",
						label = { after = { 0, 0 } },
						search = {
							mode = "search",
							exclude = {
								function(win)
									return vim.bo[vim.api.nvim_win_get_buf(win)].filetype ~= "snacks_picker_list"
								end,
							},
						},
						action = function(match)
							local idx = picker.list:row2idx(match.pos[1])
							picker.list:_move(idx, true, true)
						end,
					})
				end,
				-- Projects (and zoxide) confirm. Snacks waits 100 ms for SessionLoadPost before opening
				-- the files picker in whatever cwd is current by then, leaving the listener behind on a
				-- miss. Decide from the session file instead, the way persisted.load() looks it up.
				load_session = function(picker, item)
					picker:close()
					if not item then
						return
					end
					local dir = item.file
					vim.fn.chdir(dir)
					local persisted = require("persisted")
					local session = persisted.current()
					if vim.fn.filereadable(session) == 0 then
						session = persisted.current({ branch = false })
					end
					if vim.fn.filereadable(session) == 1 then
						persisted.load()
					else
						require("snacks").picker.files({ cwd = dir })
					end
				end,
			},
		},
		-- Disable unused setup modules
		explorer = { enabled = false },
		-- Already inert (never enabled implicitly), stated so the intent is explicit.
		-- Its health checks probe for `gs`/`mmdc`/`tectonic` regardless of this flag.
		image = { enabled = false },
		input = { enabled = false },
		scope = { enabled = false },
		statuscolumn = { enabled = false },
		words = { enabled = false },
	})

	vim.api.nvim_create_user_command("SnacksNotifier", function()
		require("snacks").notifier.show_history()
	end, { desc = "Show notification history" })
end
