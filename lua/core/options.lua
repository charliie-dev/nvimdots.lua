local global = require("core.global")

local function load_options()
	local options = {
		autoread = true,
		autowrite = true,
		backspace = "indent,eol,start",
		backup = false,
		backupdir = global.cache_dir .. "/backup//,.",
		backupskip = "/tmp/*,$TMPDIR/*,$TMP/*,$TEMP/*,*/shm/*,/private/var/*,.vault.vim",
		breakat = [[\ \	;:,!?@*-+/]],
		clipboard = "unnamedplus",
		cmdheight = 1,
		cmdwinheight = 5,
		complete = ".,w,b,k,kspell",
		completeopt = "fuzzy,menuone,noselect,popup",
		cursorcolumn = true,
		cursorline = true,
		diffopt = "filler,iwhite,internal,linematch:60,algorithm:patience",
		directory = global.cache_dir .. "/swap//",
		display = "lastline",
		encoding = "utf-8",
		equalalways = false,
		errorbells = true,
		fileencodings = "ucs-bom,utf-8,default,big5,latin1",
		fileformats = "unix,mac,dos",
		foldlevelstart = 99,
		grepformat = "%f:%l:%c:%m",
		grepprg = "rg --hidden --vimgrep --smart-case --",
		helpheight = 12,
		hidden = true,
		history = 2000,
		ignorecase = true,
		inccommand = "nosplit",
		incsearch = true,
		infercase = true,
		jumpoptions = "stack,view",
		laststatus = 3, -- one statusline for all windows; lualine sets globalstatus to match
		list = true,
		listchars = "tab:»·,nbsp:+,trail:·,extends:→,precedes:←",
		magic = true,
		mouse = "nv",
		mousescroll = "ver:3,hor:6",
		previewheight = 12,
		-- Keep 0 (the default): with transparent_background, blending treats the NONE background as
		-- black, so popups darken instead of showing what is behind them.
		pumblend = 0,
		pumheight = 15,
		redrawtime = 1500,
		ruler = true,
		scrolloff = 3,
		sessionoptions = "buffers,curdir,folds,help,tabpages,winpos,winsize",
		shada = "!,'500,<50,@100,s10,h",
		shiftround = true,
		shortmess = "aoOTIcF",
		showbreak = "↳  ",
		showcmd = false,
		showmode = false,
		showtabline = 2,
		sidescrolloff = 5,
		smartcase = true,
		smarttab = true,
		smoothscroll = true,
		spellfile = global.vim_path .. "/spell/en.utf-8.add",
		splitbelow = true,
		splitkeep = "screen",
		splitright = true,
		startofline = false,
		swapfile = false,
		switchbuf = "usetab,uselast",
		termguicolors = true,
		timeout = true,
		timeoutlen = 300,
		ttimeout = true,
		ttimeoutlen = 0,
		undodir = global.cache_dir .. "/undo//",
		-- Delay before CursorHold(I): it lazy-loads mini.align, smart-paste and dial.nvim and drives
		-- trouble and go.nvim updates; larger values make them lag.
		updatetime = 200,
		viewoptions = "folds,cursor,curdir,slash,unix",
		virtualedit = "block",
		visualbell = true,
		whichwrap = "h,l,<,>,[,],~",
		wildignore = ".git,.hg,.svn,*.pyc,*.o,*.out,*.jpg,*.jpeg,*.png,*.gif,*.zip,**/tmp/**,*.DS_Store,**/node_modules/**,**/bower_modules/**",
		wildignorecase = true,
		-- Keep 0 (the default): with transparent_background, blending treats the NONE background as
		-- black, so floats darken instead of showing what is behind them.
		winblend = 0,
		winminwidth = 10,
		winwidth = 30,
		wrapscan = true,
		writebackup = true,
		-- bw local --
		autoindent = true,
		breakindentopt = "shift:2,min:20",
		concealcursor = "niv",
		conceallevel = 0,
		expandtab = true,
		foldenable = true,
		formatoptions = "1jcroql",
		linebreak = true,
		number = true,
		relativenumber = true,
		shiftwidth = 4,
		signcolumn = "yes",
		softtabstop = 4,
		synmaxcol = 2500,
		tabstop = 4,
		textwidth = 80,
		undofile = true,
		wrap = false,
	}

	local function isempty(s)
		return s == nil or s == ""
	end
	local function use_if_defined(val, fallback)
		return val ~= nil and val or fallback
	end

	-- Python provider: the active conda env's python, else python3 on PATH; a value set earlier wins
	local conda_prefix = vim.env.CONDA_PREFIX
	if not isempty(conda_prefix) then
		vim.g.python3_host_prog = use_if_defined(vim.g.python3_host_prog, conda_prefix .. "/bin/python")
	else
		vim.g.python3_host_prog = use_if_defined(vim.g.python3_host_prog, "python3")
	end

	for name, value in pairs(require("modules.utils").extend_config(options, "user.options")) do
		vim.o[name] = value
	end
end

require("vim._core.ui2").enable({})

load_options()
