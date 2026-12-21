return {
	"nvim-treesitter/nvim-treesitter",
	-- Nix builds the parsers listed in modules/editors/nvim/_plugins/default.nix.
	config = function()
		vim.api.nvim_create_autocmd("FileType", {
			pattern = "*",
			callback = function()
				if pcall(vim.treesitter.start) then
					vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end
			end,
		})
	end,
}
