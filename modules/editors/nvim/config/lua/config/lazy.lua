-- Nix builds every plugin, lazy.nvim included, into one directory, and the nvim wrapper passes
-- its path. lazy.nvim only loads and configures the plugins. it never clones or updates them.
local plugins = vim.env.NVIM_PLUGIN_DIR
if not plugins then
	vim.api.nvim_echo({
		{ "NVIM_PLUGIN_DIR is unset: this nvim isn't the skadi wrapper, so no plugins are loaded.", "WarningMsg" },
	}, true, {})
	return
end
vim.opt.rtp:prepend(plugins .. "/lazy.nvim")

require("lazy").setup({
	spec = { { import = "plugins" } },
	-- an empty pattern matches every plugin, so each one resolves to `<plugins>/<name>`.
	dev = { path = plugins, patterns = { "" }, fallback = false },
	install = { missing = false },
	rocks = { enabled = false },
	-- Furnish deploys the config read-only, so lazy's lock stays in state.
	lockfile = vim.fn.stdpath("state") .. "/lazy-lock.json",
	checker = { enabled = false },
	ui = { border = "single" },
})
