-- This file needs to have same structure as nvconfig.lua 
-- https://github.com/NvChad/ui/blob/v3.0/lua/nvconfig.lua
-- Please read that file to know all available options :( 

---@type ChadrcConfig
local M = {}

M.base46 = {
	theme = "ayu_dark",
  transparency = true,
  integrations = { "dap" },

	hl_override = {
		-- Comment = { italic = true },
		-- ["@comment"] = { italic = true },
    DiagnosticVirtualTextError = { bg = "NONE"},
	},
}

  M.nvdash = { load_on_startup = true }

-- extra tools for :MasonInstallAll (codelldb = rust debugger)
M.mason = { pkgs = { "codelldb" } }
-- M.ui = {
--       tabufline = {
--          lazyload = false
--      }
-- }

return M
