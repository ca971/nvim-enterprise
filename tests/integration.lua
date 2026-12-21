-- Integration assertions, run by tests/integration.sh inside an isolated HOME.
local function main()
	local config = require("lazy.core.config")
	local lock_path = vim.env.NVIM_EXPECTED_LOCK or (vim.fn.stdpath("config") .. "/lazy-lock.json")
	local lock = vim.json.decode(table.concat(vim.fn.readfile(lock_path), "\n"))

	local missing = {}
	local wrong_revision = {}
	for name, entry in pairs(lock) do
		local plugin = config.plugins[name]
		if not plugin or not plugin._.installed then
			missing[#missing + 1] = name
		elseif name ~= "lazy.nvim" then
			-- lazy.nvim is bootstrapped at the current main HEAD before its lock
			-- entry can be read, so it is the one allowed self-update.
			local got = vim.fn.system({ "git", "-C", plugin.dir, "rev-parse", "HEAD" }):gsub("%s+", "")
			if vim.v.shell_error ~= 0 or got ~= entry.commit then
				wrong_revision[#wrong_revision + 1] = name .. " (expected " .. entry.commit .. ", got " .. got .. ")"
			end
		end
	end
	assert(#missing == 0, "locked plugins missing: " .. table.concat(missing, ", "))
	assert(#wrong_revision == 0, "locked plugins at wrong revision:\n" .. table.concat(wrong_revision, "\n"))

	local notify_errors = {}
	local original_notify = vim.notify
	vim.notify = function(msg, level, ...)
		if type(level) == "number" and level >= vim.log.levels.ERROR then
			notify_errors[#notify_errors + 1] = tostring(msg)
		end
		return original_notify(msg, level, ...)
	end

	vim.v.errmsg = ""
	vim.cmd("Lazy! load all")
	vim.wait(200, function()
		return false
	end, 50)
	vim.notify = original_notify

	assert(#notify_errors == 0, "lazy load all errors:\n" .. table.concat(notify_errors, "\n"))
	-- vim-dadbod-ui uses `silent! call remove()` on a missing dict key. That
	-- upstream noise sets v:errmsg without failing; no other errors are allowed.
	local errmsg = vim.v.errmsg
	if errmsg ~= "" and not errmsg:find('E716: Key not present in Dictionary: "collapsed"', 1, true) then
		error("load-all set v:errmsg: " .. errmsg)
	end

	local not_loaded = {}
	local total = 0
	for name, plugin in pairs(config.plugins) do
		total = total + 1
		if plugin._.installed and not plugin._.loaded then not_loaded[#not_loaded + 1] = name end
	end
	assert(#not_loaded == 0, "plugins not loaded after load all: " .. table.concat(not_loaded, ", "))

	vim.cmd("checkhealth nvimenterprise")
	vim.wait(2000, function()
		return false
	end, 100)
	local health = {}
	for _, line in ipairs(vim.api.nvim_buf_get_lines(vim.api.nvim_get_current_buf(), 0, -1, false)) do
		if line:match("WARNING") or line:match("ERROR") then health[#health + 1] = line end
	end
	assert(#health == 0, "checkhealth issues:\n" .. table.concat(health, "\n"))

	print(
		string.format(
			"integration ok: %d lock entries verified (lazy.nvim self excluded), %d loaded, health warnings 0",
			vim.tbl_count(lock),
			total
		)
	)
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	print(err)
	vim.cmd("cquit 1")
end
