-- run by the nvim-plugins flake check after a normal startup, with the config in a throwaway
-- XDG_CONFIG_HOME and the plugin directory in NVIM_PLUGIN_DIR.
local failures = {}
local function fail(message)
	failures[#failures + 1] = message
end

local plugin_dir = vim.env.NVIM_PLUGIN_DIR
local Config = require("lazy.core.config")
local used = {}
local function check(plugin)
	used[plugin.name] = true
	if vim.fn.isdirectory(plugin.dir) == 0 then
		fail(plugin.name .. " is in a spec but Nix doesn't build it: add it to _plugins/default.nix")
	end
end
for _, plugin in pairs(Config.plugins) do
	check(plugin)
end
-- a plugin whose `cond` is false at check time still loads on a machine where it's true.
for _, plugin in pairs(Config.spec.disabled) do
	check(plugin)
end
for name in vim.fs.dir(plugin_dir) do
	if not used[name] then
		fail(name .. " is built by Nix but no spec uses it")
	end
end

for file in vim.fs.dir(plugin_dir .. "/nvim-treesitter/parser") do
	local lang = file:gsub("%.so$", "")
	local ok, err = pcall(vim.treesitter.language.add, lang)
	if not ok then
		fail("parser " .. lang .. " doesn't load: " .. tostring(err))
	elseif not pcall(vim.treesitter.query.get, lang, "highlights") then
		fail("parser " .. lang .. " has no usable highlights query")
	end
end

-- blink falls back to downloading its matcher when the Nix-built library doesn't load.
require("lazy").load({ plugins = { "blink.cmp" } })
if not pcall(require, "blink.cmp.fuzzy.rust") then
	fail("blink.cmp's Rust matcher doesn't load")
end

for _, message in ipairs(failures) do
	io.stderr:write(message .. "\n")
end
os.exit(#failures == 0 and 0 or 1)
